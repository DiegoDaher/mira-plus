import 'package:material_ui/material_ui.dart';

/// Uppercase monospace eyebrow label, e.g. "ENTORNO DE DEMOSTRACIÓN".
class MonoLabel extends StatelessWidget {
  const MonoLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return Text(text.toUpperCase(), style: color == null ? style : style?.copyWith(color: color));
  }
}
