import 'dart:io';

import 'package:http/http.dart' as http;

import 'running_download.dart';

/// Downloads an mp3 file to [path] (without extension), and continues the part
/// that an earlier try left there. Returns null when it is stopped.
Future<File?> downloadFile(RunningDownload download, String path) async {
  final task = download.task;
  final file = File('$path.mp3');
  if (await file.exists() && await file.length() > 50000) {
    return file;
  }

  final part = File('${file.path}.part');
  try {
    final saved = await part.exists() ? await part.length() : 0;
    final request = http.Request('GET', Uri.parse(task.url));
    if (saved > 0) {
      request.headers['Range'] = 'bytes=$saved-';
    }
    final client = download.client = http.Client();
    final response = await client.send(request);
    if (response.statusCode >= 400) {
      await download.discard(part);
      throw Exception('HTTP error ${response.statusCode}');
    }

    final continues = response.statusCode == HttpStatus.partialContent;
    task.downloadedBytes = continues ? saved : 0;
    task.totalBytes = task.downloadedBytes + (response.contentLength ?? 0);
    download.open(part, append: continues);
    await for (final data in response.stream) {
      if (download.isStopped) {
        break;
      }
      download.add(data);
    }
    await download.closeFile();
    if (download.isStopped) {
      return null;
    }
    return await part.rename(file.path);
  } catch (_) {
    // The next try continues from what was received.
    await download.close();
    rethrow;
  }
}
