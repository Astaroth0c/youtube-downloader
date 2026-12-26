library;

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'services.dart';
import 'tag_metadata.dart';
import 'utils.dart';

class DownloadManager extends ChangeNotifier {
  final SourceResolver resolver;
  final StreamDownloader downloader;
  final MediaConverter converter;
  final SaveService saver;
  final DirectoryProvider directories;
  final SubtitleService? subtitles;

  final List<DownloadItem> _items = [];
  final Set<String> _cancelled = {};
  bool _running = false;
  AppSettings? _lastSettings;

  DownloadManager({
    required this.resolver,
    required this.downloader,
    required this.converter,
    required this.saver,
    required this.directories,
    this.subtitles,
  });

  List<DownloadItem> get items => List.unmodifiable(_items);

  void addSource(ResolvedSource source, AppSettings settings) {
    _lastSettings = settings;
    for (final video in source.videos) {
      _items.add(DownloadItem(
        id: '${DateTime.now().microsecondsSinceEpoch}_${video.id}_${_items.length}',
        video: video,
      ));
    }
    notifyListeners();
    _processQueue(settings);
  }

  void cancel(String itemId) {
    _cancelled.add(itemId);
    for (final item in _items) {
      if (item.id == itemId &&
          (item.status == DownloadStatus.pending ||
              item.status == DownloadStatus.resolving)) {
        item.status = DownloadStatus.cancelled;
      }
    }
    notifyListeners();
  }

  /// Recoloca um item failed/cancelled na fila para nova tentativa.
  void retry(String itemId) {
    final settings = _lastSettings;
    for (final item in _items) {
      if (item.id == itemId &&
          (item.status == DownloadStatus.failed ||
              item.status == DownloadStatus.cancelled)) {
        _cancelled.remove(itemId);
        item.status = DownloadStatus.pending;
        item.errorMessage = null;
        item.progress = 0;
      }
    }
    notifyListeners();
    if (settings != null) _processQueue(settings);
  }

  Future<void> _processQueue(AppSettings settings) async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        DownloadItem? next;
        for (final item in _items) {
          if (item.status == DownloadStatus.pending &&
              !_cancelled.contains(item.id)) {
            next = item;
            break;
          }
        }
        if (next == null) break;
        await _processItem(next, settings);
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _processItem(DownloadItem item, AppSettings settings) async {
    final format = DownloadUtils.effectiveFormat(settings);
    Directory? workDir;
    try {
      item.status = DownloadStatus.resolving;
      item.errorMessage = null;
      notifyListeners();

      if (_cancelled.contains(item.id)) {
        item.status = DownloadStatus.cancelled;
        notifyListeners();
        return;
      }

      StreamSelection selection;
      try {
        selection = await resolver.selectStreams(
          item.video.id,
          audioOnly: settings.audioOnly,
          maxHeight: settings.maxVideoHeight,
        );
      } catch (e) {
        throw StateError('Falha ao obter streams do vídeo: $e');
      }

      final temp = await directories.temporaryDirectory();
      workDir = Directory('$temp/yd_${item.id}');
      await workDir.create(recursive: true);

      String? videoInput;
      String? audioInput;
      String? muxedInput;

      item.status = DownloadStatus.downloading;
      notifyListeners();

      Future<void> downloadTo(
        StreamChoice choice,
        String name,
        void Function(String) assign,
      ) async {
        final path = '${workDir!.path}/$name';
        try {
          await downloader.download(
            choice,
            path,
            onProgress: (p) {
              item.progress = p;
              notifyListeners();
            },
            isCancelled: () => _cancelled.contains(item.id),
          );
        } catch (e) {
          throw StateError('Falha no download de $name: $e');
        }
        assign(path);
      }

      if (selection.muxed case final muxed?) {
        await downloadTo(muxed, 'muxed.${muxed.container}', (p) => muxedInput = p);
      } else {
        if (selection.video case final video?) {
          await downloadTo(
            video,
            'video.${video.container}',
            (p) => videoInput = p,
          );
        }
        if (selection.audio case final audio?) {
          await downloadTo(
            audio,
            'audio.${audio.container}',
            (p) => audioInput = p,
          );
        }
      }

      if (_cancelled.contains(item.id)) {
        item.status = DownloadStatus.cancelled;
        notifyListeners();
        return;
      }

      if (videoInput == null && audioInput == null && muxedInput == null) {
        throw StateError('Nenhum stream disponível para este vídeo.');
      }

      final baseName = DownloadUtils.sanitizeFileName(item.video.title);

      String? vttPath;
      if (settings.downloadSubtitles && subtitles != null && !settings.audioOnly) {
        try {
          final content =
              await subtitles!.fetchSubtitle(item.video.id, settings.locale);
          if (content != null && content.isNotEmpty) {
            vttPath = '${workDir.path}/$baseName.vtt';
            await File(vttPath).writeAsString(content);
          }
        } catch (_) {
          // Legendas são best-effort: não falha o download do vídeo.
        }
      }
      final embedSubs = vttPath != null &&
          (format == OutputFormat.mp4 || format == OutputFormat.mkv);

      item.status = DownloadStatus.converting;
      item.progress = 0;
      notifyListeners();

      final outputPath = '${workDir.path}/output.${format.extension}';
      final metadata = settings.automaticTagging
          ? TagParser.parse(item.video.title).toFfmpegMetadata()
          : null;
      try {
        await converter.convert(
          videoInput: videoInput,
          audioInput: audioInput,
          muxedInput: muxedInput,
          format: format,
          outputPath: outputPath,
          metadata: metadata,
          subtitleInput: embedSubs ? vttPath : null,
        );
      } catch (e) {
        throw StateError('Falha na conversão do vídeo: $e');
      }

      final fileName = '$baseName.${format.extension}';
      final saved = await saver.save(
        sourcePath: outputPath,
        fileName: fileName,
        isAudio: format.isAudio,
      );
      item.outputPath = saved;

      if (vttPath case final path?) {
        try {
          if (embedSubs) {
            item.subtitlesEmbedded = true;
            item.subtitlePath = saved;
          } else {
            item.subtitlePath = await saver.save(
              sourcePath: path,
              fileName: '$baseName.vtt',
              isAudio: false,
            );
          }
        } catch (_) {
          // Salvar legendas é best-effort.
        }
      }

      if (settings.openFolderOnDone) {
        try {
          await saver.openContainingFolder(saved);
        } catch (_) {
          // Abrir a pasta é Best-effort.
        }
      }

      item.progress = 1;
      item.status = DownloadStatus.completed;
      notifyListeners();
    } catch (error) {
      if (_cancelled.contains(item.id)) {
        item.status = DownloadStatus.cancelled;
      } else {
        item.status = DownloadStatus.failed;
        item.errorMessage = error.toString();
      }
      notifyListeners();
    } finally {
      if (workDir != null) {
        try {
          await workDir.delete(recursive: true);
        } catch (_) {
          // Melhor esforço na limpeza do diretório temporário.
        }
      }
    }
  }
}
