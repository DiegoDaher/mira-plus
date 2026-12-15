/// Orden de la cartelera. `null` en el view model = orden por defecto de la API
/// (relevancia al buscar, más recientes sin texto).
enum MovieSort {
  release('release', 'Más recientes'),
  rating('rating', 'Mejor calificadas'),
  popular('popular', 'Más populares');

  const MovieSort(this.apiValue, this.label);

  /// Valor del query param `sort` de `/movies` y `/movies/search`.
  final String apiValue;
  final String label;
}
