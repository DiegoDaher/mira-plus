/// Spanish date labels without pulling in the intl package.
abstract final class DateFormatEs {
  static const _months = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  /// "15 de enero de 2027"
  static String long(DateTime date) => '${date.day} de ${_months[date.month - 1]} de ${date.year}';

  /// "15 ENE"
  static String short(DateTime date) =>
      '${date.day} ${_months[date.month - 1].substring(0, 3).toUpperCase()}';

  static const _weekdays = [
    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo',
  ];

  /// "sábado 15 de enero"
  static String weekdayDay(DateTime date) =>
      '${_weekdays[date.weekday - 1]} ${date.day} de ${_months[date.month - 1]}';

  /// "SÁB"
  static String weekdayShort(DateTime date) =>
      _weekdays[date.weekday - 1].substring(0, 3).toUpperCase();

  /// "2027-01-15" (the API's day format).
  static String isoDay(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// "19:30"
  static String time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  /// "sábado 15 de enero · 19:30 – 23:00" for one night (even if it ends
  /// after midnight), or "15 de enero – 18 de enero de 2027" for several days.
  static String range(DateTime start, DateTime? end) {
    if (end == null) return '${weekdayDay(start)} · ${time(start)}';
    final oneNight = end.difference(start) < const Duration(hours: 18) &&
        (end.day == start.day || end.hour < 6);
    if (oneNight) return '${weekdayDay(start)} · ${time(start)} – ${time(end)}';
    return '${start.day} de ${_months[start.month - 1]} – ${long(end)}';
  }
}
