library;

import 'dart:io';

import 'package:youtube_explode_dart/solvers.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../domain/models.dart';
import '../../domain/services.dart';
import '../../domain/url_router.dart';

class YoutubeSourceResolver implements SourceResolver {
  final YoutubeExplode _yt;

  YoutubeSourceResolver({YoutubeExplode? client}) : _yt = client ?? YoutubeExplode();

  /// Cria o resolver com solver de desafios JS (Deno) quando disponível.
  static Future<YoutubeSourceResolver> create() async {
    final denoExe = await _findDeno();
    if (denoExe != null) {
      try {
        final solver = await DenoEJSSolver.init(denoExe: denoExe);
        return YoutubeSourceResolver(client: YoutubeExplode(jsSolver: solver));
      } catch (_) {
        // Falha ao iniciar o Deno: segue sem solver de challenges JS.
      }
    }
    return YoutubeSourceResolver();
  }

  static Future<String?> _findDeno() async {
    final fileName = Platform.isWindows ? 'deno.exe' : 'deno';

    final besideExecutable = File(
        '${File(Platform.resolvedExecutable).parent.path}/$fileName');
    if (await besideExecutable.exists()) return besideExecutable.path;

    final platformDir = Platform.isWindows ? 'windows' : 'linux';
    final devPath = File('assets/deno/$platformDir/$fileName');
    if (await devPath.exists()) return devPath.path;

    try {
      final result = await Process.run('deno', ['--version']);
      if (result.exitCode == 0) return 'deno';
    } catch (_) {}
    return null;
  }

  @override
  Future<ResolvedSource> resolve(String url) async {
    final target = UrlRouter.parse(url);
    if (target == null) {
      throw const FormatException('URL ou ID do YouTube inválido.');
    }

    switch (target.kind) {
      case UrlKind.video:
        final video = await _yt.videos.get(target.id);
        return ResolvedSource(
          type: SourceType.video,
          title: video.title,
          videos: [_toRef(video)],
        );
      case UrlKind.playlist:
        final playlist = await _yt.playlists.get(target.id);
        final videos = <VideoRef>[];
        await for (final video in _yt.playlists.getVideos(target.id)) {
          videos.add(_toRef(video));
        }
        return ResolvedSource(
          type: SourceType.playlist,
          title: playlist.title,
          videos: videos,
        );
      case UrlKind.channel:
        final id = target.id;
        final channel = id.startsWith('UC')
            ? await _yt.channels.get(id)
            : id.startsWith('@')
                ? await _yt.channels.getByHandle(id.substring(1))
                : await _yt.channels.getByUsername(id);
        final videos = <VideoRef>[];
        await for (final video in _yt.channels.getUploads(channel.id)) {
          videos.add(_toRef(video));
        }
        return ResolvedSource(
          type: SourceType.channel,
          title: channel.title,
          videos: videos,
        );
      case UrlKind.unknown:
        throw const FormatException('Tipo de URL não suportado.');
    }
  }

  @override
  Future<StreamSelection> selectStreams(
    String videoId, {
    required bool audioOnly,
    required int maxHeight,
  }) async {
    final manifest = await _yt.videos.streams.getManifest(videoId);

    StreamChoice choice(StreamInfo stream) => StreamChoice(
          baseUrl: stream.url.toString(),
          container: stream.container.name,
          fragmentPaths: [for (final fragment in stream.fragments) fragment.path],
          sizeBytes: stream.size.totalBytes,
        );

    final audios = manifest.audioOnly.toList()
      ..sort((a, b) =>
          b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));

    if (audioOnly) {
      return StreamSelection(
        audio: audios.isEmpty ? null : choice(audios.first),
      );
    }

    final videos = manifest.videoOnly
        .where((s) => s.videoResolution.height <= maxHeight)
        .toList()
      ..sort((a, b) {
        final byResolution = b.videoResolution.compareTo(a.videoResolution);
        if (byResolution != 0) return byResolution;
        return b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond);
      });

    final muxed = manifest.muxed
        .where((s) => s.videoResolution.height <= maxHeight)
        .toList()
      ..sort((a, b) {
        final byResolution = b.videoResolution.compareTo(a.videoResolution);
        if (byResolution != 0) return byResolution;
        return b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond);
      });

    if (videos.isNotEmpty && audios.isNotEmpty) {
      return StreamSelection(
        video: choice(videos.first),
        audio: choice(audios.first),
      );
    }
    if (muxed.isNotEmpty) {
      return StreamSelection(muxed: choice(muxed.first));
    }
    if (videos.isNotEmpty) {
      return StreamSelection(video: choice(videos.first));
    }
    if (audios.isNotEmpty) {
      return StreamSelection(audio: choice(audios.first));
    }
    return const StreamSelection();
  }

  VideoRef _toRef(Video video) => VideoRef(
        id: video.id.value,
        title: video.title,
        url: 'https://www.youtube.com/watch?v=${video.id.value}',
      );

  void dispose() => _yt.close();
}
