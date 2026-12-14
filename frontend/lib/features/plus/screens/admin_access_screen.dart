import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/brand_loader.dart';
import '../../../core/widgets/select_chip.dart';
import '../../admin/widgets/admin_layout.dart';
import '../models/door_check.dart';
import '../view_models/door_check_view_model.dart';

/// PLUS · «Accesos» of the admin panel (/admin/accesos): for a day, how many tickets of
/// each showtime already entered, and every validation attempt at the door.
class AdminAccessScreen extends StatelessWidget {
  const AdminAccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AccessLogViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final today = vm.isToday;

    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Operación · PLUS',
        title: 'Accesos',
        subtitle: 'Boletos QR validados en la entrada y la bitácora de cada intento.',
        action: FilledButton.icon(
          onPressed: () => context.go('/plus'),
          icon: const Icon(Icons.qr_code_scanner, size: 18),
          label: const Text('Validar entrada'),
        ),
      ),
      children: [
        Wrap(
          children: [
            SelectChip(label: 'Hoy', selected: today, onTap: () => vm.setDaysAgo(0)),
            SelectChip(label: 'Ayer', selected: !today, onTap: () => vm.setDaysAgo(1)),
          ],
        ),
        const SizedBox(height: 16),
        if (vm.loading && vm.attendance.isEmpty && vm.scans.isEmpty)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: BrandLoader(size: 48)),
          )
        else if (vm.errorMessage != null && vm.scans.isEmpty && vm.attendance.isEmpty)
          AdminSectionCard(
            children: [
              AdminRowTile(
                icon: Icons.cloud_off_outlined,
                iconColor: scheme.error,
                title: vm.errorMessage!,
                trailing: TextButton(onPressed: vm.load, child: const Text('Reintentar')),
              ),
            ],
          )
        else ...[
          AdminSectionCard(
            title: 'Asistencia por función · ${DateFormatEs.weekdayDay(vm.day)}',
            children: [
              if (vm.attendance.isEmpty)
                const AdminRowTile(
                  icon: Icons.event_busy_outlined,
                  title: 'Sin funciones con boletos vendidos este día.',
                )
              else
                for (final a in vm.attendance) _AttendanceTile(attendance: a),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            children: [
              SelectChip(
                label: 'Todos',
                selected: vm.result == null,
                onTap: () => vm.setResult(null),
              ),
              for (final r in ScanResult.values)
                SelectChip(label: r.label, selected: vm.result == r, onTap: () => vm.setResult(r)),
            ],
          ),
          const SizedBox(height: 12),
          AdminSectionCard(
            title: 'Bitácora · ${vm.totalScans} ${vm.totalScans == 1 ? 'intento' : 'intentos'}',
            children: [
              if (vm.scans.isEmpty)
                const AdminRowTile(
                  icon: Icons.history,
                  title: 'Nadie ha escaneado boletos con este filtro.',
                )
              else
                for (final s in vm.scans) _ScanTile(scan: s),
            ],
          ),
          if (vm.hasMore)
            AdminLoadMore(
              loading: vm.loadingMore,
              onPressed: vm.loadMore,
              shown: vm.scans.length,
              total: vm.totalScans,
            ),
        ],
      ],
    );
  }
}

class _AttendanceTile extends StatelessWidget {
  const _AttendanceTile({required this.attendance});

  final ShowtimeAttendance attendance;

  @override
  Widget build(BuildContext context) {
    final a = attendance;
    final s = a.showtime;
    final full = a.seatsSold > 0 && a.seatsCheckedIn == a.seatsSold;
    return AdminRowTile(
      icon: Icons.meeting_room_outlined,
      title: '${DateFormatEs.time(s.startsAt)} · ${s.movie.title}',
      subtitle:
          '${s.cinema.name} · ${s.room.name} · '
          '${a.checkedIn} de ${a.reservations} reservas · ${a.seatsCheckedIn} de ${a.seatsSold} asientos entraron',
      trailing: SizedBox(
        width: 96,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminBadge(
              '${a.seatsCheckedIn}/${a.seatsSold}',
              color: full ? AppColors.success : null,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: a.progress, minHeight: 4),
          ],
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan});

  final TicketScanEntry scan;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final r = scan.reservation;
    final (icon, color) = switch (scan.result) {
      ScanResult.valid => (Icons.check_circle_outline, AppColors.success),
      ScanResult.alreadyUsed ||
      ScanResult.tooEarly => (Icons.warning_amber_rounded, AppColors.warning),
      _ => (Icons.block, scheme.error),
    };
    final who = [
      DateFormatEs.time(scan.createdAt),
      scan.byCode ? 'código a mano' : 'QR',
      if (scan.scannerName != null) 'por ${scan.scannerName}',
    ].join(' · ');
    return AdminRowTile(
      icon: icon,
      iconColor: color,
      title: r == null
          ? 'QR o código desconocido'
          : '${r.code} · ${r.showtime.movie.title}${scan.buyerName == null ? '' : ' · ${scan.buyerName}'}',
      subtitle: r == null
          ? who
          : '$who · ${DateFormatEs.time(r.showtime.startsAt)} · ${r.seats.join(', ')}',
      trailing: AdminBadge(scan.result.label, color: color),
    );
  }
}
