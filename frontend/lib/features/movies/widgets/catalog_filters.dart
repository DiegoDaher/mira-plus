import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/genre.dart';

/// Search field + genre + year dropdowns.
class CatalogFilters extends StatelessWidget {
  const CatalogFilters({
    super.key,
    required this.genres,
    required this.years,
    required this.selectedGenre,
    required this.selectedYear,
    required this.onQueryChanged,
    required this.onGenreChanged,
    required this.onYearChanged,
    this.stacked = false,
  });

  final List<Genre> genres;
  final List<int> years;
  final String? selectedGenre;
  final int? selectedYear;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onGenreChanged;
  final ValueChanged<int?> onYearChanged;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: onQueryChanged,
      textInputAction: TextInputAction.search,
      decoration: const InputDecoration(
        hintText: 'Buscar por título…',
        prefixIcon: Icon(Icons.search, size: 20),
      ),
    );
    final genre = _Dropdown<String>(
      label: 'Género',
      value: selectedGenre,
      items: [for (final g in genres) (g.slug, g.name)],
      onChanged: onGenreChanged,
    );
    final year = _Dropdown<int>(
      label: 'Año',
      value: selectedYear,
      items: [for (final y in years) (y, '$y')],
      onChanged: onYearChanged,
    );

    if (stacked) {
      return Column(
        children: [
          search,
          const SizedBox(height: 10),
          Row(children: [Expanded(child: genre), const SizedBox(width: 10), Expanded(child: year)]),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: search),
        const SizedBox(width: 10),
        SizedBox(width: 190, child: genre),
        const SizedBox(width: 10),
        SizedBox(width: 150, child: year),
      ],
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: label,
      child: DropdownButtonFormField<T?>(
        initialValue: value,
        isExpanded: true,
        onChanged: onChanged,
        borderRadius: BorderRadius.circular(AppRadius.md),
        dropdownColor: theme.colorScheme.surfaceContainerHighest,
        icon: const Icon(Icons.keyboard_arrow_down, size: 20),
        style: theme.textTheme.labelMedium,
        items: [
          DropdownMenuItem<T?>(
            value: null,
            child: Text('$label: todos', overflow: TextOverflow.ellipsis),
          ),
          for (final (v, text) in items)
            DropdownMenuItem<T?>(value: v, child: Text(text, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
