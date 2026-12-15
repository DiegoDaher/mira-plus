import 'package:material_ui/material_ui.dart';

/// The sections of the admin panel, in sidebar order, grouped like a settings page.
enum AdminSection {
  overview(
    'Resumen',
    '/admin',
    Icons.dashboard_outlined,
    'Actividad de hoy, ocupación y ventas de la semana',
    null,
  ),
  movies(
    'Películas',
    '/admin/peliculas',
    Icons.movie_outlined,
    'Catálogo, estrenos, pósters y tráilers',
    'Contenido',
  ),
  genres(
    'Géneros',
    '/admin/generos',
    Icons.category_outlined,
    'Clasificación del catálogo y sus filtros',
    'Contenido',
  ),
  events(
    'Eventos',
    '/admin/eventos',
    Icons.celebration_outlined,
    'Festivales, premieres y maratones',
    'Contenido',
  ),
  cinemas(
    'Cines',
    '/admin/cines',
    Icons.location_city_outlined,
    'Sucursales, salas y mapa de asientos',
    'Operación',
  ),
  showtimes(
    'Funciones',
    '/admin/funciones',
    Icons.schedule_outlined,
    'Horarios por sala, precio e idioma',
    'Operación',
  ),
  reservations(
    'Reservas',
    '/admin/reservas',
    Icons.confirmation_number_outlined,
    'Boletos vendidos y cancelaciones',
    'Operación',
  ),
  // PLUS · boleto digital con QR.
  access(
    'Accesos',
    '/admin/accesos',
    Icons.qr_code_scanner,
    'Entradas validadas con QR y bitácora',
    'Operación',
  ),
  users(
    'Usuarios',
    '/admin/usuarios',
    Icons.people_outline,
    'Cuentas, actividad y permisos',
    'Comunidad',
  ),
  reviews(
    'Reseñas',
    '/admin/resenas',
    Icons.rate_review_outlined,
    'Moderación de opiniones',
    'Comunidad',
  );

  const AdminSection(this.label, this.path, this.icon, this.description, this.group);

  final String label;
  final String path;
  final IconData icon;
  final String description;

  /// Sidebar heading the section belongs to (null: above every group).
  final String? group;

  /// The section a location belongs to: "/admin/salas/3" → cinemas.
  static AdminSection of(String location) {
    if (location.startsWith('/admin/salas')) return AdminSection.cinemas;
    for (final s in values.reversed) {
      if (location == s.path || location.startsWith('${s.path}/')) return s;
    }
    return AdminSection.overview;
  }
}
