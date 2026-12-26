library;

import 'models.dart';

abstract final class DownloadUtils {
  /// Normaliza o formato de saída conforme o modo (vídeo ou somente áudio).
  static OutputFormat effectiveFormat(AppSettings settings) {
    if (settings.audioOnly) {
      return settings.format.isAudio ? settings.format : OutputFormat.mp3;
    }
    return settings.format.isAudio ? OutputFormat.mp4 : settings.format;
  }

  /// Remove caracteres inválidos de nomes de arquivo nas plataformas.
  static String sanitizeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_');
    final trimmed = cleaned.trim();
    return trimmed.isEmpty ? 'video' : trimmed;
  }
}
