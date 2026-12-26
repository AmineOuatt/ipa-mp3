/// For example `1.5 MB`. Large numbers have no decimal, unless [exact].
String formatFileSize(int bytes, {bool exact = false}) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB'];
  double size = bytes.toDouble();
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  final decimals = unit > 0 && (exact || size < 10) ? 1 : 0;
  return '${size.toStringAsFixed(decimals)} ${units[unit]}';
}
