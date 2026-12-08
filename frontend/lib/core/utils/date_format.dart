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
}
