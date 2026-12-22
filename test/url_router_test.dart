library;

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/domain/url_router.dart';

void main() {
  group('UrlRouter.parse', () {
    test('ID de vídeo cru', () {
      final target = UrlRouter.parse('dQw4w9WgXcQ');
      expect(target?.kind, UrlKind.video);
      expect(target?.id, 'dQw4w9WgXcQ');
    });

    test('URL watch', () {
      final target =
          UrlRouter.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ');
      expect(target?.kind, UrlKind.video);
      expect(target?.id, 'dQw4w9WgXcQ');
    });

    test('URL curta youtu.be', () {
      final target = UrlRouter.parse('https://youtu.be/dQw4w9WgXcQ?t=42');
      expect(target?.kind, UrlKind.video);
      expect(target?.id, 'dQw4w9WgXcQ');
    });

    test('URL shorts', () {
      final target =
          UrlRouter.parse('https://www.youtube.com/shorts/dQw4w9WgXcQ');
      expect(target?.kind, UrlKind.video);
    });

    test('URL de playlist', () {
      final target = UrlRouter.parse(
          'https://www.youtube.com/playlist?list=PL9tY0BWXOZFuFEG_GtOBZ8-8wbkH-NVAr');
      expect(target?.kind, UrlKind.playlist);
      expect(target?.id, 'PL9tY0BWXOZFuFEG_GtOBZ8-8wbkH-NVAr');
    });

    test('URL watch com list tem precedência (playlist)', () {
      final target = UrlRouter.parse(
          'https://www.youtube.com/watch?v=dQw4w9WgXcQ&list=PL123abc');
      expect(target?.kind, UrlKind.playlist);
      expect(target?.id, 'PL123abc');
    });

    test('canal por ID', () {
      final target = UrlRouter.parse(
          'https://www.youtube.com/channel/UCuAXFkgsw1L7xaCfnd5JJOw');
      expect(target?.kind, UrlKind.channel);
      expect(target?.id, 'UCuAXFkgsw1L7xaCfnd5JJOw');
    });

    test('canal por handle', () {
      final target = UrlRouter.parse('https://www.youtube.com/@youtube');
      expect(target?.kind, UrlKind.channel);
      expect(target?.id, '@youtube');
    });

    test('canal por usuário', () {
      final target = UrlRouter.parse('https://www.youtube.com/user/youtube');
      expect(target?.kind, UrlKind.channel);
      expect(target?.id, 'youtube');
    });

    test('entradas inválidas', () {
      expect(UrlRouter.parse(''), isNull);
      expect(UrlRouter.parse('https://example.com'), isNull);
      expect(UrlRouter.parse('https://www.youtube.com/'), isNull);
    });
  });
}
