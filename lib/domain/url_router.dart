library;

enum UrlKind { video, playlist, channel, unknown }

class UrlTarget {
  final UrlKind kind;
  final String id;

  const UrlTarget(this.kind, this.id);
}

abstract final class UrlRouter {
  static final _videoId = RegExp(r'^[\w-]{11}$');
  static final _watch = RegExp(r'[?&]v=([\w-]{11})(?:&|/|$)');
  static final _short = RegExp(r'youtu\.be/([\w-]{11})(?:\?|&|/|$)');
  static final _pathVideo =
      RegExp(r'youtube\.[\w.]+/(?:embed|shorts|live)/([\w-]{11})(?:\?|&|/|$)');
  static final _playlist = RegExp(r'[?&]list=([\w-]+)');
  static final _channelId = RegExp(r'youtube\.[\w.]+/channel/(UC[\w-]+)');
  static final _channelHandle = RegExp(r'youtube\.[\w.]+/@([\w.-]+)');
  static final _channelUser = RegExp(
      r'youtube\.[\w.]+/(?:user|c)/([\w.-]+)');

  /// Classifica uma URL ou ID do YouTube. Retorna null se inválido.
  static UrlTarget? parse(String input) {
    final value = input.trim();
    if (value.isEmpty) return null;

    if (_videoId.hasMatch(value)) {
      return UrlTarget(UrlKind.video, value);
    }

    final playlistMatch = _playlist.firstMatch(value);
    if (playlistMatch != null) {
      return UrlTarget(UrlKind.playlist, playlistMatch.group(1)!);
    }

    for (final pattern in [_watch, _short, _pathVideo]) {
      final match = pattern.firstMatch(value);
      if (match != null) {
        return UrlTarget(UrlKind.video, match.group(1)!);
      }
    }

    final channelIdMatch = _channelId.firstMatch(value);
    if (channelIdMatch != null) {
      return UrlTarget(UrlKind.channel, channelIdMatch.group(1)!);
    }

    final handleMatch = _channelHandle.firstMatch(value);
    if (handleMatch != null) {
      return UrlTarget(UrlKind.channel, '@${handleMatch.group(1)!}');
    }

    final userMatch = _channelUser.firstMatch(value);
    if (userMatch != null) {
      return UrlTarget(UrlKind.channel, userMatch.group(1)!);
    }

    return null;
  }
}
