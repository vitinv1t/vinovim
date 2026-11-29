import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Brand image paths bundled with the app.
abstract final class VvAssets {
  static const String symbol = 'assets/branding/symbol/vinovim-symbol.png';
  static const String wordmark = 'assets/branding/wordmark/vinovim-wordmark-white.png';
  static const String viniHappy = 'assets/branding/mascot/vini-happy.png';
  static const String viniSad = 'assets/branding/mascot/vini-sad.png';
  static const String viniSleepy = 'assets/branding/mascot/vini-sleepy.png';
  static const String viniPopcorn = 'assets/branding/mascot/vini-popcorn.png';
  static const String viniHmm = 'assets/branding/mascot/vini-hmm.png';
  static const String viniLove = 'assets/branding/mascot/vini-love.png';
  static const String viniCinema = 'assets/branding/mascot/vini-cinema.png';
}

/// Network image with a quiet placeholder and a graceful fallback.
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.alignment = Alignment.center});

  final String? url;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null || u.isEmpty) return const _ImageFallback();
    return Image.network(
      u,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const _ImageFallback(),
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          child: child,
        );
      },
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [VvColors.surfaceHigher, VvColors.surface],
          ),
        ),
        child: Center(
          child: Opacity(opacity: 0.35, child: Image.asset(VvAssets.symbol, width: 40)),
        ),
      );
}

/// Shared layout constants.
abstract final class VvLayout {
  static const double pagePadding = 24;
  static const double posterWidth = 148;
  static const double wideBreakpoint = 840;

  /// Height of the floating phone navigation bar, margins included.
  static const double bottomBarSpace = 96;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

  static double hPad(BuildContext context) => isWide(context) ? 48 : 18;

  /// Space kept free under the floating top navigation on wide windows.
  static double topInset(BuildContext context) => isWide(context) ? 96 : 0;

  /// Poster width for rows: about six per row on desktop, three on phones.
  static double posterWidthOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (isWide(context)) return ((width - 96) / 6.6).clamp(150.0, 240.0);
    return ((width - 36) / 2.9).clamp(104.0, 150.0);
  }

  /// Free space at the end of scrolling pages (keeps the last row above the
  /// floating phone bar).
  static double endSpace(BuildContext context) => MediaQuery.paddingOf(context).bottom + 40;
}

/// Section title used above rows and lists.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(VvLayout.hPad(context), 28, VvLayout.hPad(context), 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Full-area message with the mascot: empty states and errors.
class MascotMessage extends StatelessWidget {
  const MascotMessage({
    super.key,
    required this.image,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
  });

  final String image;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(image, height: compact ? 120 : 190, filterQuality: FilterQuality.medium),
              const SizedBox(height: 18),
              Text(title, style: t.headlineSmall, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, style: t.bodyMedium, textAlign: TextAlign.center),
              ],
              if (action != null) ...[const SizedBox(height: 22), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error state with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.compact = false});

  final Object error;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) => MascotMessage(
        image: VvAssets.viniSad,
        compact: compact,
        title: tr('Algo correu mal'),
        message: describeError(error),
        action: onRetry == null
            ? null
            : OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('Tentar de novo')),
              ),
      );
}

/// Human message for an exception (never a stack trace).
String describeError(Object error) {
  final text = error.toString();
  if (text.startsWith('Exception: ')) return text.substring('Exception: '.length);
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return tr('Sem ligação à internet.');
  }
  return text.length > 220 ? '${text.substring(0, 220)}…' : text;
}

/// Centered progress indicator.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6)),
      );
}

/// Text painted with the brand gradient.
class BrandGradientText extends StatelessWidget {
  const BrandGradientText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (rect) => VvColors.brand.createShader(rect),
        child: Text(text, style: style),
      );
}

/// Shows a short message at the bottom of the screen.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
