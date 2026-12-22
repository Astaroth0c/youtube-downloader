library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/domain/download_manager.dart';
import 'package:youtube_downloader/domain/models.dart';
import 'package:youtube_downloader/domain/services.dart';

class FakeResolver implements SourceResolver {
  FakeResolver({this.selection = defaultSelection, this.shouldThrow = false});

  static const defaultSelection = StreamSelection(
    video: StreamChoice(baseUrl: 'https://x/video', container: 'mp4'),
    audio: StreamChoice(baseUrl: 'https://x/audio', container: 'webm'),
  );

  final StreamSelection selection;
  final bool shouldThrow;

  @override
  Future<ResolvedSource> resolve(String url) async => ResolvedSource(
        type: SourceType.video,
        title: 'video',
        videos: const [VideoRef(id: 'id', title: 'title', url: 'url')],
      );

  @override
  Future<StreamSelection> selectStreams(
    String videoId, {
    required bool audioOnly,
    required int maxHeight,
  }) async {
    if (shouldThrow) throw StateError('boom');
    return selection;
  }
}

class FakeDownloader implements StreamDownloader {
  int calls = 0;

  @override
  Future<void> download(
    StreamChoice choice,
    String targetPath, {
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    calls++;
    onProgress?.call(0.5);
    await File(targetPath).writeAsBytes([1, 2, 3]);
    onProgress?.call(1);
  }
}

class FakeConverter implements MediaConverter {
  OutputFormat? lastFormat;

  @override
  Future<void> convert({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
  }) async {
    lastFormat = format;
    await File(outputPath).writeAsBytes([4, 5, 6]);
  }
}

class FakeSaver implements SaveService {
  @override
  Future<String> save({
    required String sourcePath,
    required String fileName,
    required bool isAudio,
  }) async => '/saved/$fileName';
}

class FakeDirectories implements DirectoryProvider {
  late final String path;

  Future<void> init() async {
    path = (await Directory.systemTemp.createTemp()).path;
  }

  @override
  Future<String> temporaryDirectory() async => path;
}

Future<void> waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('timeout aguardando condição');
    }
    await Future.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late FakeResolver resolver;
  late FakeDownloader downloader;
  late FakeConverter converter;
  late FakeDirectories directories;
  late DownloadManager manager;

  setUp(() async {
    resolver = FakeResolver();
    downloader = FakeDownloader();
    converter = FakeConverter();
    directories = FakeDirectories();
    await directories.init();
    manager = DownloadManager(
      resolver: resolver,
      downloader: downloader,
      converter: converter,
      saver: FakeSaver(),
      directories: directories,
    );
  });

  ResolvedSource source(int count) => ResolvedSource(
        type: SourceType.playlist,
        title: 'playlist',
        videos: [
          for (var i = 0; i < count; i++)
            VideoRef(id: 'id$i', title: 'video $i', url: 'url$i'),
        ],
      );

  test('download de vídeo com vídeo+áudio até conclusão', () async {
    manager.addSource(source(1), const AppSettings(format: OutputFormat.mp4));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    final item = manager.items.single;
    expect(item.progress, 1);
    expect(item.outputPath, '/saved/video 0.mp4');
    expect(downloader.calls, 2);
    expect(converter.lastFormat, OutputFormat.mp4);
  });

  test('modo somente áudio baixa apenas áudio e gera MP3', () async {
    resolver = FakeResolver(
      selection: const StreamSelection(
        audio: StreamChoice(baseUrl: 'https://x/audio', container: 'webm'),
      ),
    );
    manager = DownloadManager(
      resolver: resolver,
      downloader: downloader,
      converter: converter,
      saver: FakeSaver(),
      directories: directories,
    );

    manager.addSource(
        source(1), const AppSettings(audioOnly: true, format: OutputFormat.mp3));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(downloader.calls, 1);
    expect(converter.lastFormat, OutputFormat.mp3);
    expect(manager.items.single.outputPath, '/saved/video 0.mp3');
  });

  test('erro do resolver marca item como failed', () async {
    resolver = FakeResolver(shouldThrow: true);
    manager = DownloadManager(
      resolver: resolver,
      downloader: downloader,
      converter: converter,
      saver: FakeSaver(),
      directories: directories,
    );

    manager.addSource(source(1), const AppSettings());
    await waitFor(() => manager.items.single.status == DownloadStatus.failed);

    expect(manager.items.single.errorMessage, contains('boom'));
  });

  test('cancelamento de item pendente', () async {
    manager.addSource(source(2), const AppSettings());
    final second = manager.items[1];
    manager.cancel(second.id);

    await waitFor(() => manager.items.every((item) =>
        item.status == DownloadStatus.completed ||
        item.status == DownloadStatus.cancelled));

    expect(manager.items[0].status, DownloadStatus.completed);
    expect(manager.items[1].status, DownloadStatus.cancelled);
    expect(downloader.calls, 2);
  });
}
