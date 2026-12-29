/// Replaces the characters that a file name cannot have.
String sanitizeFilename(String name) => name
    .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// A file name for the recitation at [url]. A reciter can have several with the
/// same [title], so it also has the folders of the address.
String recitationFilename(String title, String url) {
  final folders = [...Uri.parse(url).pathSegments]..removeLast();
  return sanitizeFilename(
    folders.isEmpty ? title : '$title (${folders.join(' ')})',
  );
}

/// The last part of [path], without its folders.
String filenameOf(String path) => path.split(RegExp(r'[\\/]')).last;
