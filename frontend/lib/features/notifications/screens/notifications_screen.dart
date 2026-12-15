import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mono_label.dart';
import '../models/app_notification.dart';
import '../view_models/notifications_view_model.dart';

/// /avisos (requires a session, requirement 16): estrenos and eventos según las
/// preferencias del perfil, plus reminders of tomorrow's reservations.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // App-wide view model: refresh so a notice published a moment ago shows up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationsViewModel>();
    final theme = Theme.of(context);
    final today = vm.today;
    final earlier = vm.earlier;

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Avisos', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    vm.unread == 0 ? 'Estás al día.' : '${vm.unread} sin leer',
                    key: const Key('notifications-unread'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/perfil'),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Preferencias'),
                  ),
                  if (vm.unread > 0)
                    TextButton.icon(
                      key: const Key('notifications-read-all'),
                      onPressed: () => _show(context, vm.markAllRead()),
                      icon: const Icon(Icons.done_all, size: 18),
                      label: const Text('Marcar todo como leído'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (vm.items.isEmpty)
            AsyncView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              onRetry: vm.load,
              emptyMessage:
                  'No tienes avisos. Aquí verás los próximos estrenos, eventos y recordatorios '
                  'de tus reservas.',
              emptyAction: FilledButton.icon(
                onPressed: () => context.go('/estrenos'),
                icon: const Icon(Icons.new_releases_outlined, size: 18),
                label: const Text('Ver estrenos'),
              ),
              builder: (_) => const SizedBox.shrink(),
            )
          else ...[
            if (today.isNotEmpty) ..._section(context, 'Hoy', today),
            if (earlier.isNotEmpty) ..._section(context, 'Anteriores', earlier),
            const SizedBox(height: 8),
            Text(
              'Desliza un aviso para borrarlo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _section(BuildContext context, String label, List<AppNotification> notices) => [
    MonoLabel(label),
    const SizedBox(height: 10),
    for (final notice in notices)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _NoticeTile(notice: notice),
      ),
    const SizedBox(height: 14),
  ];
}

/// Shows the error of an optimistic change that the API rejected.
Future<void> _show(BuildContext context, Future<String?> action) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = await action;
  if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice});

  final AppNotification notice;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<NotificationsViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, color) = switch (notice.type) {
      NotificationType.release => (Icons.new_releases_outlined, scheme.primary),
      NotificationType.event => (Icons.local_activity_outlined, scheme.secondary),
      NotificationType.reservation => (Icons.event_seat_outlined, scheme.tertiary),
    };
    final created = notice.createdAt;
    final when = vm.today.contains(notice)
        ? DateFormatEs.time(created)
        : '${DateFormatEs.short(created)} · ${DateFormatEs.time(created)}';

    return Dismissible(
      key: ValueKey('notice-${notice.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _show(context, vm.remove(notice)),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      child: Material(
        color: notice.isRead ? scheme.surface : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () {
            _show(context, vm.markRead(notice));
            final link = notice.link;
            if (link != null && link.startsWith('/')) context.go(link);
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notice.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: notice.isRead ? FontWeight.w500 : FontWeight.w700,
                        ),
                      ),
                      if (notice.body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          notice.body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 6),
                      MonoLabel(when),
                    ],
                  ),
                ),
                if (!notice.isRead)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
                    child: Container(
                      key: ValueKey('notice-unread-${notice.id}'),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
