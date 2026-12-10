import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../cinemas/models/cinema.dart';
import '../../reservations/models/reservation.dart';
import '../models/admin_models.dart';
import '../services/admin_venue_service.dart';
import '../view_models/admin_view_models.dart';
import '../widgets/admin_form.dart';
import '../widgets/admin_layout.dart';
import '../widgets/room_layout_preview.dart';

/// "Cines": every branch with its rooms.
class AdminCinemasScreen extends StatelessWidget {
  const AdminCinemasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<Cinema>>();
    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Operación',
        title: 'Cines',
        subtitle: 'Sucursales, sus salas y el mapa de asientos de cada una.',
        action: FilledButton.icon(
          onPressed: () => context.go('/admin/cines/nuevo'),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nuevo cine'),
        ),
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'Todavía no hay cines.',
          builder: (context) => AdminSectionCard(
            title: '${vm.items.length} ${vm.items.length == 1 ? 'cine' : 'cines'}',
            children: [
              for (final cinema in vm.items)
                AdminRowTile(
                  icon: Icons.location_city_outlined,
                  title: cinema.name,
                  subtitle: [
                    ?cinema.city,
                    ?cinema.address,
                    '${cinema.roomTotal} ${cinema.roomTotal == 1 ? 'sala' : 'salas'}',
                  ].join(' · '),
                  onTap: () => context.go('/admin/cines/${cinema.id}'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// /admin/cines/nuevo and /admin/cines/:id (with its rooms).
class AdminCinemaFormScreen extends StatefulWidget {
  const AdminCinemaFormScreen({super.key, this.cinemaId});

  final int? cinemaId;

  @override
  State<AdminCinemaFormScreen> createState() => _AdminCinemaFormScreenState();
}

class _AdminCinemaFormScreenState extends AdminEditorState<AdminCinemaFormScreen, Cinema?> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController(text: 'Durango');

  bool get _editing => widget.cinemaId != null;

  @override
  void fill(Cinema? cinema) {
    if (cinema == null) return;
    _name.text = cinema.name;
    _address.text = cinema.address ?? '';
    _city.text = cinema.city ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEditorViewModel<Cinema?>>();
    final service = context.read<AdminVenueService>();
    final errors = vm.fieldErrors;
    final cinema = vm.data;
    return AdminPage(
      header: AdminPageHeader(
        backPath: '/admin/cines',
        backLabel: 'Cines',
        eyebrow: _editing ? 'Editar cine' : 'Nuevo cine',
        title: _editing ? (cinema?.name ?? 'Cine') : 'Nuevo cine',
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Form(
                key: formKey,
                child: AdminFormCard(
                  title: 'Datos de la sucursal',
                  shakes: vm.shakes,
                  saving: vm.saving,
                  deleting: vm.deleting,
                  errorMessage: vm.errorMessage,
                  saveLabel: _editing ? 'Guardar cambios' : 'Crear cine',
                  onSave: () => submit(
                    () => service.saveCinema({
                      'name': _name.text.trim(),
                      'address': _address.text.trim(),
                      'city': _city.text.trim(),
                    }, id: widget.cinemaId),
                    success: _editing ? 'Cine actualizado' : 'Cine creado: ahora agrégale salas',
                    backPath: '/admin/cines',
                  ),
                  onDelete: !_editing
                      ? null
                      : () => remove(
                          () => service.deleteCinema(widget.cinemaId!),
                          title: '¿Eliminar «${_name.text}»?',
                          message:
                              'Se borran sus salas, asientos, funciones y eventos. '
                              'No se puede si tiene reservas en funciones próximas.',
                          success: 'Cine eliminado',
                          backPath: '/admin/cines',
                        ),
                  children: [
                    AuthField(
                      controller: _name,
                      label: 'Nombre',
                      icon: Icons.storefront_outlined,
                      serverError: errors['name'],
                      validator: (v) =>
                          (v ?? '').trim().length < 3 ? 'Al menos 3 caracteres' : null,
                    ),
                    AuthField(
                      controller: _address,
                      label: 'Dirección',
                      icon: Icons.place_outlined,
                      serverError: errors['address'],
                      validator: (v) => (v ?? '').trim().length < 5 ? 'Escribe la dirección' : null,
                    ),
                    AuthField(
                      controller: _city,
                      label: 'Ciudad',
                      icon: Icons.map_outlined,
                      serverError: errors['city'],
                      validator: (v) => (v ?? '').trim().length < 2 ? 'Escribe la ciudad' : null,
                    ),
                  ],
                ),
              ),
              if (cinema != null)
                AdminSectionCard(
                  title: 'Salas',
                  trailing: TextButton.icon(
                    onPressed: () => context.go('/admin/cines/${cinema.id}/salas/nueva'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Nueva sala'),
                  ),
                  children: cinema.rooms.isEmpty
                      ? [
                          AdminRowTile(
                            icon: Icons.meeting_room_outlined,
                            title: 'Sin salas',
                            subtitle: 'Agrega la primera para programar funciones',
                            onTap: () => context.go('/admin/cines/${cinema.id}/salas/nueva'),
                          ),
                        ]
                      : [
                          for (final room in cinema.rooms)
                            AdminRowTile(
                              icon: Icons.meeting_room_outlined,
                              title: room.name,
                              subtitle:
                                  '${room.seatsCount ?? 0} asientos · ${room.vipSeats ?? 0} VIP · '
                                  '${room.accessibleSeats ?? 0} accesibles',
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AdminBadge(room.format.label),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                              onTap: () => context.go('/admin/salas/${room.id}'),
                            ),
                        ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Data of the room editor: the room (null when creating) and its cinema.
typedef RoomEditorData = (AdminRoom?, Cinema);

/// /admin/cines/:cinemaId/salas/nueva and /admin/salas/:id: name, format and the seat
/// layout with a live preview (tap a row letter → VIP, tap a seat → accessible).
class AdminRoomFormScreen extends StatefulWidget {
  const AdminRoomFormScreen({super.key, this.roomId});

  final int? roomId;

  @override
  State<AdminRoomFormScreen> createState() => _AdminRoomFormScreenState();
}

class _AdminRoomFormScreenState extends AdminEditorState<AdminRoomFormScreen, RoomEditorData> {
  final _name = TextEditingController();
  RoomFormat _format = RoomFormat.standard;
  RoomLayout _layout = RoomLayout.standard;
  RoomLayout? _original;

  bool get _editing => widget.roomId != null;

  @override
  void fill(RoomEditorData data) {
    final room = data.$1;
    if (room == null) {
      _name.text = 'Sala ${data.$2.rooms.length + 1}';
      return;
    }
    _name.text = room.name;
    _format = room.format;
    _layout = room.layout;
    _original = room.layout;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _layoutChanged =>
      _original == null ||
      _original!.rows != _layout.rows ||
      _original!.seatsPerRow != _layout.seatsPerRow ||
      !_sameSet(_original!.vipRows, _layout.vipRows) ||
      !_sameSet(_original!.accessibleSeats, _layout.accessibleSeats);

  static bool _sameSet(List<String> a, List<String> b) =>
      a.toSet().containsAll(b) && b.toSet().containsAll(a);

  Future<AdminRoom> _save(AdminVenueService service, Cinema cinema) async {
    if (!_editing) {
      return service.createRoom(
        cinema.id,
        name: _name.text.trim(),
        format: _format,
        layout: _layout,
      );
    }
    var room = await service.updateRoom(widget.roomId!, name: _name.text.trim(), format: _format);
    if (_layoutChanged) room = await service.replaceSeats(widget.roomId!, _layout);
    return room;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminEditorViewModel<RoomEditorData>>();
    final service = context.read<AdminVenueService>();
    final errors = vm.fieldErrors;
    final cinema = vm.data?.$2;
    final locked = vm.data?.$1?.layoutLocked ?? false;
    final back = cinema == null ? '/admin/cines' : '/admin/cines/${cinema.id}';
    final theme = Theme.of(context);

    return AdminPage(
      header: AdminPageHeader(
        backPath: back,
        backLabel: cinema?.name ?? 'Cine',
        eyebrow: _editing ? 'Editar sala' : 'Nueva sala',
        title: _editing ? (vm.data?.$1?.name ?? 'Sala') : 'Nueva sala',
        subtitle: cinema?.name,
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => Form(
            key: formKey,
            child: AdminFormCard(
              title: 'Sala y mapa de asientos',
              shakes: vm.shakes,
              saving: vm.saving,
              deleting: vm.deleting,
              errorMessage: vm.errorMessage,
              saveLabel: _editing ? 'Guardar cambios' : 'Crear sala',
              onSave: () => submit(
                () => _save(service, cinema!),
                success: _editing
                    ? 'Sala actualizada'
                    : 'Sala creada con ${_layout.total} asientos',
                backPath: back,
              ),
              onDelete: !_editing
                  ? null
                  : () => remove(
                      () => service.deleteRoom(widget.roomId!),
                      title: '¿Eliminar «${_name.text}»?',
                      message:
                          'Se borran sus asientos y funciones. '
                          'No se puede si tiene reservas en funciones próximas.',
                      success: 'Sala eliminada',
                      backPath: back,
                    ),
              children: [
                AdminFieldRow(
                  children: [
                    AuthField(
                      controller: _name,
                      label: 'Nombre',
                      icon: Icons.meeting_room_outlined,
                      serverError: errors['name'],
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre' : null,
                    ),
                    AdminDropdown<RoomFormat>(
                      label: 'Formato',
                      icon: Icons.theaters_outlined,
                      value: _format,
                      error: errors['format'],
                      items: [
                        for (final f in RoomFormat.values)
                          DropdownMenuItem(value: f, child: Text(f.label)),
                      ],
                      onChanged: (v) => setState(() => _format = v ?? _format),
                    ),
                  ],
                ),
                if (locked)
                  AdminRowTile(
                    icon: Icons.lock_outline,
                    iconColor: BrandTheme.of(context).warning,
                    title: 'Mapa bloqueado',
                    subtitle:
                        'Tiene ${vm.data!.$1!.upcomingShowtimes} funciones próximas: '
                        'puedes cambiar nombre y formato, no los asientos.',
                  ),
                AdminFieldRow(
                  children: [
                    _Stepper(
                      label: 'Filas',
                      value: _layout.rows,
                      min: 1,
                      max: RoomLayout.maxRows,
                      enabled: !locked,
                      error: errors['rows'],
                      onChanged: (v) => setState(() => _layout = _layout.copyWith(rows: v)),
                    ),
                    _Stepper(
                      label: 'Asientos por fila',
                      value: _layout.seatsPerRow,
                      min: 1,
                      max: RoomLayout.maxSeatsPerRow,
                      enabled: !locked,
                      error: errors['seatsPerRow'],
                      onChanged: (v) => setState(() => _layout = _layout.copyWith(seatsPerRow: v)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AdminBadge('${_layout.total} asientos', icon: Icons.event_seat_outlined),
                    AdminBadge('${_layout.count(SeatType.vip)} VIP', icon: Icons.star_rounded),
                    AdminBadge(
                      '${_layout.count(SeatType.accessible)} accesibles',
                      icon: Icons.accessible,
                      color: theme.colorScheme.tertiary,
                    ),
                  ],
                ),
                if (errors['vipRows'] != null || errors['accessibleSeats'] != null)
                  Text(
                    errors['vipRows'] ?? errors['accessibleSeats']!,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                  ),
                Text(
                  locked ? 'Vista previa del mapa actual.' : 'Toca la letra de una fila para hacerla VIP y un asiento para marcarlo accesible.',
                  style: theme.textTheme.bodySmall,
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: RoomLayoutPreview(
                    layout: _layout,
                    onToggleRow: locked
                        ? null
                        : (row) => setState(() => _layout = _layout.toggleVipRow(row)),
                    onToggleSeat: locked
                        ? null
                        : (label) => setState(() => _layout = _layout.toggleAccessible(label)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// − value + for the layout size.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.enabled = true,
    this.error,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final bool enabled;
  final String? error;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, errorText: error, enabled: enabled),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Menos',
            onPressed: enabled && value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove),
          ),
          Expanded(
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: 'Más',
            onPressed: enabled && value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
