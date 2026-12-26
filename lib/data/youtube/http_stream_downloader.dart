library;

import 'dart:io';

import '../../domain/models.dart';
import '../../domain/services.dart';

class HttpStreamDownloader implements StreamDownloader {
  @override
  Future<void> download(
    StreamChoice choice,
    String targetPath, {
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final client = HttpClient();
    final sink = File(targetPath).openWrite();
    final parts = choice.partUrls;
    var bytesDone = 0;
    try {
      for (var i = 0; i < parts.length; i++) {
        _checkCancelled(isCancelled);
        final request = await client.getUrl(Uri.parse(parts[i]));
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException(
              'HTTP ${response.statusCode} ao baixar parte ${i + 1}/${parts.length}.');
        }
        final contentLength = response.contentLength;
        var partBytes = 0;
        await for (final chunk in response) {
          _checkCancelled(isCancelled);
          sink.add(chunk);
          bytesDone += chunk.length;
          partBytes += chunk.length;
          onProgress?.call(_progress(i, parts.length, bytesDone, partBytes,
              contentLength, choice.sizeBytes));
        }
      }
      await sink.flush();
      onProgress?.call(1);
    } finally {
      await sink.close();
      client.close();
    }
  }

  double _progress(int partIndex, int totalParts, int bytesDone, int partBytes,
      int contentLength, int? expectedTotal) {
    if (expectedTotal != null && expectedTotal > 0) {
      return (bytesDone / expectedTotal).clamp(0.0, 1.0);
    }
    final partFraction =
        contentLength > 0 ? partBytes / contentLength : 0.0;
    return ((partIndex + partFraction) / totalParts).clamp(0.0, 1.0);
  }

  void _checkCancelled(bool Function()? isCancelled) {
    if (isCancelled?.call() ?? false) {
      throw DownloadCancelledException('Download cancelado.');
    }
  }
}
