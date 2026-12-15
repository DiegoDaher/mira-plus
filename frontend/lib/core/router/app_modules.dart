import 'package:material_ui/material_ui.dart';

/// Navigation modules shown in the sidebar (desktop) and chips (mobile).
class AppModule {
  const AppModule({
    required this.label,
    required this.path,
    required this.icon,
    required this.description,
    required this.week,
  });

  final String label;
  final String path;
  final IconData icon;

  /// Short description used by the "coming soon" placeholder.
  final String description;

  /// Planned week of the 6-week schedule.
  final int week;
}

const appModules = <AppModule>[
  AppModule(
    label: 'Cartelera',
    path: '/cartelera',
    icon: Icons.movie_outlined,
    description: 'Catálogo con búsqueda y filtros por género y año.',
    week: 1,
  ),
  AppModule(
    label: 'Estrenos',
    path: '/estrenos',
    icon: Icons.new_releases_outlined,
    description: 'Próximos estrenos y reestrenos especiales.',
    week: 2,
  ),
  AppModule(
    label: 'Eventos',
    path: '/eventos',
    icon: Icons.local_activity_outlined,
    description: 'Festivales, premieres, maratones y funciones especiales.',
    week: 3,
  ),
  AppModule(
    label: 'Cines',
    path: '/cines',
    icon: Icons.location_city_outlined,
    description: 'Sucursales, salas y funciones por fecha.',
    week: 5,
  ),
  AppModule(
    label: 'Favoritos',
    path: '/favoritos',
    icon: Icons.favorite_border,
    description: 'Tus películas guardadas, sincronizadas con tu cuenta.',
    week: 4,
  ),
  AppModule(
    label: 'Reseñas',
    path: '/resenas',
    icon: Icons.rate_review_outlined,
    description: 'Califica de 1 a 5 y comparte tu opinión.',
    week: 4,
  ),
  AppModule(
    label: 'Reservas',
    path: '/reservas',
    icon: Icons.event_seat_outlined,
    description: 'Selección de asientos, boletos y tus reservas.',
    week: 5,
  ),
  AppModule(
    label: 'Avisos',
    path: '/avisos',
    icon: Icons.notifications_none,
    description: 'Estrenos y eventos según tus preferencias, y recordatorios de tus reservas.',
    week: 6,
  ),
  AppModule(
    label: 'Perfil',
    path: '/perfil',
    icon: Icons.person_outline,
    description: 'Inicio de sesión, registro y datos de tu cuenta.',
    week: 2,
  ),
  AppModule(
    label: 'Administración',
    path: '/admin',
    icon: Icons.admin_panel_settings_outlined,
    description: 'Catálogo, cines y salas, funciones, eventos, usuarios, reservas y reseñas.',
    week: 5,
  ),
  AppModule(
    label: 'Boleto QR',
    path: '/plus',
    icon: Icons.qr_code_2,
    description: 'PLUS · boleto digital con QR firmado, sin conexión y validación en la entrada.',
    week: 6,
  ),
];

/// The modules a user sees: "Administración" only for admins (requirement 17).
List<AppModule> visibleModules({required bool isAdmin}) =>
    appModules.where((m) => isAdmin || m.path != '/admin').toList();
