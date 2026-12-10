import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/mono_label.dart';
import '../../auth/view_models/session_view_model.dart';
import '../models/admin_section.dart';

/// Requirement 17: frame of the admin panel, apart from the app's AppShell.
/// Laid out like a streaming service's account settings: a sidebar of sections with
/// icons and a "back" link, and the content centered (max 960 px) in cards.
/// On phones the sidebar becomes the list of sections of "Resumen".
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.location, required this.child});

  static const desktopBreakpoint = 900.0;
  static const contentMaxWidth = 960.0;

  final String location;
  final Widget child;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  @override
  Widget build(BuildContext context) {
    final active = AdminSection.of(location);
    // Fade + 8 px rise when the section changes (not between pages of the same section).
    final content = AnimatedSwitcher(
      duration: AppMotion.of(context),
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.012), end: Offset.zero).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(active), child: child),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= desktopBreakpoint) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Sidebar(active: active),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              );
            }
            return Column(
              children: [
                _MobileBar(active: active, atRoot: location == AdminSection.overview.path),
                const Divider(),
                Expanded(child: content),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.active});

  final AdminSection active;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    String? group;
    for (final section in AdminSection.values) {
      if (section.group != group) {
        group = section.group;
        items.add(
          Padding(padding: const EdgeInsets.fromLTRB(12, 18, 0, 8), child: MonoLabel(group!)),
        );
      }
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: AdminNavItem(section: section, selected: section == active),
        ),
      );
    }

    return SizedBox(
      width: 240,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.only(left: 4), child: BrandLogo()),
            const SizedBox(height: 6),
            const Padding(padding: EdgeInsets.only(left: 6), child: MonoLabel('Administración')),
            const SizedBox(height: 18),
            const _BackToApp(),
            const SizedBox(height: 6),
            Expanded(child: ListView(children: items)),
            const Divider(),
            const SizedBox(height: 14),
            const _AdminAccount(),
          ],
        ),
      ),
    );
  }
}

/// A section of the sidebar: icon + label; the active one fills with the primary color
/// and glows. Hover lifts the background to surfaceHigh.
class AdminNavItem extends StatefulWidget {
  const AdminNavItem({super.key, required this.section, required this.selected});

  final AdminSection section;
  final bool selected;

  @override
  State<AdminNavItem> createState() => _AdminNavItemState();
}

class _AdminNavItemState extends State<AdminNavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = widget.selected;
    final fg = selected ? scheme.onPrimary : (_hover ? scheme.onSurface : scheme.onSurfaceVariant);
    return Semantics(
      selected: selected,
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () => context.go(widget.section.path),
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.fast),
            curve: AppMotion.curve,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primary
                  : (_hover ? scheme.surfaceContainerHighest : Colors.transparent),
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: selected ? BrandTheme.glow(scheme.primary, alpha: 0.3) : const [],
            ),
            child: Row(
              children: [
                Icon(widget.section.icon, size: 20, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.section.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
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

class _BackToApp extends StatelessWidget {
  const _BackToApp();

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => context.go('/cartelera'),
      icon: const Icon(Icons.arrow_back, size: 18),
      label: const Text('Volver a Mira+'),
    );
  }
}

class _AdminAccount extends StatelessWidget {
  const _AdminAccount();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<SessionViewModel>().user;
    return Row(
      children: [
        Icon(Icons.admin_panel_settings_outlined, color: theme.colorScheme.secondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.displayName ?? 'Administrador',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.secondary),
              ),
              const SizedBox(height: 2),
              Text('Administrador', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Phones: logo, the current section and the way back (to the section list or the app).
class _MobileBar extends StatelessWidget {
  const _MobileBar({required this.active, required this.atRoot});

  final AdminSection active;
  final bool atRoot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      child: Row(
        children: [
          IconButton(
            tooltip: atRoot ? 'Volver a Mira+' : 'Administración',
            onPressed: () => context.go(atRoot ? '/cartelera' : AdminSection.overview.path),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 4),
          const BrandLogo(height: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              atRoot ? 'Administración' : active.label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}
