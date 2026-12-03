import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Network image stored in our DB, with a branded fallback.
class MovieImage extends StatelessWidget {
  const MovieImage({
    super.key,
    required this.url,
    required this.title,
    this.alignment = Alignment.center,
  });

  final String? url;
  final String title;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _Fallback(title: title);
    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      alignment: alignment,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (context, _) => ColoredBox(color: Theme.of(context).colorScheme.surface),
      errorWidget: (context, _, _) => _Fallback(title: title),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.colorScheme.primary, theme.colorScheme.surface],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        ),
      ),
    );
  }
}
