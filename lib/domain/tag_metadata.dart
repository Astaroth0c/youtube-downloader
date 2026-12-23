library;

class TagMetadata {
  final String? title;
  final String? artist;
  final String? album;
  final String? genre;

  const TagMetadata({this.title, this.artist, this.album, this.genre});

  Map<String, String> toFfmpegMetadata() {
    final metadata = <String, String>{};
    if (title case final value?) metadata['title'] = value;
    if (artist case final value?) metadata['artist'] = value;
    if (album case final value?) metadata['album'] = value;
    if (genre case final value?) metadata['genre'] = value;
    return metadata;
  }
}

abstract final class TagParser {
  static final _albumReg = RegExp(r'\[([^\]]+)\]');
  static final _parenReg = RegExp(r'\(([^)]+)\)');
  static final _dashReg = RegExp(r'\s+-\s+');

  static const _genres = {
    'rock', 'pop', 'jazz', 'classical', 'metal', 'hip hop', 'hip-hop',
    'electronic', 'reggae', 'blues', 'country', 'folk', 'punk', 'r&b',
    'rnb', 'soul', 'funk', 'disco', 'techno', 'house', 'rap', 'gospel',
  };

  /// Extrai metadados do título do vídeo:
  /// - `[Álbum]` vira album
  /// - `(Gênero)` vira genre quando o conteúdo é um gênero conhecido
  /// - `Artista - Título` separa artist e title
  static TagMetadata parse(String videoTitle) {
    var working = videoTitle.trim();

    String? album;
    final albumMatch = _albumReg.firstMatch(working);
    if (albumMatch != null) {
      final value = albumMatch.group(1)!.trim();
      album = value.isEmpty ? null : value;
      working = working.replaceAll(albumMatch.group(0)!, ' ');
    }

    String? genre;
    final parenMatch = _parenReg.firstMatch(working);
    if (parenMatch != null) {
      final candidate = parenMatch.group(1)!.trim().toLowerCase();
      if (_genres.contains(candidate)) {
        genre = parenMatch.group(1)!.trim();
        working = working.replaceAll(parenMatch.group(0)!, ' ');
      }
    }

    working = working.replaceAll(RegExp(r'\s+'), ' ').trim();

    var title = working;
    String? artist;
    final dashMatch = _dashReg.firstMatch(working);
    if (dashMatch != null) {
      artist = working.substring(0, dashMatch.start).trim();
      title = working.substring(dashMatch.end).trim();
    }

    return TagMetadata(
      title: title.isEmpty ? null : title,
      artist: (artist == null || artist.isEmpty) ? null : artist,
      album: album,
      genre: genre,
    );
  }
}
