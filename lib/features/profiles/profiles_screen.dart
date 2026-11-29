import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';

import 'package:vinovim/features/profiles/profile_models.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';

/// Avatar gradients (index stored in `profiles.avatar`).
const List<List<Color>> avatarPalette = [
  [VvColors.pink, VvColors.violet],
  [VvColors.magenta, VvColors.blue],
  [VvColors.cyan, VvColors.blue],
  [Color(0xFFFFC56B), Color(0xFFFF5C7A)],
  [Color(0xFF3DDC97), Color(0xFF4C7BFF)],
  [Color(0xFFB04CF5), Color(0xFF1B0A52)],
];

/// Round avatar with the profile initial.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 44, this.selected = false});

  final Profile profile;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = avatarPalette[profile.avatarIndex % avatarPalette.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: selected ? VvColors.text : Colors.transparent, width: size > 60 ? 3 : 2),
      ),
      alignment: Alignment.center,
      child: Text(
        profile.name.isEmpty ? '?' : String.fromCharCode(profile.name.runes.first).toUpperCase(),
        style: TextStyle(
          fontFamily: 'Sora',
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
          color: VvColors.text,
        ),
      ),
    );
  }
}

/// Choose, create, edit and delete profiles.
class ProfilesScreen extends ConsumerStatefulWidget {
  const ProfilesScreen({super.key});

  @override
  ConsumerState<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends ConsumerState<ProfilesScreen> {
  bool _editing = false;

  Future<void> _select(Profile p) async {
    if (_editing) {
      await _openEditor(p);
      return;
    }
    await ref.read(activeProfileIdProvider.notifier).select(p.id);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _openEditor([Profile? profile]) async {
    await showDialog<void>(context: context, builder: (_) => _ProfileEditor(profile: profile));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final profiles = ref.watch(profilesProvider);
    final activeId = ref.watch(activeProfileProvider).value?.id;
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _editing = !_editing),
            icon: Icon(_editing ? Icons.check_rounded : Icons.edit_rounded),
            label: Text(_editing ? 'Concluído' : 'Editar'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: profiles.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(profilesProvider)),
        data: (list) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text('Quem está a ver?', style: t.headlineLarge, textAlign: TextAlign.center),
                const SizedBox(height: 36),
                Wrap(
                  spacing: 28,
                  runSpacing: 28,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final p in list)
                      _ProfileTile(
                        profile: p,
                        selected: p.id == activeId,
                        editing: _editing,
                        onTap: () => _select(p),
                      ),
                    if (list.length < maxProfiles)
                      _AddTile(onTap: () => _openEditor()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.profile, required this.selected, required this.editing, required this.onTap});

  final Profile profile;
  final bool selected;
  final bool editing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: 120,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    ProfileAvatar(profile: profile, size: 104, selected: selected),
                    if (editing)
                      Container(
                        width: 104,
                        height: 104,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: VvColors.scrim),
                        child: const Icon(Icons.edit_rounded, size: 32),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(profile.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                if (profile.isKids) Text('Infantil', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: 120,
            child: Column(
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: VvColors.strokeStrong, width: 2),
                  ),
                  child: const Icon(Icons.add_rounded, size: 40, color: VvColors.textMuted),
                ),
                const SizedBox(height: 12),
                Text('Adicionar', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: VvColors.textMuted)),
              ],
            ),
          ),
        ),
      );
}

class _ProfileEditor extends ConsumerStatefulWidget {
  const _ProfileEditor({this.profile});

  final Profile? profile;

  @override
  ConsumerState<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<_ProfileEditor> {
  late final _name = TextEditingController(text: widget.profile?.name ?? '');
  late int _avatar = widget.profile?.avatarIndex ?? 0;
  late bool _kids = widget.profile?.isKids ?? false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } on Exception catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(profilesProvider.notifier);
    final profile = widget.profile;
    final preview = Profile(id: '', name: _name.text.isEmpty ? '?' : _name.text, avatar: '$_avatar');
    return AlertDialog(
      title: Text(profile == null ? 'Novo perfil' : 'Editar perfil'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: ProfileAvatar(profile: preview, size: 84)),
            const SizedBox(height: 18),
            TextField(
              controller: _name,
              maxLength: 32,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Nome'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < avatarPalette.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _avatar = i),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: avatarPalette[i]),
                        border: Border.all(color: i == _avatar ? VvColors.text : Colors.transparent, width: 2.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Perfil infantil'),
              value: _kids,
              onChanged: (v) => setState(() => _kids = v),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: VvColors.danger)),
          ],
        ),
      ),
      actions: [
        if (profile != null && !profile.isDefault)
          TextButton(
            onPressed: _busy ? null : () => _run(() => controller.delete(profile)),
            style: TextButton.styleFrom(foregroundColor: VvColors.danger),
            child: const Text('Apagar'),
          ),
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    if (profile == null) {
                      await controller.create(name: _name.text, avatar: '$_avatar', isKids: _kids);
                    } else {
                      await controller.edit(profile, name: _name.text, avatar: '$_avatar', isKids: _kids);
                    }
                  }),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
