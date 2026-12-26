/// Whether an audio is played from the internet, and not from a file.
bool isOnlinePath(String path) =>
    path.startsWith('http://') || path.startsWith('https://');

/// The address the player needs to open [path].
Uri audioUri(String path) =>
    isOnlinePath(path) ? Uri.parse(path) : Uri.file(path);
