import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/select_chip.dart';
import '../../movies/models/movie.dart';
import '../models/admin_models.dart';
import '../services/admin_catalog_service.dart';
import '../view_models/admin_view_models.dart';
import '../widgets/admin_form.dart';
import '../widgets/admin_layout.dart';

/// The data of the movie editor: the movie (null when creating) and every genre.
typedef MovieEditorData = (Movie?, List<AdminGenre>);

/// "Películas": the catalog with search and a "showing / upcoming" filter.
class AdminMoviesScreen extends StatelessWidget {
  const AdminMoviesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<Movie>>();
    final upcoming = vm.filters['upcoming'];
    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Contenido',
        title: 'Películas',
        subtitle: 'Lo que aparece en Cartelera y Estrenos.',
        action: FilledButton.icon(
          onPressed: () => context.go('/admin/peliculas/nueva'),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nueva película'),
        ),
      ),
      children: [
        AdminSearchBar(hint: 'Buscar por título', initial: vm.text, onSearch: vm.search),
        const SizedBox(height: 12),
        Wrap(
          children: [
            SelectChip(
              label: 'Todas',
              selected: upcoming == null,
              onTap: () => vm.setFilter('upcoming', null),
            ),
            SelectChip(
              label: 'En cartelera',
              selected: upcoming == 'false',
              onTap: () => vm.setFilter('upcoming', 'false'),
            ),
            SelectChip(
              label: 'Próximamente',
              selected: upcoming == 'true',
              onTap: () => vm.setFilter('upcoming', 'true'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'No hay películas con ese filtro.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} ${vm.total == 1 ? 'película' : 'películas'}',
                children: [
                  for (final movie in vm.items)
                    AdminRowTile(
                      leading: _Poster(url: movie.posterUrl),
                      title: movie.title,
                      subtitle: [
                        '${movie.year}',
                        movie.durationLabel,
                        ?movie.classification,
                        if (movie.genres.isNotEmpty) movie.genres.map((g) => g.name).join(', '),
                      ].join(' · '),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (movie.isUpcoming)
                            const AdminBadge('Próximamente', icon: Icons.schedule),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => context.go('/admin/peliculas/${movie.id}'),
                    ),
                ],
              ),
              if (vm.hasMore)
                AdminLoadMore(
                  loading: vm.loadingMore,
                  onPressed: vm.loadMore,
                  shown: vm.items.length,
                  total: vm.total,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        width: 40,
        height: 60,
        color: scheme.surfaceContainerHighest,
        child: url == null
            ? Icon(Icons.movie_outlined, color: scheme.onSurfaceVariant)
            : CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) =>
                    Icon(Icons.movie_outlined, color: scheme.onSurfaceVariant),
              ),
      ),
    );
  }
}

/// /admin/peliculas/nueva and /admin/peliculas/:id.
class AdminMovieFormScreen extends StatefulWidget {
  const AdminMovieFormScreen({super.key, this.movieId});

  final int? movieId;

  @override
  State<AdminMovieFormScreen> createState() => _AdminMovieFormScreenState();
}

class _AdminMovieFormScreenState extends AdminEditorState<AdminMovieFormScreen, MovieEditorData> {
  final _title = TextEditingController();
  final _synopsis = TextEditingController();
  final _year = TextEditingController(text: '${DateTime.now().year}');
  final _duration = TextEditingController();
  final _rating = TextEditingController();
  final _poster = TextEditingController();
  final _backdrop = TextEditingController();
  final _trailer = TextEditingController();
  String? _classification;
  DateTime? _releaseDate;
  bool _upcoming = false;
  List<int> _genreIds = [];

  bool get _editing => widget.movieId != null;

  @override
  void fill(MovieEditorData data) {
    final movie = data.$1;
    if (movie == null) return;
    _title.text = movie.title;
    _synopsis.text = movie.synopsis;
    _year.text = '${movie.year}';
    _duration.text = '${movie.durationMin}';
    _rating.text = movie.rating?.toString() ?? '';
    _poster.text = movie.posterUrl ?? '';
    _backdrop.text = movie.backdropUrl ?? '';
    _trailer.text = movie.trailerUrl ?? '';
    _classification = movie.classification;
    _releaseDate = movie.releaseDate;
    _upcoming = movie.isUpcoming;
    _genreIds = movie.genres.map((g) => g.id).toList();
  }

