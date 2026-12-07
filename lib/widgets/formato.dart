const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

/// 25 nov 2026
String fechaCorta(DateTime d) => '${d.day} ${_meses[d.month - 1]} ${d.year}';

/// 25 nov 2026, 10:52
String fechaHora(DateTime d) =>
    '${fechaCorta(d)}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "hace 3 días", "hoy", "ayer"…
String hace(DateTime d) {
  final ahora = DateTime.now();
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final dia = DateTime(d.year, d.month, d.day);
  final dias = hoy.difference(dia).inDays;
  if (dias <= 0) {
    final minutos = ahora.difference(d).inMinutes;
    if (minutos < 1) return 'justo ahora';
    if (minutos < 60) return 'hace $minutos min';
    return 'hoy';
  }
  if (dias == 1) return 'ayer';
  if (dias < 7) return 'hace $dias días';
  return fechaCorta(d);
}

String tamanoLegible(int bytes) {
  if (bytes < 1024 * 1024) {
    final kb = (bytes / 1024).ceil();
    return '$kb KB';
  }
  return '${(bytes / 1048576).toStringAsFixed(1)} MB';
}

String plural(int n, String uno, String varios) => n == 1 ? '1 $uno' : '$n $varios';
