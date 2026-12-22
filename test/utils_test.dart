library;

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/domain/models.dart';
import 'package:youtube_downloader/domain/utils.dart';

void main() {
  group('DownloadUtils.effectiveFormat', () {
    test('modo vídeo mantém formato de vídeo', () {
      final settings = const AppSettings(format: OutputFormat.mkv);
      expect(DownloadUtils.effectiveFormat(settings), OutputFormat.mkv);
    });

    test('modo vídeo com formato de áudio cai para MP4', () {
      final settings = const AppSettings(format: OutputFormat.mp3);
      expect(DownloadUtils.effectiveFormat(settings), OutputFormat.mp4);
    });

    test('modo áudio mantém formato de áudio', () {
      final settings =
          const AppSettings(audioOnly: true, format: OutputFormat.m4a);
      expect(DownloadUtils.effectiveFormat(settings), OutputFormat.m4a);
    });

    test('modo áudio com formato de vídeo cai para MP3', () {
      final settings = const AppSettings(audioOnly: true, format: OutputFormat.webm);
      expect(DownloadUtils.effectiveFormat(settings), OutputFormat.mp3);
    });
  });

  group('DownloadUtils.sanitizeFileName', () {
    test('remove caracteres inválidos', () {
      expect(
        DownloadUtils.sanitizeFileName('a<b>:c"d/e\\f|g?h*i'),
        'a_b__c_d_e_f_g_h_i',
      );
    });

    test('nome vazio vira video', () {
      expect(DownloadUtils.sanitizeFileName('   '), 'video');
    });
  });
}
