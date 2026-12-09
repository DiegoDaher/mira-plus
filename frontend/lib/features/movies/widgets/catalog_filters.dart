import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../models/genre.dart';
import '../models/movie_sort.dart';

/// Search field + genre, year and sort dropdowns.
///
/// The fields are uncontrolled: to reset them, rebuild the widget with a new `key`.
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
    this.selectedSort,
    this.onSortChanged,
    this.initialQuery = '',
    this.stacked = false,
  });

  final List<Genre> genres;
  final List<int> years;
  final String? selectedGenre;
  final int? selectedYear;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String?> onGenreChanged;
  final ValueChanged<int?> onYearChanged;
  final MovieSort? selectedSort;

  /// Without it the sort dropdown is hidden.
  final ValueChanged<MovieSort?>? onSortChanged;
  final String initialQuery;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final search = TextFormField(
      initialValue: initialQuery,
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
    final sort = onSortChanged == null
        ? null
        : _Dropdown<MovieSort>(
            label: 'Orden',
            nullLabel: 'Orden: predeterminado',
            value: selectedSort,
            items: [for (final s in MovieSort.values) (s, s.label)],
            onChanged: onSortChanged!,
          );

    if (stacked) {
      return Column(
        children: [
          search,
          const SizedBox(height: 10),
          Row(children: [Expanded(child: genre), const SizedBox(width: 10), Expanded(child: year)]),
          if (sort != null) ...[const SizedBox(height: 10), sort],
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
        if (sort != null) ...[const SizedBox(width: 10), SizedBox(width: 200, child: sort)],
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
    this.nullLabel,
  });

  final String label;
  final String? nullLabel;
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
            child: Text(nullLabel ?? '$label: todos', overflow: TextOverflow.ellipsis),
          ),
          for (final (v, text) in items)
            DropdownMenuItem<T?>(value: v, child: Text(text, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
