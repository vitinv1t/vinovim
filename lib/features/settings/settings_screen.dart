import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/config/env.dart';
import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';
import 'package:vinovim/features/profiles/profiles_screen.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

import 'package:vinovim/features/settings/settings_repository.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final user = ref.watch(authUserProvider).value;
    final profile = ref.watch(activeProfileProvider).value;
    final addons = ref.watch(addonsProvider).value ?? const [];
    final hasBackend = ref.watch(supabaseProvider) != null;
    final pad = VvLayout.hPad(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 24, pad, VvLayout.endSpace(context)),
          children: [
            Text('Definições', style: t.headlineMedium),
            const _Group('Conta'),
            _Tile(
              icon: Icons.person_rounded,
              title: user?.email ?? 'Sem conta',
              subtitle: user == null
                  ? (hasBackend ? 'Entra para sincronizar a tua lista e o progresso.' : 'Esta versão funciona só neste dispositivo.')
                  : 'Sincronização ativa',
              trailing: !hasBackend
                  ? null
                  : user == null
                      ? FilledButton(onPressed: () => context.push('/auth'), child: const Text('Entrar'))
                      : OutlinedButton(
                          onPressed: () async {
                            await ref.read(supabaseProvider)?.auth.signOut();
                            if (context.mounted) showMessage(context, 'Sessão terminada.');
                          },
                          child: const Text('Sair'),
                        ),
            ),
            _Tile(
              leading: profile == null ? null : ProfileAvatar(profile: profile, size: 40),
              icon: Icons.people_alt_rounded,
              title: profile == null ? 'Perfil' : 'Perfil: ${profile.name}',
              subtitle: 'Mudar ou gerir perfis',
              onTap: () => context.push('/profiles'),
            ),
            const _Group('Conteúdo'),
            _Tile(
              icon: Icons.extension_rounded,
              title: 'Addons',
              subtitle: addons.isEmpty ? 'Nenhum addon instalado' : '${addons.length} instalados',
              onTap: () => context.push('/addons'),
            ),
            const _Group('Reprodução'),
            _SwitchTile(
              title: 'Retomar onde parei',
              subtitle: 'Continua a reprodução a partir do último ponto.',
              value: settings.resumePlayback,
              onChanged: controller.setResume,
            ),
            _SwitchTile(
              title: 'Aceleração por hardware',
              subtitle: 'Desliga se o vídeo aparecer com falhas.',
              value: settings.hardwareDecoding,
              onChanged: controller.setHardwareDecoding,
            ),
            _Tile(
              icon: Icons.closed_caption_rounded,
              title: 'Legendas automáticas',
              subtitle: subtitleLanguages[settings.subtitleLanguage] ?? settings.subtitleLanguage,
              trailing: DropdownButton<String>(
                value: subtitleLanguages.containsKey(settings.subtitleLanguage) ? settings.subtitleLanguage : '',
                underline: const SizedBox.shrink(),
                dropdownColor: VvColors.surfaceHigh,
                borderRadius: BorderRadius.circular(14),
                items: [
                  for (final e in subtitleLanguages.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => controller.setSubtitleLanguage(v ?? ''),
              ),
            ),
            _Tile(
              icon: Icons.history_rounded,
              title: 'Limpar histórico',
              subtitle: 'Apaga o progresso deste perfil.',
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Limpar histórico?'),
                    content: const Text('“Continuar a ver” fica vazio para este perfil.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Limpar')),
                    ],
                  ),
                );
                if (ok ?? false) await ref.read(watchProgressProvider.notifier).clear();
              },
            ),
            const _Group('Sobre'),
            _Tile(
              leading: Image.asset(VvAssets.symbol, width: 40),
              icon: Icons.info_rounded,
              title: 'VINOVIM ${Env.appVersion}',
              subtitle: 'Licenças de código aberto',
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'VINOVIM',
                applicationVersion: Env.appVersion,
                applicationIcon: Padding(padding: const EdgeInsets.all(12), child: Image.asset(VvAssets.symbol, width: 64)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 28, 4, 10),
        child: Text(title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: VvColors.textFaint, letterSpacing: 1.4)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.leading});

  final IconData icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: VvColors.surface,
          borderRadius: BorderRadius.circular(16),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: leading ?? Icon(icon, color: VvColors.pink),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: subtitle == null ? null : Text(subtitle!),
            trailing: trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right_rounded)),
            onTap: onTap,
          ),
        ),
      );
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({required this.title, required this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final Future<void> Function(bool) onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: VvColors.surface,
          borderRadius: BorderRadius.circular(16),
          child: SwitchListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(title),
            subtitle: Text(subtitle),
            value: value,
            onChanged: onChanged,
          ),
        ),
      );
}
