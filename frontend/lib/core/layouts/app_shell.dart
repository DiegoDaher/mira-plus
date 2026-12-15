import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/view_models/session_view_model.dart';
import '../../features/notifications/view_models/notifications_view_model.dart';
import '../config/env.dart';
import '../health/health_view_model.dart';
import '../router/app_modules.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/mono_label.dart';

/// App frame: sidebar on wide screens, horizontal chips on phones.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  static const desktopBreakpoint = 900.0;

  final String location;
  final Widget child;

  AppModule? get _active {
    for (final m in appModules) {
      if (location == m.path || location.startsWith('${m.path}/')) return m;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= desktopBreakpoint;
            if (isDesktop) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Sidebar(active: _active),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: Column(
                      children: [
                        const _TopBar(horizontalPadding: 28),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                _MobileNav(active: _active),
                const Divider(),
                const _TopBar(horizontalPadding: 16, compact: true),
                Expanded(child: child),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// "Administración" only appears for admins.
List<AppModule> _modulesFor(BuildContext context) =>
    visibleModules(isAdmin: context.watch<SessionViewModel>().user?.isAdmin ?? false);

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.active});

  final AppModule? active;

  @override
  Widget build(BuildContext context) {
    final modules = _modulesFor(context);
    return SizedBox(
      width: 220,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(left: 4), child: BrandLogo()),
            const SizedBox(height: 36),
            const Padding(padding: EdgeInsets.only(left: 10), child: MonoLabel('Explorar')),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: modules.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, i) => _NavItem(
                  module: modules[i],
                  selected: modules[i] == active,
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 16),
            const _AccountTile(),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.module, required this.selected});

  final AppModule module;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
    return Material(
      color: selected ? scheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => context.go(module.path),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(child: Text(module.label, style: textStyle)),
              if (module.path == '/avisos') const _UnreadBadge(),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows who is logged in (or "Invitado") at the bottom of the sidebar.
class _AccountTile extends StatelessWidget {
  const _AccountTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.watch<SessionViewModel>();
    final user = session.user;
    final title = user?.displayName ?? 'Invitado';
    final subtitle = user == null
        ? 'Sin sesión iniciada'
        : (user.isAdmin ? 'Administrador' : 'Sesión iniciada');
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => context.go(user == null ? '/login' : '/perfil'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            user == null ? Icons.person_outline : Icons.account_circle,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.secondary),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.active});

  final AppModule? active;

  @override
  Widget build(BuildContext context) {
    final modules = _modulesFor(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandLogo(height: 24),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: modules.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final module = modules[i];
                final selected = module == active;
                return ChoiceChip(
                  label: Text(module.label),
                  selected: selected,
                  labelStyle: selected
                      ? Theme.of(context).chipTheme.secondaryLabelStyle
                      : Theme.of(context).chipTheme.labelStyle,
                  onSelected: (_) => context.go(module.path),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.horizontalPadding, this.compact = false});

  final double horizontalPadding;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, compact ? 10 : 20, horizontalPadding, 10),
      child: Row(
        children: [
          const Expanded(child: _ApiStatus()),
          const _AccountButton(),
          const SizedBox(width: 10),
          const _BellButton(),
        ],
      ),
    );
  }
}

/// Bell with the number of unread avisos (requirement 16).
class _BellButton extends StatelessWidget {
  const _BellButton();

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationsViewModel>().unread;
    return IconButton.outlined(
      key: const Key('bell'),
      tooltip: unread == 0 ? 'Avisos' : 'Avisos · $unread sin leer',
      onPressed: () => context.go('/avisos'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: Icon(unread > 0 ? Icons.notifications : Icons.notifications_none, size: 20),
      ),
      style: IconButton.styleFrom(
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
    );
  }
}

/// Unread count next to «Avisos» in the sidebar; nothing when there is none.
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge();

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationsViewModel>().unread;
    if (unread == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Badge(label: Text(unread > 99 ? '99+' : '$unread')),
    );
  }
}

/// "Iniciar sesión" for guests, the user's name otherwise.
class _AccountButton extends StatelessWidget {
  const _AccountButton();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionViewModel>().user;
    return OutlinedButton.icon(
      onPressed: () => context.go(user == null ? '/login' : '/perfil'),
      icon: Icon(user == null ? Icons.login : Icons.person_outline, size: 18),
      label: Text(user?.displayName ?? 'Iniciar sesión', overflow: TextOverflow.ellipsis),
    );
  }
}

/// Green dot = GET /health answered and the database is up.
class _ApiStatus extends StatelessWidget {
  const _ApiStatus();

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final (color, label) = switch (health.connection) {
      ApiConnection.checking => (scheme.onSurfaceVariant, 'Conectando…'),
      ApiConnection.online => (scheme.tertiary, 'Entorno de demostración'),
      ApiConnection.offline => (scheme.error, 'API desconectada'),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: health.errorMessage ?? 'API: ${Env.apiUrl}',
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: health.check,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Flexible(child: MonoLabel(label)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