  @override
  void dispose() {
    for (final c in [_title, _synopsis, _year, _duration, _rating, _poster, _backdrop, _trailer]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _body => {
    'title': _title.text.trim(),
    'synopsis': _synopsis.text.trim(),
    'year': parseInt(_year.text),
    'durationMin': parseInt(_duration.text),
    'classification': _classification,
    'rating': parseDecimal(_rating.text),
    'posterUrl': emptyToNull(_poster.text),
    'backdropUrl': emptyToNull(_backdrop.text),
    'trailerUrl': emptyToNull(_trailer.text),
    'releaseDate': _releaseDate == null ? null : DateFormatEs.isoDay(_releaseDate!),
    'isUpcoming': _upcoming,
    'genreIds': _genreIds,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEditorViewModel<MovieEditorData>>();
    final service = context.read<AdminCatalogService>();
    final errors = vm.fieldErrors;
    return AdminPage(
      header: AdminPageHeader(
        backPath: '/admin/peliculas',
        backLabel: 'Películas',
        eyebrow: _editing ? 'Editar película' : 'Nueva película',
        title: _editing ? (vm.data?.$1?.title ?? 'Película') : 'Nueva película',
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => Form(
            key: formKey,
            child: AdminFormCard(
              title: 'Datos de la película',
              shakes: vm.shakes,
              saving: vm.saving,
              deleting: vm.deleting,
              errorMessage: vm.errorMessage,
              saveLabel: _editing ? 'Guardar cambios' : 'Crear película',
              onSave: () => submit(
                () => service.saveMovie(_body, id: widget.movieId),
                success: _editing ? 'Película actualizada' : 'Película creada',
                backPath: '/admin/peliculas',
              ),
              onDelete: !_editing
                  ? null
                  : () => remove(
                      () => service.deleteMovie(widget.movieId!),
                      title: '¿Eliminar «${_title.text}»?',
                      message:
                          'Se borran también sus funciones, reseñas y favoritos. '
                          'No se puede si tiene reservas en funciones próximas.',
                      success: 'Película eliminada',
                      backPath: '/admin/peliculas',
                    ),
              children: [
                AuthField(
                  controller: _title,
                  label: 'Título',
                  icon: Icons.title,
                  serverError: errors['title'],
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el título' : null,
                ),
                AuthField(
                  controller: _synopsis,
                  label: 'Sinopsis',
                  icon: Icons.notes,
                  maxLines: 4,
                  serverError: errors['synopsis'],
                  validator: (v) => (v ?? '').trim().length < 10 ? 'Al menos 10 caracteres' : null,
                ),
                AdminFieldRow(
                  children: [
                    AuthField(
                      controller: _year,
                      label: 'Año',
                      icon: Icons.calendar_today_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      serverError: errors['year'],
                      validator: (v) {
                        final n = parseInt(v ?? '');
                        return n == null || n < 1900 || n > 2100 ? 'Entre 1900 y 2100' : null;
                      },
                    ),
                    AuthField(
                      controller: _duration,
                      label: 'Duración (min)',
                      icon: Icons.timer_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      serverError: errors['durationMin'],
                      validator: (v) {
                        final n = parseInt(v ?? '');
                        return n == null || n < 30 || n > 400 ? 'Entre 30 y 400' : null;
                      },
                    ),
                  ],
                ),
                AdminFieldRow(
                  children: [
                    AdminDropdown<String?>(
                      label: 'Clasificación',
                      icon: Icons.shield_outlined,
                      value: _classification,
                      error: errors['classification'],
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Sin clasificar')),
                        for (final c in movieClassifications)
                          DropdownMenuItem(value: c, child: Text(c)),
                      ],
                      onChanged: (v) => setState(() => _classification = v),
                    ),
                    AuthField(
                      controller: _rating,
                      label: 'Calificación de la crítica (0–10)',
                      icon: Icons.star_outline,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      serverError: errors['rating'],
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) return null;
                        final n = parseDecimal(v!);
                        return n == null || n < 0 || n > 10 ? 'Entre 0 y 10' : null;
                      },
                    ),
                  ],
                ),
                AdminFieldRow(
                  children: [
                    AdminDateTimeField(
                      label: 'Fecha de estreno',
                      value: _releaseDate,
                      withTime: false,
                      clearable: true,
                      error: errors['releaseDate'],
                      onChanged: (v) => setState(() => _releaseDate = v),
                    ),
                    AdminSwitchRow(
                      title: 'Próximo estreno',
                      subtitle: 'Aparece en Estrenos hasta su fecha',
                      value: _upcoming,
                      onChanged: (v) => setState(() => _upcoming = v),
                    ),
                  ],
                ),
                AdminChipSelector<int>(
                  label: 'Géneros',
                  options: [for (final g in vm.data?.$2 ?? const <AdminGenre>[]) g.id],
                  selected: _genreIds,
                  labelOf: (id) => vm.data!.$2.firstWhere((g) => g.id == id).name,
                  error: errors['genreIds'],
                  onChanged: (ids) => setState(() => _genreIds = ids),
                ),
                ImageUrlField(
                  controller: _poster,
                  label: 'Póster (URL)',
                  error: errors['posterUrl'],
                ),
                ImageUrlField(
                  controller: _backdrop,
                  label: 'Fondo (URL)',
                  aspectRatio: 16 / 9,
                  error: errors['backdropUrl'],
                ),
                AuthField(
                  controller: _trailer,
                  label: 'Tráiler (URL de YouTube)',
                  icon: Icons.play_circle_outline,
                  keyboardType: TextInputType.url,
                  serverError: errors['trailerUrl'],
                  validator: ImageUrlField.validate,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Géneros": add, rename in place and delete (409 while a movie uses it).
class AdminGenresScreen extends StatefulWidget {
  const AdminGenresScreen({super.key});

  @override
  State<AdminGenresScreen> createState() => _AdminGenresScreenState();
}

class _AdminGenresScreenState extends State<AdminGenresScreen> {
  final _newName = TextEditingController();
  final _rename = TextEditingController();
  int? _editing;

  @override
  void dispose() {
    _newName.dispose();
    _rename.dispose();
    super.dispose();
  }

  Future<void> _run(Object id, Future<void> Function() action, String success) async {
    final vm = context.read<AdminListViewModel<AdminGenre>>();
    final error = await vm.runAction(id, action);
    if (!mounted) return;
    showAdminSnack(context, error ?? success, error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<AdminGenre>>();
    final service = context.read<AdminCatalogService>();
    return AdminPage(
      onRefresh: vm.load,
      header: const AdminPageHeader(
        eyebrow: 'Contenido',
        title: 'Géneros',
        subtitle: 'Los filtros de la cartelera. Un género en uso no se puede eliminar.',
      ),
      children: [
        AdminSectionCard(
          title: 'Nuevo género',
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newName,
                    decoration: const InputDecoration(
                      labelText: 'Nombre',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    onSubmitted: (_) => _add(service),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: vm.busy.contains('new') ? null : () => _add(service),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar'),
                ),
              ],
            ),
          ],
        ),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => AdminSectionCard(
            title: '${vm.items.length} géneros',
            children: [
              for (final genre in vm.items)
                _editing == genre.id
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _rename,
                                autofocus: true,
                                decoration: const InputDecoration(labelText: 'Nuevo nombre'),
                                onSubmitted: (_) => _saveRename(service, genre),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Guardar',
                              onPressed: () => _saveRename(service, genre),
                              icon: const Icon(Icons.check),
                            ),
                            IconButton(
                              tooltip: 'Cancelar',
                              onPressed: () => setState(() => _editing = null),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      )
                    : AdminRowTile(
                        icon: Icons.label_outline,
                        title: genre.name,
                        subtitle:
                            '${genre.moviesCount} ${genre.moviesCount == 1 ? 'película' : 'películas'} · /${genre.genre.slug}',
                        trailing: vm.busy.contains(genre.id)
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Renombrar',
                                    onPressed: () => setState(() {
                                      _editing = genre.id;
                                      _rename.text = genre.name;
                                    }),
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                  ),
                                  IconButton(
                                    tooltip: genre.moviesCount > 0 ? 'En uso' : 'Eliminar',
                                    onPressed: () => _delete(service, genre),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                      ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _add(AdminCatalogService service) async {
    final name = _newName.text.trim();
    if (name.length < 2) {
      showAdminSnack(context, 'El nombre necesita al menos 2 letras', error: true);
      return;
    }
    await _run('new', () => service.saveGenre(name), 'Género «$name» agregado');
    if (mounted) _newName.clear();
  }

  Future<void> _saveRename(AdminCatalogService service, AdminGenre genre) async {
    final name = _rename.text.trim();
    setState(() => _editing = null);
    if (name.isEmpty || name == genre.name) return;
    await _run(genre.id, () => service.saveGenre(name, id: genre.id), 'Género renombrado');
  }

  Future<void> _delete(AdminCatalogService service, AdminGenre genre) async {
    final ok = await confirmAdminAction(
      context,
      title: '¿Eliminar «${genre.name}»?',
      message: genre.moviesCount > 0
          ? 'Lo usan ${genre.moviesCount} películas: quítalo de ellas antes de eliminarlo.'
          : 'Desaparece de los filtros de la cartelera.',
    );
    if (!ok) return;
    await _run(genre.id, () => service.deleteGenre(genre.id), 'Género eliminado');
  }
}
