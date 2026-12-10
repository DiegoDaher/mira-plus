import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/select_chip.dart';
import '../../auth/view_models/session_view_model.dart';
import '../../reviews/widgets/rating_stars.dart';
import '../models/admin_models.dart';
import '../services/admin_people_service.dart';
import '../view_models/admin_view_models.dart';
import '../widgets/admin_layout.dart';

/// Runs a row action and reports it with a snackbar (green ✓ or the API's reason).
Future<void> _runRowAction<T>(
  BuildContext context,
  Object id,
  Future<void> Function() action,
  String success,
) async {
  final vm = context.read<AdminListViewModel<T>>();
  final error = await vm.runAction(id, action);
  if (!context.mounted) return;
  showAdminSnack(context, error ?? success, error: error != null);
}

Widget _spinner() =>
    const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2));

/// "Usuarios": accounts with their activity; promote to admin or back to user.
class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<AdminUser>>();
    final me = context.watch<SessionViewModel>().user?.id;
    final role = vm.filters['role'];
    final scheme = Theme.of(context).colorScheme;
    final service = context.read<AdminPeopleService>();

    Future<void> toggleRole(AdminUser user) async {
      final next = user.isAdmin ? 'user' : 'admin';
      final ok = await confirmAdminAction(
        context,
        title: user.isAdmin ? '¿Quitar permisos de admin?' : '¿Hacer administrador?',
        message: user.isAdmin
            ? '${user.account.displayName} dejará de ver este panel.'
            : '${user.account.displayName} podrá crear, editar y eliminar todo el contenido.',
        confirmLabel: user.isAdmin ? 'Quitar permisos' : 'Hacer admin',
        destructive: user.isAdmin,
      );
      if (!ok || !context.mounted) return;
      await _runRowAction<AdminUser>(
        context,
        user.id,
        () => service.updateRole(user.id, next),
        user.isAdmin ? 'Ahora es usuario' : 'Ahora es administrador',
      );
    }

    return AdminPage(
      onRefresh: vm.load,
      header: const AdminPageHeader(
        eyebrow: 'Comunidad',
        title: 'Usuarios',
        subtitle: 'Cuentas registradas y sus permisos. Tu propio rol no se puede cambiar.',
      ),
      children: [
        AdminSearchBar(hint: 'Buscar por nombre o email', initial: vm.text, onSearch: vm.search),
        const SizedBox(height: 12),
        Wrap(
          children: [
            SelectChip(
              label: 'Todos',
              selected: role == null,
              onTap: () => vm.setFilter('role', null),
            ),
            SelectChip(
              label: 'Administradores',
              selected: role == 'admin',
              onTap: () => vm.setFilter('role', 'admin'),
            ),
            SelectChip(
              label: 'Usuarios',
              selected: role == 'user',
              onTap: () => vm.setFilter('role', 'user'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'Ninguna cuenta coincide.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} ${vm.total == 1 ? 'cuenta' : 'cuentas'}',
                children: [
                  for (final user in vm.items)
                    AdminRowTile(
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: user.isAdmin
                            ? scheme.primary
                            : scheme.surfaceContainerHighest,
                        child: Text(user.account.displayName.characters.first.toUpperCase()),
                      ),
                      title: user.id == me
                          ? '${user.account.displayName} (tú)'
                          : user.account.displayName,
                      subtitle: [
                        user.account.email,
                        '${user.reservationsCount} reservas · ${user.reviewsCount} reseñas',
                        user.account.lastLoginAt == null
                            ? 'Nunca ha entrado'
                            : 'Último acceso ${DateFormatEs.short(user.account.lastLoginAt!)}',
                      ].join(' · '),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (user.isAdmin)
                            const AdminBadge('Admin', icon: Icons.admin_panel_settings_outlined),
                          const SizedBox(width: 8),
                          if (vm.busy.contains(user.id))
                            _spinner()
                          else if (user.id != me)
                            IconButton(
                              tooltip: user.isAdmin ? 'Quitar admin' : 'Hacer admin',
                              onPressed: () => toggleRole(user),
                              icon: Icon(
                                user.isAdmin
                                    ? Icons.remove_moderator_outlined
                                    : Icons.add_moderator_outlined,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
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

/// "Reservas": every ticket sold, by code or buyer; an admin can cancel any upcoming one.
class AdminReservationsScreen extends StatelessWidget {
  const AdminReservationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<AdminReservation>>();
    final status = vm.filters['status'];
    final scheme = Theme.of(context).colorScheme;
    final service = context.read<AdminPeopleService>();

    Future<void> cancel(AdminReservation item) async {
      final r = item.reservation;
      final ok = await confirmAdminAction(
        context,
        title: '¿Cancelar la reserva ${r.code}?',
        message:
            'Se liberan ${r.ticketsLabel} (${r.seats.join(', ')}) de '
            '«${r.showtime.movie.title}». ${item.buyerEmail} la verá como cancelada.',
        confirmLabel: 'Cancelar reserva',
      );
      if (!ok || !context.mounted) return;
      await _runRowAction<AdminReservation>(
        context,
        item.id,
        () => service.cancelReservation(item.id),
        'Reserva ${r.code} cancelada',
      );
    }

    return AdminPage(
      onRefresh: vm.load,
      header: const AdminPageHeader(
        eyebrow: 'Operación',
        title: 'Reservas',
        subtitle: 'Todos los boletos, de la función más reciente a la más antigua.',
      ),
      children: [
        AdminSearchBar(hint: 'Código (MP-XXXXX) o email', initial: vm.text, onSearch: vm.search),
        const SizedBox(height: 12),
        Wrap(
          children: [
            SelectChip(
              label: 'Todas',
              selected: status == null,
              onTap: () => vm.setFilter('status', null),
            ),
            SelectChip(
              label: 'Confirmadas',
              selected: status == 'confirmed',
              onTap: () => vm.setFilter('status', 'confirmed'),
            ),
            SelectChip(
              label: 'Canceladas',
              selected: status == 'cancelled',
              onTap: () => vm.setFilter('status', 'cancelled'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'Ninguna reserva coincide.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} ${vm.total == 1 ? 'reserva' : 'reservas'}',
                children: [
                  for (final item in vm.items)
                    AdminRowTile(
                      icon: Icons.confirmation_number_outlined,
                      iconColor: item.reservation.isCancelled ? scheme.onSurfaceVariant : null,
                      title: '${item.reservation.code} · ${item.reservation.showtime.movie.title}',
                      subtitle:
                          '${item.buyerEmail} · '
                          '${DateFormatEs.short(item.reservation.showtime.startsAt)} '
                          '${DateFormatEs.time(item.reservation.showtime.startsAt)} · '
                          '${item.reservation.showtime.cinema.name} · '
                          '${item.reservation.seats.join(', ')} · ${item.reservation.totalLabel}',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.reservation.isCancelled)
                            AdminBadge('Cancelada', color: scheme.error)
                          else if (!item.reservation.isUpcoming())
                            AdminBadge('Pasada', color: scheme.onSurfaceVariant)
                          else
                            AdminBadge('Confirmada', color: scheme.tertiary),
                          const SizedBox(width: 8),
                          if (vm.busy.contains(item.id))
                            _spinner()
                          else if (item.reservation.isUpcoming())
                            IconButton(
                              tooltip: 'Cancelar reserva',
                              onPressed: () => cancel(item),
                              icon: Icon(Icons.cancel_outlined, size: 20, color: scheme.error),
                            ),
                        ],
                      ),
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

/// "Reseñas": moderation by text and rating; deleting uses DELETE /reviews/:id.
class AdminReviewsScreen extends StatelessWidget {
  const AdminReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminListViewModel<AdminReview>>();
    final rating = vm.filters['rating'];
    final scheme = Theme.of(context).colorScheme;
    final service = context.read<AdminPeopleService>();

    Future<void> delete(AdminReview item) async {
      final ok = await confirmAdminAction(
        context,
        title: '¿Eliminar esta reseña?',
        message: '«${item.review.comment}»\n\n${item.authorEmail} · ${item.review.movie.title}',
      );
      if (!ok || !context.mounted) return;
      await _runRowAction<AdminReview>(
        context,
        item.id,
        () => service.deleteReview(item.id),
        'Reseña eliminada',
      );
    }

    return AdminPage(
      onRefresh: vm.load,
      header: const AdminPageHeader(
        eyebrow: 'Comunidad',
        title: 'Reseñas',
        subtitle: 'Modera las opiniones de la comunidad.',
      ),
      children: [
        AdminSearchBar(hint: 'Buscar en los comentarios', initial: vm.text, onSearch: vm.search),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SelectChip(
                label: 'Todas',
                selected: rating == null,
                onTap: () => vm.setFilter('rating', null),
              ),
              for (var r = 1; r <= 5; r++)
                SelectChip(
                  label: '$r ★',
                  selected: rating == '$r',
                  onTap: () => vm.setFilter('rating', '$r'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AsyncView(
          status: vm.status,
          errorMessage: vm.errorMessage,
          onRetry: vm.load,
          emptyMessage: 'Ninguna reseña coincide.',
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminSectionCard(
                title: '${vm.total} ${vm.total == 1 ? 'reseña' : 'reseñas'}',
                children: [
                  for (final item in vm.items)
                    AdminRowTile(
                      leading: SizedBox(
                        width: 72,
                        child: RatingStars(value: item.review.rating.toDouble(), size: 13),
                      ),
                      title: item.review.comment,
                      subtitle:
                          '${item.review.author.displayName} · ${item.authorEmail} · '
                          '${item.review.movie.title} · ${DateFormatEs.short(item.review.createdAt)}',
                      trailing: vm.busy.contains(item.id)
                          ? _spinner()
                          : IconButton(
                              tooltip: 'Eliminar reseña',
                              onPressed: () => delete(item),
                              icon: Icon(Icons.delete_outline, size: 20, color: scheme.error),
                            ),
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
