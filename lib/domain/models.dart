library;

enum OutputFormat { mp4, mkv, webm, mp3, m4a }

extension OutputFormatX on OutputFormat {
  String get extension => name;

  bool get isAudio => this == OutputFormat.mp3 || this == OutputFormat.m4a;
}

enum SourceType { video, playlist, channel }

enum DownloadStatus {
  pending,
  resolving,
  downloading,
  converting,
  completed,
  failed,
  cancelled,
}

class VideoRef {
  final String id;
  final String title;
  final String url;

  const VideoRef({
    required this.id,
    required this.title,
    required this.url,
  });
}

class ResolvedSource {
  final SourceType type;
  final String title;
  final List<VideoRef> videos;

  const ResolvedSource({
    required this.type,
    required this.title,
    required this.videos,
  });
}

class StreamChoice {
  final String baseUrl;
  final List<String> fragmentPaths;
  final String container;
  final int? sizeBytes;

  const StreamChoice({
    required this.baseUrl,
    required this.container,
    this.fragmentPaths = const [],
    this.sizeBytes,
  });

  /// URLs das partes do stream, na ordem de download (DASH ou simples).
  List<String> get partUrls {
    if (fragmentPaths.isEmpty) return [baseUrl];
    return [for (final path in fragmentPaths) '$baseUrl$path'];
  }
}

class StreamSelection {
  final StreamChoice? video;
  final StreamChoice? audio;
  final StreamChoice? muxed;

  const StreamSelection({this.video, this.audio, this.muxed});
}

class DownloadItem {
  final String id;
  final VideoRef video;
  DownloadStatus status;
  double progress;
  String? errorMessage;
  String? outputPath;
  String? subtitlePath;
  bool subtitlesEmbedded;

  DownloadItem({
    required this.id,
    required this.video,
    this.status = DownloadStatus.pending,
    this.progress = 0,
    this.errorMessage,
    this.outputPath,
    this.subtitlePath,
    this.subtitlesEmbedded = false,
  });
}

class AppSettings {
  final String? savePath;
  final OutputFormat format;
  final bool audioOnly;
  final int maxVideoHeight;
  final String locale;
  final bool downloadSubtitles;
  final bool automaticTagging;
  final bool openFolderOnDone;
  final String themeMode;

  const AppSettings({
    this.savePath,
    this.format = OutputFormat.mp4,
    this.audioOnly = false,
    this.maxVideoHeight = 1080,
    this.locale = 'pt',
    this.downloadSubtitles = false,
    this.automaticTagging = true,
    this.openFolderOnDone = false,
    this.themeMode = 'system',
  });

  AppSettings copyWith({
    String? savePath,
    OutputFormat? format,
    bool? audioOnly,
    int? maxVideoHeight,
    String? locale,
    bool? downloadSubtitles,
    bool? automaticTagging,
    bool? openFolderOnDone,
    String? themeMode,
  }) {
    return AppSettings(
      savePath: savePath ?? this.savePath,
      format: format ?? this.format,
      audioOnly: audioOnly ?? this.audioOnly,
      maxVideoHeight: maxVideoHeight ?? this.maxVideoHeight,
      locale: locale ?? this.locale,
      downloadSubtitles: downloadSubtitles ?? this.downloadSubtitles,
      automaticTagging: automaticTagging ?? this.automaticTagging,
      openFolderOnDone: openFolderOnDone ?? this.openFolderOnDone,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'savePath': savePath,
        'format': format.name,
        'audioOnly': audioOnly,
        'maxVideoHeight': maxVideoHeight,
        'locale': locale,
        'downloadSubtitles': downloadSubtitles,
        'automaticTagging': automaticTagging,
        'openFolderOnDone': openFolderOnDone,
        'themeMode': themeMode,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      savePath: json['savePath'] as String?,
      format: OutputFormat.values.firstWhere(
        (f) => f.name == json['format'],
        orElse: () => OutputFormat.mp4,
      ),
      audioOnly: json['audioOnly'] as bool? ?? false,
      maxVideoHeight: json['maxVideoHeight'] as int? ?? 1080,
      locale: json['locale'] as String? ?? 'pt',
      downloadSubtitles: json['downloadSubtitles'] as bool? ?? false,
      automaticTagging: json['automaticTagging'] as bool? ?? true,
      openFolderOnDone: json['openFolderOnDone'] as bool? ?? false,
      themeMode: json['themeMode'] as String? ?? 'system',
    );
  }
}
