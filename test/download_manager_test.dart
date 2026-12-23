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
  bool shouldThrow;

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

class FakeSubtitleService implements SubtitleService {
  String? content = 'WEBVTT\n\n00:00.000 --> 00:01.000\nOlá';
  int calls = 0;

  @override
  Future<String?> fetchSubtitle(String videoId, String preferredLanguage) async {
    calls++;
    return content;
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
  Map<String, String>? lastMetadata;
  String? lastSubtitleInput;

  @override
  Future<void> convert({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
    Map<String, String>? metadata,
    String? subtitleInput,
  }) async {
    lastFormat = format;
    lastMetadata = metadata;
    lastSubtitleInput = subtitleInput;
    await File(outputPath).writeAsBytes([4, 5, 6]);
  }
}

class FakeSaver implements SaveService {
  final savedNames = <String>[];
  String? openedFolderOf;

  @override
  Future<String> save({
    required String sourcePath,
    required String fileName,
    required bool isAudio,
  }) async {
    savedNames.add(fileName);
    return '/saved/$fileName';
  }

  @override
  Future<void> openContainingFolder(String filePath) async {
    openedFolderOf = filePath;
  }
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
  late FakeSubtitleService subtitles;
  late FakeDownloader downloader;
  late FakeConverter converter;
  late FakeSaver saver;
  late FakeDirectories directories;
  late DownloadManager manager;

  setUp(() async {
    resolver = FakeResolver();
    subtitles = FakeSubtitleService();
    downloader = FakeDownloader();
    converter = FakeConverter();
    saver = FakeSaver();
    directories = FakeDirectories();
    await directories.init();
    manager = DownloadManager(
      resolver: resolver,
      downloader: downloader,
      converter: converter,
      saver: saver,
      directories: directories,
      subtitles: subtitles,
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
      saver: saver,
      directories: directories,
      subtitles: subtitles,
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
    resolver.shouldThrow = true;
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

  test('legendas são embutidas no MP4', () async {
    manager.addSource(source(1),
        const AppSettings(downloadSubtitles: true, format: OutputFormat.mp4));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(subtitles.calls, 1);
    expect(converter.lastSubtitleInput, isNotNull);
    expect(manager.items.single.subtitlesEmbedded, isTrue);
    expect(manager.items.single.subtitlePath, '/saved/video 0.mp4');
    expect(saver.savedNames, isNot(contains('video 0.vtt')));
  });

  test('legendas viram .vtt lateral em WebM', () async {
    manager.addSource(source(1),
        const AppSettings(downloadSubtitles: true, format: OutputFormat.webm));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(converter.lastSubtitleInput, isNull);
    expect(manager.items.single.subtitlesEmbedded, isFalse);
    expect(manager.items.single.subtitlePath, '/saved/video 0.vtt');
    expect(saver.savedNames, contains('video 0.vtt'));
  });

  test('sem legendas quando desabilitadas ou modo áudio', () async {
    manager.addSource(source(1), const AppSettings(downloadSubtitles: false));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);
    expect(subtitles.calls, 0);
  });

  test('tagging automático envia metadados ao conversor', () async {
    manager.addSource(source(1), const AppSettings());
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(converter.lastMetadata?['title'], 'video 0');
  });

  test('tagging desabilitado envia metadados nulos', () async {
    manager.addSource(source(1), const AppSettings(automaticTagging: false));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(converter.lastMetadata, isNull);
  });

  test('abrir pasta ao concluir chama o saver', () async {
    manager.addSource(source(1), const AppSettings(openFolderOnDone: true));
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(saver.openedFolderOf, '/saved/video 0.mp4');
  });

  test('retry reprocessa item que falhou', () async {
    resolver.shouldThrow = true;
    manager.addSource(source(1), const AppSettings());
    await waitFor(() => manager.items.single.status == DownloadStatus.failed);

    resolver.shouldThrow = false;
    manager.retry(manager.items.single.id);
    await waitFor(
        () => manager.items.single.status == DownloadStatus.completed);

    expect(manager.items.single.outputPath, '/saved/video 0.mp4');
  });
}
