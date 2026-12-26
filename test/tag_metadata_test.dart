library;

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/domain/tag_metadata.dart';

void main() {
  group('TagParser.parse', () {
    test('Artista - Título [Álbum]', () {
      final tags = TagParser.parse('Artist Name - Song Name [The Album]');
      expect(tags.artist, 'Artist Name');
      expect(tags.title, 'Song Name');
      expect(tags.album, 'The Album');
      expect(tags.genre, isNull);
    });

    test('gênero conhecido entre parênteses', () {
      final tags = TagParser.parse('Song Name (Rock)');
      expect(tags.title, 'Song Name');
      expect(tags.genre, 'Rock');
    });

    test('parênteses com texto comum não viram gênero', () {
      final tags = TagParser.parse('Song Name (Official Video)');
      expect(tags.title, 'Song Name (Official Video)');
      expect(tags.genre, isNull);
    });

    test('título simples sem artista', () {
      final tags = TagParser.parse('Just a title');
      expect(tags.title, 'Just a title');
      expect(tags.artist, isNull);
      expect(tags.album, isNull);
    });

    test('toFfmpegMetadata omite campos nulos', () {
      final tags = TagParser.parse('Artist - Song [Album] (Jazz)');
      final metadata = tags.toFfmpegMetadata();
      expect(metadata['artist'], 'Artist');
      expect(metadata['title'], 'Song');
      expect(metadata['album'], 'Album');
      expect(metadata['genre'], 'Jazz');
      expect(metadata.length, 4);
    });
  });
}
