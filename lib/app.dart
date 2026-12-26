library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/ffmpeg/ffmpeg_converter.dart';
import 'data/storage/app_settings_store.dart';
import 'data/storage/path_directory_provider.dart';
import 'data/storage/save_service.dart';
import 'data/youtube/http_stream_downloader.dart';
import 'data/youtube/youtube_subtitle_service.dart';
import 'domain/download_manager.dart';
import 'domain/services.dart';
import 'presentation/app_theme.dart';
import 'presentation/main_page.dart';
import 'presentation/settings_controller.dart';

class YouTubeDownloaderApp extends StatefulWidget {
  final AppSettingsStore store;
  final SourceResolver resolver;

  const YouTubeDownloaderApp({
    super.key,
    required this.store,
    required this.resolver,
  });

  @override
  State<YouTubeDownloaderApp> createState() => _YouTubeDownloaderAppState();
}

class _YouTubeDownloaderAppState extends State<YouTubeDownloaderApp> {
  late final SettingsController _settings;
  late final DownloadManager _manager;
  late final YoutubeSubtitleService _subtitles;

  @override
  void initState() {
    super.initState();
    _settings = SettingsController(widget.store, widget.store.load());
    _subtitles = YoutubeSubtitleService();
    _manager = DownloadManager(
      resolver: widget.resolver,
      downloader: HttpStreamDownloader(),
      converter: FfmpegConverter(),
      saver: AppSaveService(
        savePathProvider: () => _settings.value.savePath,
        mediaStoreChannel: Platform.isAndroid
            ? const MethodChannel('youtube_downloader/media_store')
            : null,
      ),
      directories: PathDirectoryProvider(),
      subtitles: _subtitles,
    );
  }

  @override
  void dispose() {
    _manager.dispose();
    _settings.dispose();
    _subtitles.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _manager),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settingsController, _) {
          final settings = settingsController.value;
          return MaterialApp(
            title: 'YouTube Downloader',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: AppTheme.modeFromString(settings.themeMode),
            home: MainPage(resolver: widget.resolver),
          );
        },
      ),
    );
  }
}
