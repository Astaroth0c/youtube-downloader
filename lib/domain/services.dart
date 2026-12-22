library;

import 'models.dart';

abstract interface class SourceResolver {
  Future<ResolvedSource> resolve(String url);

  Future<StreamSelection> selectStreams(
    String videoId, {
    required bool audioOnly,
    required int maxHeight,
  });
}

abstract interface class StreamDownloader {
  Future<void> download(
    StreamChoice choice,
    String targetPath, {
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  });
}

abstract interface class MediaConverter {
  Future<void> convert({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
  });
}

abstract interface class SaveService {
  Future<String> save({
    required String sourcePath,
    required String fileName,
    required bool isAudio,
  });
}

abstract interface class DirectoryProvider {
  Future<String> temporaryDirectory();
}

class DownloadCancelledException implements Exception {
  final String message;
  DownloadCancelledException(this.message);

  @override
  String toString() => message;
}
