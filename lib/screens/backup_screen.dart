import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../state/budget_state.dart';
import '../state/ledger_state.dart';
import '../reports/savings.dart';
import '../storage/ledger_database.dart';
import '../storage/vault_cipher.dart';
import '../theme/ledger_theme.dart';
import 'backup_download_stub.dart'
    if (dart.library.html) 'backup_download_web.dart' as web_download;

class BackupScreen extends StatefulWidget {
  final LedgerState ledger;
  final BudgetState budget;
  final SavingsGoal savings;

  const BackupScreen({
    Key? key,
    required this.ledger,
    required this.budget,
    required this.savings,
  }) : super(key: key);

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _working = false;

  Future<void> _exportBackup() async {
    final password = await _passwordDialog(confirm: true);
    if (password == null) return;
    await _run(() async {
      final database = await LedgerDatabase.open();
      final json = jsonEncode({
        'data': await database.exportSnapshot(),
      });
      final encrypted = await VaultCipher.encryptBackup(json, password);
      final fileName =
          'Ledger-backup-${DateTime.now().millisecondsSinceEpoch}.ledgerbackup';
      final bytes = Uint8List.fromList(utf8.encode(encrypted));
      if (kIsWeb) {
        web_download.downloadBackup(fileName, bytes);
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        await Share.shareXFiles([
          XFile.fromData(
            bytes,
            name: fileName,
            mimeType: 'application/octet-stream',
          ),
        ]);
      } else {
        final destination = await getSaveLocation(
          suggestedName: fileName,
        );
        if (!mounted) return;
        if (destination == null) return;
        await XFile.fromData(bytes, name: fileName).saveTo(destination.path);
      }
      _message('Backup saved. Keep the password somewhere safe.');
    });
  }

  Future<void> _importBackup() async {
    final file = await openFile();
    if (!mounted) return;
    if (file == null) return;
    final password = await _passwordDialog(confirm: false);
    if (!mounted) return;
    if (password == null) return;
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace what\'s on this device?'),
        content: const Text(
          'The entries, budgets and savings here will be swapped for the '
          'ones in the backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (replace != true) return;

    await _run(() async {
      final plaintext = await VaultCipher.decryptBackup(
        await file.readAsString(),
        password,
      );
      final decoded = jsonDecode(plaintext) as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(decoded['data'] as Map);
      final database = await LedgerDatabase.open();
      await database.importSnapshot(data);
      await Future.wait([
        widget.ledger.load(),
        widget.budget.load(),
        widget.savings.load(),
      ]);
      _message('Backup restored');
    });
  }

  Future<String?> _passwordDialog({required bool confirm}) =>
      showDialog<String>(
        context: context,
        builder: (context) => _BackupPasswordDialog(confirm: confirm),
      );

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _working = true);
    try {
      await action();
    } catch (error) {
      _message(error is SecretBoxAuthenticationError
          ? 'Wrong password, or the file is damaged.'
          : 'That didn\'t work: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final body = TextStyle(fontSize: 15, height: 1.5, color: p.inkMuted);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Ledger already encrypts everything on this device. A backup is '
            'a separate encrypted file you can keep somewhere else, or use '
            'to move your entries to a new phone.',
            style: body,
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _working ? null : _exportBackup,
            child: const Text('Create backup file'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _working ? null : _importBackup,
            child: const Text('Restore from a file'),
          ),
          SizedBox(
            height: 56,
            child: _working
                ? Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 1.5, color: p.inkMuted),
                    ),
                  )
                : null,
          ),
          const Divider(),
          const SizedBox(height: 16),
          Text('ABOUT THE PASSWORD', style: eyebrow(context)),
          const SizedBox(height: 8),
          Text(
            'Each backup is locked with a password you choose. It is not '
            'stored anywhere, so if it is lost the file cannot be opened. '
            'Write it down.',
            style: body,
          ),
          const SizedBox(height: 16),
          Text('RESTORING', style: eyebrow(context)),
          const SizedBox(height: 8),
          Text(
            'Restoring replaces what is on this device with the contents of '
            'the file. You will be asked to confirm first.',
            style: body,
          ),
        ],
      ),
    );
  }
}

class _BackupPasswordDialog extends StatefulWidget {
  final bool confirm;
  const _BackupPasswordDialog({required this.confirm});

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.length < 10) {
      setState(() => _error = 'Use at least 10 characters');
      return;
    }
    if (widget.confirm && _password.text != _confirmation.text) {
      setState(() => _error = 'The two passwords differ');
      return;
    }
    Navigator.pop(context, _password.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.confirm ? 'Choose a password' : 'Backup password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _password,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _confirmation,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Confirm password'),
                onSubmitted: (_) => _submit(),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: TextStyle(color: context.palette.danger)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Continue')),
        ],
      );
}
