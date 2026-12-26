library;

import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models.dart';
import '../../domain/services.dart';
import 'ffmpeg_args.dart';

class FfmpegConverter implements MediaConverter {
  final String? executablePath;
  final String assetsRoot;

  FfmpegConverter({this.executablePath, this.assetsRoot = 'assets/ffmpeg'});

  @override
  Future<void> convert({
    String? videoInput,
    String? audioInput,
    String? muxedInput,
    required OutputFormat format,
    required String outputPath,
    Map<String, String>? metadata,
    String? subtitleInput,
  }) async {
    final args = FfmpegArgs.build(
      videoInput: videoInput,
      audioInput: audioInput,
      muxedInput: muxedInput,
      format: format,
      outputPath: outputPath,
      metadata: metadata,
      subtitleInput: subtitleInput,
    );

    if (Platform.isAndroid) {
      final session = await FFmpegKit.executeWithArguments(args);
      final returnCode = await session.getReturnCode();
      if (!ReturnCode.isSuccess(returnCode)) {
        final trace = await session.getFailStackTrace();
        throw Exception('FFmpeg falhou: $returnCode${trace != null ? '\n$trace' : ''}');
      }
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

    final envPath = Platform.environment['YD_FFMPEG_PATH'];
    if (envPath != null &&
        envPath.isNotEmpty &&
        await File(envPath).exists()) {
      return envPath;
    }

    final besideExecutable = File(
        '${File(Platform.resolvedExecutable).parent.path}/$fileName');
    if (await besideExecutable.exists()) {
      return besideExecutable.path;
    }

    final devPath = File('$assetsRoot/$platformDir/$fileName');
    if (await devPath.exists()) {
      return devPath.path;
    }

    final assetPath = '$assetsRoot/$platformDir/$fileName';
    late ByteData data;
    try {
      data = await rootBundle.load(assetPath);
    } catch (_) {
      throw Exception(
        'FFmpeg não encontrado em "$assetPath". '
        'Execute tool/fetch_ffmpeg.sh para baixar os binários.',
      );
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
