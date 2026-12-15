import 'package:material_ui/material_ui.dart';

/// Single-choice filter chip used in horizontal filter rows (city, date…).
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chipTheme = Theme.of(context).chipTheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: icon == null ? null : Icon(icon, size: 16),
        label: Text(label),
        selected: selected,
        labelStyle: selected ? chipTheme.secondaryLabelStyle : chipTheme.labelStyle,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
