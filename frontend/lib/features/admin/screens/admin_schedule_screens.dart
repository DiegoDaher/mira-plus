import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/select_chip.dart';
import '../../cinemas/models/cinema.dart';
import '../../events/models/cinema_event.dart';
import '../../movies/models/movie.dart';
import '../../showtimes/models/showtime.dart';
import '../models/admin_models.dart';
import '../services/admin_schedule_service.dart';
import '../view_models/admin_view_models.dart';
import '../widgets/admin_form.dart';
import '../widgets/admin_layout.dart';

typedef ShowtimeEditorData = (AdminShowtime?, List<Movie>, List<Cinema>);
typedef EventEditorData = (CinemaEvent?, List<Movie>, List<Cinema>);

String _when(DateTime d) =>
    '${DateFormatEs.weekdayShort(d)} ${DateFormatEs.short(d)} · ${DateFormatEs.time(d)}';

/// "Funciones": the schedule by cinema and day (upcoming by default).
class AdminShowtimesScreen extends StatelessWidget {
  const AdminShowtimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<AdminShowtime>>();
    final cinemas = context.watch<AdminEditorViewModel<List<Cinema>>>().data ?? const <Cinema>[];
    final today = DateTime.now();
    final days = List.generate(7, (i) => DateTime(today.year, today.month, today.day + i));
    final selectedDay = vm.filters['date'];
    final cinemaId = int.tryParse(vm.filters['cinemaId'] ?? '');

    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Operación',
        title: 'Funciones',
        subtitle: 'Cada función ocupa la duración de la película más 15 min de limpieza.',
        action: FilledButton.icon(
          onPressed: () => context.go('/admin/funciones/nueva'),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nueva función'),
        ),
      ),
      children: [
        AdminDropdown<int?>(
          label: 'Cine',
          icon: Icons.location_city_outlined,
          value: cinemaId,
          items: [
            const DropdownMenuItem(value: null, child: Text('Todos los cines')),
            for (final c in cinemas) DropdownMenuItem(value: c.id, child: Text(c.name)),
          ],
          onChanged: (v) => vm.setFilter('cinemaId', v?.toString()),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SelectChip(
                label: 'Próximas',
                selected: selectedDay == null,
                onTap: () => vm.setFilter('date', null),
              ),
              for (final (i, d) in days.indexed)
                SelectChip(
                  label: i == 0 ? 'Hoy' : '${DateFormatEs.weekdayShort(d)} ${d.day}',
                  selected: selectedDay == DateFormatEs.isoDay(d),
                  onTap: () => vm.setFilter('date', DateFormatEs.isoDay(d)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'No hay funciones con estos filtros.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} ${vm.total == 1 ? 'función' : 'funciones'}',
                children: [
                  for (final item in vm.items)
                    AdminRowTile(
                      icon: Icons.schedule_outlined,
                      title: '${_when(item.showtime.startsAt)} · ${item.showtime.movie.title}',
                      subtitle:
                          '${item.showtime.cinema.name} · ${item.showtime.room.name} '
                          '(${item.showtime.room.format.label}) · ${item.showtime.language.short} · '
                          '${item.showtime.priceLabel}',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.hasReservations)
                            AdminBadge(
                              '${item.reservationsCount} ${item.reservationsCount == 1 ? 'reserva' : 'reservas'}',
                              icon: Icons.confirmation_number_outlined,
                            ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => context.go('/admin/funciones/${item.id}'),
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

/// /admin/funciones/nueva and /admin/funciones/:id. With confirmed reservations only
/// price and language can change (the API answers 409 otherwise).
class AdminShowtimeFormScreen extends StatefulWidget {
  const AdminShowtimeFormScreen({super.key, this.showtimeId});

  final int? showtimeId;

  @override
  State<AdminShowtimeFormScreen> createState() => _AdminShowtimeFormScreenState();
}

class _AdminShowtimeFormScreenState
    extends AdminEditorState<AdminShowtimeFormScreen, ShowtimeEditorData> {
  final _price = TextEditingController(text: '85');
  int? _movieId;
  int? _cinemaId;
  int? _roomId;
  DateTime? _startsAt;
  ShowtimeLanguage _language = ShowtimeLanguage.sub;

  bool get _editing => widget.showtimeId != null;

  @override
  void fill(ShowtimeEditorData data) {
    final item = data.$1;
    if (item == null) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _startsAt = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 19);
      return;
    }
    final s = item.showtime;
    _movieId = s.movie.id;
    _cinemaId = s.cinema.id;
    _roomId = s.room.id;
    _startsAt = s.startsAt;
    _language = s.language;
    _price.text = s.price == s.price.roundToDouble() ? '${s.price.toInt()}' : '${s.price}';
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Map<String, dynamic> _body(bool locked) => {
    if (!locked) ...{
      'movieId': _movieId,
      'roomId': _roomId,
      'startsAt': _startsAt?.toUtc().toIso8601String(),
    },
    'price': parseDecimal(_price.text),
    'language': _language.apiValue,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEditorViewModel<ShowtimeEditorData>>();
    final service = context.read<AdminScheduleService>();
    final errors = vm.fieldErrors;
    final data = vm.data;
    final locked = data?.$1?.hasReservations ?? false;
    final rooms = data?.$3.where((c) => c.id == _cinemaId).firstOrNull?.rooms ?? const <Room>[];

    return AdminPage(
      header: AdminPageHeader(
        backPath: '/admin/funciones',
        backLabel: 'Funciones',
        eyebrow: _editing ? 'Editar función' : 'Nueva función',
        title: _editing ? (data?.$1?.showtime.movie.title ?? 'Función') : 'Nueva función',
        subtitle: _editing && data?.$1 != null ? _when(data!.$1!.showtime.startsAt) : null,
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => Form(
            key: formKey,
            child: AdminFormCard(
              title: 'Horario',
              shakes: vm.shakes,
              saving: vm.saving,
              deleting: vm.deleting,
              errorMessage: vm.errorMessage,
              saveLabel: _editing ? 'Guardar cambios' : 'Programar función',
              onSave: () {
                if (!locked && (_movieId == null || _roomId == null || _startsAt == null)) {
                  showAdminSnack(context, 'Elige película, sala y horario', error: true);
                  return;
                }
                submit(
                  () => service.saveShowtime(_body(locked), id: widget.showtimeId),
                  success: _editing ? 'Función actualizada' : 'Función programada',
                  backPath: '/admin/funciones',
                );
              },
              onDelete: !_editing
                  ? null
                  : () => remove(
                      () => service.deleteShowtime(widget.showtimeId!),
                      title: '¿Eliminar esta función?',
                      message: 'No se puede si tiene reservas confirmadas.',
                      success: 'Función eliminada',
                      backPath: '/admin/funciones',
                    ),
              children: [
                if (locked)
                  AdminRowTile(
                    icon: Icons.lock_outline,
                    title: 'Con reservas confirmadas',
                    subtitle:
                        'Ya hay ${data!.$1!.reservationsCount} reservas: solo puedes cambiar el precio o el idioma.',
                  ),
                AdminDropdown<int>(
                  label: 'Película',
                  icon: Icons.movie_outlined,
                  value: _movieId,
                  error: errors['movieId'],
                  items: [
                    for (final m in data?.$2 ?? const <Movie>[])
                      DropdownMenuItem(value: m.id, child: Text('${m.title} · ${m.durationLabel}')),
                  ],
                  onChanged: locked ? null : (v) => setState(() => _movieId = v),
                ),
                AdminFieldRow(
                  children: [
                    AdminDropdown<int>(
                      label: 'Cine',
                      icon: Icons.location_city_outlined,
                      value: _cinemaId,
                      items: [
                        for (final c in data?.$3 ?? const <Cinema>[])
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: locked
                          ? null
                          : (v) => setState(() {
                              _cinemaId = v;
                              _roomId = null;
                            }),
                    ),
                    AdminDropdown<int>(
                      key: ValueKey('rooms-$_cinemaId'),
                      label: 'Sala',
                      icon: Icons.meeting_room_outlined,
                      value: _roomId,
                      error: errors['roomId'],
                      items: [
                        for (final r in rooms)
                          DropdownMenuItem(
                            value: r.id,
                            child: Text('${r.name} · ${r.format.label}'),
                          ),
                      ],
                      onChanged: locked ? null : (v) => setState(() => _roomId = v),
                    ),
                  ],
                ),
                AdminDateTimeField(
                  label: 'Inicio',
                  value: _startsAt,
                  error: errors['startsAt'],
                  onChanged: locked ? (_) {} : (v) => setState(() => _startsAt = v),
                ),
                AdminFieldRow(
                  children: [
                    AuthField(
                      controller: _price,
                      label: 'Precio (MXN)',
                      icon: Icons.payments_outlined,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      serverError: errors['price'],
                      helperText: 'VIP suma \$40 por asiento',
                      validator: (v) {
                        final n = parseDecimal(v ?? '');
                        return n == null || n < 0 || n > 9999 ? 'Entre 0 y 9999' : null;
                      },
                    ),
                    AdminDropdown<ShowtimeLanguage>(
                      label: 'Idioma',
                      icon: Icons.translate,
                      value: _language,
                      error: errors['language'],
                      items: [
                        for (final l in ShowtimeLanguage.values)
                          DropdownMenuItem(value: l, child: Text(l.label)),
                      ],
                      onChanged: (v) => setState(() => _language = v ?? _language),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Eventos": festivals, premieres… finished ones included.
class AdminEventsScreen extends StatelessWidget {
  const AdminEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<CinemaEvent>>();
    final now = DateTime.now();
    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Contenido',
        title: 'Eventos',
        subtitle: 'Festivales, premieres, maratones y funciones especiales.',
        action: FilledButton.icon(
          onPressed: () => context.go('/admin/eventos/nuevo'),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nuevo evento'),
        ),
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'No hay eventos.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} eventos',
                children: [
                  for (final event in vm.items)
                    AdminRowTile(
                      icon: event.type.icon,
                      title: event.title,
                      subtitle:
                          '${event.type.label} · ${event.cinema?.name ?? ''} · '
                          '${DateFormatEs.range(event.startsAt, event.endsAt)}',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if ((event.endsAt ?? event.startsAt).isBefore(now))
                            AdminBadge(
                              'Terminado',
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => context.go('/admin/eventos/${event.id}'),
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

/// /admin/eventos/nuevo and /admin/eventos/:id.
class AdminEventFormScreen extends StatefulWidget {
  const AdminEventFormScreen({super.key, this.eventId});

  final int? eventId;

  @override
  State<AdminEventFormScreen> createState() => _AdminEventFormScreenState();
}

class _AdminEventFormScreenState extends AdminEditorState<AdminEventFormScreen, EventEditorData> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _poster = TextEditingController();
  final _price = TextEditingController();
  final _capacity = TextEditingController();
  EventType _type = EventType.premiere;
  int? _cinemaId;
  DateTime? _startsAt;
  DateTime? _endsAt;
  List<int> _movieIds = [];

  bool get _editing => widget.eventId != null;

  @override
  void fill(EventEditorData data) {
    final event = data.$1;
    if (event == null) {
      final d = DateTime.now().add(const Duration(days: 7));
      _startsAt = DateTime(d.year, d.month, d.day, 20);
      return;
    }
    _title.text = event.title;
    _description.text = event.description;
    _poster.text = event.posterUrl ?? '';
    _price.text = event.price?.toString() ?? '';
    _capacity.text = event.capacity?.toString() ?? '';
    _type = event.type;
    _cinemaId = event.cinema?.id;
    _startsAt = event.startsAt;
    _endsAt = event.endsAt;
    _movieIds = event.movies.map((m) => m.id).toList();
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _poster, _price, _capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _body => {
    'cinemaId': _cinemaId,
    'title': _title.text.trim(),
    'type': _type.apiValue,
    'description': _description.text.trim(),
    'posterUrl': emptyToNull(_poster.text),
    'startsAt': _startsAt?.toUtc().toIso8601String(),
    'endsAt': _endsAt?.toUtc().toIso8601String(),
    'price': parseDecimal(_price.text),
    'capacity': parseInt(_capacity.text),
    'movieIds': _movieIds,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEditorViewModel<EventEditorData>>();
    final service = context.read<AdminScheduleService>();
    final errors = vm.fieldErrors;
    final data = vm.data;
    final movies = data?.$2 ?? const <Movie>[];

    return AdminPage(
      header: AdminPageHeader(
        backPath: '/admin/eventos',
        backLabel: 'Eventos',
        eyebrow: _editing ? 'Editar evento' : 'Nuevo evento',
        title: _editing ? (data?.$1?.title ?? 'Evento') : 'Nuevo evento',
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => Form(
            key: formKey,
            child: AdminFormCard(
              title: 'Datos del evento',
              shakes: vm.shakes,
              saving: vm.saving,
              deleting: vm.deleting,
              errorMessage: vm.errorMessage,
              saveLabel: _editing ? 'Guardar cambios' : 'Crear evento',
              onSave: () {
                if (_cinemaId == null || _startsAt == null) {
                  showAdminSnack(context, 'Elige el cine y la fecha de inicio', error: true);
                  return;
                }
                submit(
                  () => service.saveEvent(_body, id: widget.eventId),
                  success: _editing ? 'Evento actualizado' : 'Evento creado',
                  backPath: '/admin/eventos',
                );
              },
              onDelete: !_editing
                  ? null
                  : () => remove(
                      () => service.deleteEvent(widget.eventId!),
                      title: '¿Eliminar «${_title.text}»?',
                      message: 'Deja de aparecer en Eventos.',
                      success: 'Evento eliminado',
                      backPath: '/admin/eventos',
                    ),
              children: [
                AuthField(
                  controller: _title,
                  label: 'Título',
                  icon: Icons.title,
                  serverError: errors['title'],
                  validator: (v) => (v ?? '').trim().length < 3 ? 'Al menos 3 caracteres' : null,
                ),
                AdminFieldRow(
                  children: [
                    AdminDropdown<EventType>(
                      label: 'Tipo',
                      icon: Icons.celebration_outlined,
                      value: _type,
                      error: errors['type'],
                      items: [
                        for (final t in EventType.values)
                          DropdownMenuItem(value: t, child: Text(t.label)),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                    AdminDropdown<int>(
                      label: 'Cine',
                      icon: Icons.location_city_outlined,
                      value: _cinemaId,
                      error: errors['cinemaId'],
                      items: [
                        for (final c in data?.$3 ?? const <Cinema>[])
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _cinemaId = v),
                    ),
                  ],
                ),
                AuthField(
                  controller: _description,
                  label: 'Descripción',
                  icon: Icons.notes,
                  maxLines: 4,
                  serverError: errors['description'],
                  validator: (v) => (v ?? '').trim().length < 10 ? 'Al menos 10 caracteres' : null,
                ),
                AdminFieldRow(
                  children: [
                    AdminDateTimeField(
                      label: 'Inicio',
                      value: _startsAt,
                      error: errors['startsAt'],
                      onChanged: (v) => setState(() => _startsAt = v),
                    ),
                    AdminDateTimeField(
                      label: 'Fin (opcional)',
                      value: _endsAt,
                      clearable: true,
                      icon: Icons.event_available_outlined,
                      error: errors['endsAt'],
                      onChanged: (v) => setState(() => _endsAt = v),
                    ),
                  ],
                ),
                AdminFieldRow(
                  children: [
                    AuthField(
                      controller: _price,
                      label: 'Precio (opcional)',
                      icon: Icons.payments_outlined,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      serverError: errors['price'],
                      validator: (v) => (v ?? '').trim().isNotEmpty && parseDecimal(v!) == null
                          ? 'Escribe un número'
                          : null,
                    ),
                    AuthField(
                      controller: _capacity,
                      label: 'Cupo (opcional)',
                      icon: Icons.groups_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      serverError: errors['capacity'],
                    ),
                  ],
                ),
                ImageUrlField(
                  controller: _poster,
                  label: 'Póster (URL)',
                  error: errors['posterUrl'],
                ),
                AdminChipSelector<int>(
                  label: 'Películas del evento (en orden de proyección)',
                  options: [for (final m in movies) m.id],
                  selected: _movieIds,
                  labelOf: (id) => movies.firstWhere((m) => m.id == id).title,
                  error: errors['movieIds'],
                  onChanged: (ids) => setState(() => _movieIds = ids),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
