import 'package:material_ui/material_ui.dart';

/// Logo mark + "MIRA +" wordmark.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 28});

  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleLarge;
    return Semantics(
      label: 'Mira+',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/brand/mira-plus-logo-sm.png', height: height),
          const SizedBox(width: 10),
          Text('MIRA', style: style),
          const SizedBox(width: 4),
          Text('+', style: style?.copyWith(color: theme.colorScheme.secondary)),
        ],
      ),
    );
  }
}
