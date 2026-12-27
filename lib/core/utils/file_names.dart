/// Replaces the characters that a file name cannot have.
String sanitizeFilename(String name) => name
    .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// The last part of [path], without its folders.
String filenameOf(String path) => path.split(RegExp(r'[\\/]')).last;
