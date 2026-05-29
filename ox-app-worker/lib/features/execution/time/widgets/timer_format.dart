/// HH:MM:SS formatting for the live cronómetro. Uses `String.padLeft` so the
/// width stays stable across ticks (combined with `FontFeature.tabularFigures`
/// in the text style this eliminates digit jitter).
String formatHms(Duration d) {
  final total = d.isNegative ? Duration.zero : d;
  final h = total.inHours;
  final m = total.inMinutes.remainder(60);
  final s = total.inSeconds.remainder(60);
  return '${h.toString().padLeft(2, '0')}:'
      '${m.toString().padLeft(2, '0')}:'
      '${s.toString().padLeft(2, '0')}';
}

/// "HH:MM" — used in `timerOpenedAt`.
String formatHm(DateTime dt) {
  final local = dt.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
