library;

import '../../domain/models.dart';

abstract final class FfmpegArgs {
  /// Monta os argumentos do FFmpeg para merge/conversão.
  ///
  /// Regras:
  /// - Áudio (MP3/M4A): transcodifica o stream de áudio extraindo de muxed ou audio.
  /// - MKV: sempre remux (copy), aceita H.264/VP9/AV1 + AAC/Opus.
  /// - MP4/WebM: copy apenas quando TODAS as entradas já usam o container alvo;
  ///   caso contrário transcodifica (H.264/AAC para MP4, VP9/Opus para WebM).
  static List<String> build({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
    Map<String, String>? metadata,
  }) {
    if (format.isAudio) {
      final source = muxedInput ?? audioInput;
      if (source == null) {
        throw ArgumentError('Conversão de áudio requer stream de áudio.');
      }
      final codec = format == OutputFormat.mp3
          ? ['-codec:a', 'libmp3lame', '-q:a', '2']
          : ['-codec:a', 'aac', '-b:a', '192k'];
      return [
        '-i', source, '-vn', ...codec, ..._metadataArgs(metadata), '-y', outputPath
      ];
    }

    final inputs = [
      ?muxedInput,
      ?videoInput,
      ?audioInput,
    ];
    if (inputs.isEmpty) {
      throw ArgumentError('Nenhuma entrada de vídeo ou áudio fornecida.');
    }

    final args = <String>[for (final input in inputs) ...['-i', input]];
    final separate = muxedInput == null && videoInput != null && audioInput != null;
    if (separate) {
      args.addAll(['-map', '0:v:0', '-map', '1:a:0']);
    }

    final containers = inputs.map((p) => p.split('.').last.toLowerCase());
    final canCopy = switch (format) {
      OutputFormat.mkv => true,
      OutputFormat.mp4 => containers.every((c) => c == 'mp4'),
      OutputFormat.webm => containers.every((c) => c == 'webm'),
      _ => false,
    };

    if (canCopy) {
      args.addAll(['-c', 'copy']);
    } else {
      args.addAll(switch (format) {
        OutputFormat.mp4 => [
            '-codec:v', 'libx264', '-preset', 'veryfast', '-crf', '23',
            '-codec:a', 'aac', '-b:a', '192k',
            '-movflags', '+faststart',
          ],
        OutputFormat.webm => [
            '-codec:v', 'libvpx-vp9', '-crf', '30', '-b:v', '0',
            '-codec:a', 'libopus', '-b:a', '128k',
          ],
        _ => ['-an'],
      });
    }

    args.addAll([..._metadataArgs(metadata), '-y', outputPath]);
    return args;
  }

  static List<String> _metadataArgs(Map<String, String>? metadata) => [
        for (final entry in (metadata ?? {}).entries)
          ...['-metadata', '${entry.key}=${entry.value}'],
      ];
}
