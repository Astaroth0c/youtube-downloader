library;

import 'package:flutter/services.dart';

class FfmpegKitChannel {
  final MethodChannel _channel;

  const FfmpegKitChannel({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel('youtube_downloader/ffmpeg');

  Future<void> execute(List<String> args) async {
    final command = args.map(_quote).join(' ');
    try {
      await _channel.invokeMethod<int>('execute', {'command': command});
    } on PlatformException catch (error) {
      throw Exception('FFmpeg falhou: ${error.message}');
    }
  }

  static String _quote(String arg) => '"${arg.replaceAll('"', '\\"')}"';
}
