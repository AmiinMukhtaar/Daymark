/// 72.0 -> "72", 72.5 -> "72.5".
String formatNumber(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
}
