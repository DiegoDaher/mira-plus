import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../auth/view_models/session_view_model.dart';
import '../../showtimes/models/showtime.dart';
import '../models/admin_models.dart';
import '../models/admin_section.dart';
import '../view_models/admin_view_models.dart';
import '../widgets/admin_layout.dart';

/// "Resumen" (/admin): today's numbers, the week's sales, best sellers and, like the
/// overview of an account settings page, one row per section to manage.
class AdminOverviewScreen extends StatelessWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminOverviewViewModel>();
    final name = context.watch<SessionViewModel>().user?.displayName;
    return AdminPage(
      onRefresh: vm.load,
      header: AdminPageHeader(
        eyebrow: 'Panel de administración',
        title: 'Resumen',
        subtitle: name == null ? null : 'Hola, $name. Esto es lo que pasa hoy en Mira+.',
      ),
      children: [
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          builder: (context) => _Stats(stats: vm.stats!),
        ),
        AdminSectionCard(
          title: 'Administrar',
          children: [
            for (final section in AdminSection.values.skip(1))
              AdminRowTile(
                icon: section.icon,
                title: section.label,
                subtitle: _subtitle(section, vm.stats),
                onTap: () => context.go(section.path),
              ),
          ],
        ),
      ],
    );
  }

  static String _subtitle(AdminSection section, AdminStats? stats) {
    if (stats == null) return section.description;
    final count = switch (section) {
      AdminSection.movies =>
        '${stats.total('movies')} películas · ${stats.total('upcomingMovies')} por estrenar',
      AdminSection.cinemas => '${stats.total('cinemas')} cines · ${stats.total('rooms')} salas',
      AdminSection.showtimes => '${stats.total('upcomingShowtimes')} funciones próximas',
      AdminSection.users => '${stats.total('users')} cuentas · ${stats.total('admins')} admin',
      _ => null,
    };
    return count == null ? section.description : '$count · ${section.description}';
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats});

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tiles = [
      StatTile(
        icon: Icons.schedule_outlined,
        value: '${stats.todayShowtimes}',
        label: 'Funciones hoy',
        hint: '${stats.total('upcomingShowtimes')} próximas',
      ),
      StatTile(
        icon: Icons.confirmation_number_outlined,
        value: '${stats.todayReservations}',
        label: 'Reservas hoy',
        accent: scheme.primary,
      ),
      StatTile(
        icon: Icons.payments_outlined,
        value: formatMxn(stats.todayRevenue),
        label: 'Ingresos hoy',
        hint: '${formatMxn(stats.weekRevenue)} en 7 días',
        accent: scheme.tertiary,
      ),
      StatTile(
        icon: Icons.event_seat_outlined,
        value: '${(stats.occupancy * 100).round()}%',
        label: 'Ocupación 7 días',
        hint: '${stats.seatsTaken} de ${stats.seatsOffered} asientos',
        accent: BrandTheme.of(context).warning,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 720 ? 4 : 2;
            const gap = 14.0;
            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final t in tiles) SizedBox(width: width, child: t)],
            );
          },
        ),
        const SizedBox(height: 20),
        AdminSectionCard(
          title: 'Ventas de los últimos 7 días',
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          children: [_SalesBars(days: stats.salesByDay)],
        ),
        AdminSectionCard(
          title: 'Más vendidas · 30 días',
          children: stats.topMovies.isEmpty
              ? [const AdminRowTile(icon: Icons.local_movies_outlined, title: 'Aún no hay ventas')]
              : [
                  for (final (i, movie) in stats.topMovies.indexed)
                    AdminRowTile(
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: i == 0 ? scheme.primary : scheme.surfaceContainerHighest,
                        child: Text('${i + 1}', style: Theme.of(context).textTheme.labelLarge),
                      ),
                      title: movie.title,
                      subtitle: '${movie.seats} ${movie.seats == 1 ? 'boleto' : 'boletos'}',
                      onTap: () => context.go('/admin/peliculas/${movie.id}'),
                    ),
                ],
        ),
      ],
    );
  }
}

/// One bar per day (revenue), tallest = 100 %; bars grow in when the page opens.
class _SalesBars extends StatelessWidget {
  const _SalesBars({required this.days});

  final List<DaySales> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final max = days.fold<double>(0, (m, d) => d.revenue > m ? d.revenue : m);
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, day) in days.indexed)
            Expanded(
              child: Tooltip(
                message:
                    '${DateFormatEs.weekdayDay(day.date)}: ${day.reservations} reservas · '
                    '${formatMxn(day.revenue)}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      day.revenue == 0 ? '—' : formatMxn(day.revenue),
                      style: theme.textTheme.labelSmall,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: max == 0 ? 0 : day.revenue / max),
                      duration: AppMotion.of(
                        context,
                        AppMotion.slow + Duration(milliseconds: 60 * i),
                      ),
                      curve: AppMotion.curve,
                      builder: (context, f, _) => Container(
                        height: 4 + 100 * f,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          gradient: i == days.length - 1 ? BrandTheme.of(context).gradient : null,
                          color: i == days.length - 1
                              ? null
                              : scheme.primary.withValues(alpha: 0.55),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      i == days.length - 1 ? 'HOY' : DateFormatEs.weekdayShort(day.date),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: i == days.length - 1 ? scheme.secondary : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
