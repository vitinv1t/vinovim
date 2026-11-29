import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/discover/catalog_components.dart';

import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';

/// Install, enable, reorder and remove addons.
class AddonsScreen extends ConsumerWidget {
  const AddonsScreen({super.key});

  Future<void> _install(BuildContext context, WidgetRef ref) async {
    final url = await showDialog<String>(context: context, builder: (_) => const _InstallDialog());
    if (url == null || url.trim().isEmpty || !context.mounted) return;
    try {
      final addon = await ref.read(addonsProvider.notifier).install(url);
      if (context.mounted) showMessage(context, '“${addon.manifest.name}” instalado.');
    } on Exception catch (e) {
      if (context.mounted) showMessage(context, 'Não foi possível instalar: ${describeError(e)}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addons = ref.watch(addonsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Addons'),
        actions: [
          IconButton(
            tooltip: 'Atualizar manifests',
            onPressed: () async {
              final failed = await ref.read(addonsProvider.notifier).refreshManifests();
              if (context.mounted) {
                showMessage(context, failed == 0 ? 'Addons atualizados.' : '$failed addons não responderam.');
              }
            },
            icon: const Icon(Icons.sync_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _install(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Instalar addon'),
      ),
      body: addons.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(addonsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return MascotMessage(
              image: VvAssets.viniHappy,
              title: 'Sem addons instalados',
              message: 'Os addons trazem catálogos, detalhes, fontes e legendas. '
                  'Cola o URL do manifest de um addon para o instalares.',
              action: FilledButton.icon(
                onPressed: () => _install(context, ref),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Instalar addon'),
              ),
            );
          }
          return ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(VvLayout.hPad(context), 8, VvLayout.hPad(context), 110),
            itemCount: list.length,
            onReorderItem: (a, b) => ref.read(addonsProvider.notifier).reorder(a, b),
            itemBuilder: (_, i) => _AddonCard(key: ValueKey(list[i].transportUrl), addon: list[i]),
          );
        },
      ),
    );
  }
}

class _AddonCard extends ConsumerWidget {
  const _AddonCard({super.key, required this.addon});

  final InstalledAddon addon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = addon.manifest;
    final t = Theme.of(context).textTheme;
    final resources = [
      if (m.catalogs.isNotEmpty) 'Catálogos',
      if (m.hasResource('meta')) 'Detalhes',
      if (m.hasResource('stream')) 'Fontes',
      if (m.hasResource('subtitles')) 'Legendas',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: m.logo == null
                      ? DecoratedBox(
                          decoration: const BoxDecoration(gradient: VvColors.brand),
                          child: Center(
                            child: Text(m.name.isEmpty ? '?' : String.fromCharCode(m.name.runes.first),
                                style: t.titleLarge),
                          ),
                        )
                      : NetImage(m.logo, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name, style: t.titleMedium),
                    Text('v${m.version} · ${m.types.map(contentTypeLabel).join(', ')}', style: t.bodySmall),
                    if (m.description != null) ...[
                      const SizedBox(height: 6),
                      Text(m.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final r in resources)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: VvColors.violet.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(r, style: t.labelSmall?.copyWith(color: VvColors.text)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Switch(
                    value: addon.enabled,
                    onChanged: (v) => ref.read(addonsProvider.notifier).setEnabled(addon, v),
                  ),
                  IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.delete_outline_rounded, color: VvColors.textMuted),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: Text('Remover “${m.name}”?'),
                          content: const Text('Os catálogos e fontes deste addon deixam de aparecer.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remover')),
                          ],
                        ),
                      );
                      if (ok ?? false) await ref.read(addonsProvider.notifier).remove(addon);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstallDialog extends StatefulWidget {
  const _InstallDialog();

  @override
  State<_InstallDialog> createState() => _InstallDialogState();
}

class _InstallDialogState extends State<_InstallDialog> {
  final _url = TextEditingController();

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Instalar addon'),
        content: SizedBox(
          width: 440,
          child: TextField(
            controller: _url,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(hintText: 'https://exemplo.com/manifest.json'),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, _url.text), child: const Text('Instalar')),
        ],
      );
}
