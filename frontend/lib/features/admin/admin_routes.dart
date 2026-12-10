import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'screens/admin_overview_screen.dart';
import 'services/admin_people_service.dart';
import 'view_models/admin_view_models.dart';
import 'widgets/admin_shell.dart';

/// Requirement 17: every page of the admin panel, inside its own [AdminShell]
/// (not the app's AppShell). Only admins get here: see `sessionRedirect`.
ShellRoute adminShellRoute() => ShellRoute(
  builder: (context, state, child) => AdminShell(location: state.uri.path, child: child),
  routes: [
    GoRoute(
      path: '/admin',
      pageBuilder: (context, state) => NoTransitionPage(
        child: ChangeNotifierProvider(
          create: (ctx) => AdminOverviewViewModel(ctx.read<AdminPeopleService>())..load(),
          child: const AdminOverviewScreen(),
        ),
      ),
    ),
  ],
);
