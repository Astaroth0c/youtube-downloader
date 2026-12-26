library;

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/domain/models.dart';

void main() {
  group('AppSettings serialização', () {
    test('roundtrip preserva todos os campos', () {
      const original = AppSettings(
        savePath: '/tmp/downloads',
        format: OutputFormat.mkv,
        audioOnly: false,
        maxVideoHeight: 1080,
        locale: 'en',
        downloadSubtitles: true,
        automaticTagging: false,
        openFolderOnDone: true,
        themeMode: 'dark',
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.savePath, '/tmp/downloads');
      expect(restored.format, OutputFormat.mkv);
      expect(restored.locale, 'en');
      expect(restored.downloadSubtitles, isTrue);
      expect(restored.automaticTagging, isFalse);
      expect(restored.openFolderOnDone, isTrue);
      expect(restored.themeMode, 'dark');
    });

    test('json antigo usa defaults para novos campos', () {
      final settings = AppSettings.fromJson({'format': 'mp4', 'locale': 'pt'});
      expect(settings.downloadSubtitles, isFalse);
      expect(settings.automaticTagging, isTrue);
      expect(settings.openFolderOnDone, isFalse);
      expect(settings.themeMode, 'system');
    });
  });
}
