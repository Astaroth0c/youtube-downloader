library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models.dart';
import '../../domain/services.dart';
import 'ffmpeg_args.dart';
import 'ffmpeg_kit_channel.dart';

class FfmpegConverter implements MediaConverter {
  final String? executablePath;
  final String assetsRoot;
  final FfmpegKitChannel kitChannel;

  FfmpegConverter({
    this.executablePath,
    this.assetsRoot = 'assets/ffmpeg',
    FfmpegKitChannel? kitChannel,
  }) : kitChannel = kitChannel ?? const FfmpegKitChannel();

  @override
  Future<void> convert({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
  }) async {
    final args = FfmpegArgs.build(
      videoInput: videoInput,
      audioInput: audioInput,
      muxedInput: muxedInput,
      format: format,
      outputPath: outputPath,
    );
    if (Platform.isAndroid) {
      await kitChannel.execute(args);
      return;
    }

    final executable = await _resolveExecutable();
    final result = await Process.run(executable, args);
    if (result.exitCode != 0) {
      throw Exception('FFmpeg falhou (código ${result.exitCode}):\n${result.stderr}');
    }
  }

  Future<String> _resolveExecutable() async {
    if (executablePath case final path?) return path;

    final platformDir = Platform.isAndroid
        ? 'android'
        : Platform.isWindows
            ? 'windows'
            : 'linux';
    final fileName = Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';
    final assetPath = '$assetsRoot/$platformDir/$fileName';

    late ByteData data;
    try {
      data = await rootBundle.load(assetPath);
    } catch (_) {
      throw Exception(
        'FFmpeg não encontrado em "$assetPath". '
        'Execute tool/fetch_ffmpeg.sh para baixar os binários.',);
    }

    final temp = await getTemporaryDirectory();
    final out = File('${temp.path}/yd_ffmpeg/$platformDir/$fileName');
    await out.parent.create(recursive: true);
    await out.writeAsBytes(data.buffer.asUint8List());
    if (!Platform.isWindows) {
      await Process.run('chmod', ['+x', out.path]);
    }
    return out.path;
  }
}
