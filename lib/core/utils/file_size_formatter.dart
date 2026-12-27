/// For example `950 KB`, `1.5 MB` or `15 MB`: only sizes below 10 have a
/// decimal. With [exact] they all do, and MB is the largest unit.
String formatFileSize(int bytes, {bool exact = false}) {
  if (bytes <= 0) return '0 B';
  final units = ['B', 'KB', 'MB', if (!exact) 'GB'];
  double size = bytes.toDouble();
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  final decimals = unit > 0 && (exact || size < 10) ? 1 : 0;
  return '${size.toStringAsFixed(decimals)} ${units[unit]}';
}
