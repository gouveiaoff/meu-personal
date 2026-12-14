import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../platform/web_bridge.dart';
import '../theme.dart';
import '../widgets/cards.dart';

/// Levar tudo de um celular para o outro (Android ⇄ iPhone) com copiar e colar.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _copy() async {
    final text = await context.read<AppState>().backupText();
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _say('Copiado! Agora cole no outro celular, em Ajustes → Backup.');
  }

  Future<void> _download() async {
    final text = await context.read<AppState>().backupText();
    openFile(name: 'meu-personal-backup.txt', mime: 'text/plain', content: text);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) setState(() => _input.text = data!.text!);
  }

  Future<void> _restore() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Trocar tudo pelo backup?'),
        content: const Text('Isso troca tudo o que está neste celular (perfil, treinos, pesos, dieta, diário) '
            'pelo que veio do backup.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Trocar tudo')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().restoreBackup(_input.text);
      _input.clear();
      if (mounted) _say('Pronto! Seus dados chegaram.');
    } on FormatException catch (e) {
      if (mounted) _say(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup'), backgroundColor: AppColors.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        children: [
          const Text(
            'Tudo fica salvo só neste celular. Para levar para o outro (Android ⇄ iPhone) '
            'ou guardar uma cópia, use o backup.',
            style: TextStyle(color: AppColors.muted2, height: 1.45),
          ),
          const SizedBox(height: Gaps.block),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Eyebrow('1. Neste celular, se ele tem seus dados'),
              const SizedBox(height: 8),
              const Text('Copie o backup e mande para você mesmo (WhatsApp, e-mail, notas).',
                  style: TextStyle(color: AppColors.muted2, height: 1.45)),
              const SizedBox(height: 12),
              PrimaryButton('Copiar backup', icon: Icons.copy_rounded, onPressed: _copy),
              if (kIsWeb) ...[
                const SizedBox(height: 8),
                OutlineButton('Baixar arquivo', icon: Icons.download_rounded, onPressed: _download),
              ],
            ]),
          ),
          const SizedBox(height: Gaps.block),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Eyebrow('2. No outro celular'),
              const SizedBox(height: 8),
              const Text('Cole aqui o texto do backup (começa com MP1:).',
                  style: TextStyle(color: AppColors.muted2, height: 1.45)),
              const SizedBox(height: 12),
              TextField(
                key: const Key('backup-input'),
                controller: _input,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'MP1:…',
                  suffixIcon: IconButton(tooltip: 'Colar', icon: const Icon(Icons.content_paste_rounded), onPressed: _paste),
                ),
              ),
              const SizedBox(height: 12),
              OutlineButton('Restaurar', icon: Icons.restore_rounded, onPressed: _restore),
            ]),
          ),
        ],
      ),
    );
  }
}
