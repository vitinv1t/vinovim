import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/profiles/profile_models.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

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

/// "Quem está a ver?": choose a profile; long press (or right click) edits.
class ProfilesScreen extends ConsumerStatefulWidget {
  const ProfilesScreen({super.key});

  @override
  ConsumerState<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends ConsumerState<ProfilesScreen> {
  bool _managing = false;

  Future<void> _select(Profile p) async {
    if (_managing) {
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
    final wide = VvLayout.isWide(context);
    final profiles = ref.watch(profilesProvider);
    final activeId = ref.watch(activeProfileProvider).value?.id;
    final size = wide ? 150.0 : 92.0;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF26104A), VvColors.canvas, VvColors.void_],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              if (context.canPop())
                Positioned(
                  top: 8,
                  left: 8,
                  child: IconButton(
                    tooltip: tr('Voltar'),
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              profiles.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(profilesProvider)),
                data: (list) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: Column(
                      children: [
                        Image.asset(VvAssets.wordmark, height: wide ? 44 : 32),
                        SizedBox(height: wide ? 56 : 40),
                        Text(
                          _managing ? tr('Gerir perfis') : tr('Quem está a ver?'),
                          style: (wide ? t.displaySmall : t.headlineMedium)?.copyWith(fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _managing ? tr('Escolhe um perfil para o editar') : tr('Escolhe um perfil para continuar'),
                          style: t.titleMedium?.copyWith(color: VvColors.textMuted, fontWeight: FontWeight.w400),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: wide ? 56 : 36),
                        Wrap(
                          spacing: wide ? 40 : 18,
                          runSpacing: 28,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final p in list)
                              _ProfileTile(
                                profile: p,
                                size: size,
                                selected: p.id == activeId,
                                managing: _managing,
                                onTap: () => _select(p),
                                onManage: () => _openEditor(p),
                              ),
                            if (list.length < maxProfiles) _AddTile(size: size, onTap: () => _openEditor()),
                          ],
                        ),
                        SizedBox(height: wide ? 64 : 44),
                        TextButton(
                          onPressed: () => setState(() => _managing = !_managing),
                          child: Text(_managing ? tr('Concluído') : tr('Gerir perfis')),
                        ),
                        const SizedBox(height: 4),
                        if (!_managing)
                          Text(tr('Mantém premido um perfil para o editar'), style: t.bodySmall, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileTile extends StatefulWidget {
  const _ProfileTile({
    required this.profile,
    required this.size,
    required this.selected,
    required this.managing,
    required this.onTap,
    required this.onManage,
  });

  final Profile profile;
  final double size;
  final bool selected;
  final bool managing;
  final VoidCallback onTap;
  final VoidCallback onManage;

  @override
  State<_ProfileTile> createState() => _ProfileTileState();
}

class _ProfileTileState extends State<_ProfileTile> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final size = widget.size;
    final ring = widget.selected || _hover || _focus;
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onManage,
        onSecondaryTap: widget.onManage,
        child: SizedBox(
          width: size + 24,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ring ? (_focus ? VvColors.pink : Colors.white) : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ProfileAvatar(profile: widget.profile, size: size),
                        if (widget.managing)
                          Container(
                            width: size,
                            height: size,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: VvColors.scrim),
                            child: Icon(Icons.edit_rounded, size: size * 0.26),
                          ),
                      ],
                    ),
                  ),
                  if (widget.profile.isDefault)
                    Positioned(
                      right: 2,
                      bottom: 6,
                      child: Container(
                        width: size * 0.24,
                        height: size * 0.24,
                        decoration: BoxDecoration(
                          gradient: VvColors.brand,
                          shape: BoxShape.circle,
                          border: Border.all(color: VvColors.canvas, width: 3),
                        ),
                        child: Icon(Icons.star_rounded, size: size * 0.13, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                widget.profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.titleMedium?.copyWith(
                  fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w400,
                  color: widget.selected ? VvColors.text : VvColors.textMuted,
                ),
              ),
              if (widget.profile.isDefault)
                Text(tr('PRINCIPAL'),
                    style: t.labelSmall?.copyWith(color: VvColors.pink, letterSpacing: 1.4, fontWeight: FontWeight.w700))
              else if (widget.profile.isKids)
                Text(tr('INFANTIL'),
                    style: t.labelSmall?.copyWith(color: VvColors.textFaint, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tr('Adicionar perfil'),
        excludeSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size + 24,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    width: size,
                    height: size,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x14FFFFFF)),
                    child: Icon(Icons.add_rounded, size: size * 0.32, color: VvColors.textMuted),
                  ),
                ),
                const SizedBox(height: 14),
                Text(tr('Adicionar perfil'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: VvColors.textMuted,
                          fontWeight: FontWeight.w400,
                        )),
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
      title: Text(profile == null ? tr('Novo perfil') : tr('Editar perfil')),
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
              decoration: InputDecoration(hintText: tr('Nome')),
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
              title: Text(tr('Perfil infantil')),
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
            child: Text(tr('Apagar')),
          ),
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(tr('Cancelar'))),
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
          child: Text(tr('Guardar')),
        ),
      ],
    );
  }
}
