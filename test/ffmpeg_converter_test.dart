library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/data/ffmpeg/ffmpeg_converter.dart';
import 'package:youtube_downloader/domain/models.dart';

void main() {
  final ffmpeg = File('assets/ffmpeg/linux/ffmpeg');
  final available = Platform.isLinux && ffmpeg.existsSync();
  final skipReason =
      available ? false : 'Requer FFmpeg Linux (bash tool/fetch_ffmpeg.sh linux)';

  late Directory temp;
  late String videoWebm;
  late String audioWebm;
  late String subtitleVtt;

  Future<void> runFfmpeg(List<String> args) async {
    final result = await Process.run(ffmpeg.path, ['-hide_banner', ...args]);
    expect(result.exitCode, 0, reason: 'FFmpeg falhou: ${result.stderr}');
  }

  setUpAll(() async {
    if (!available) return;
    temp = await Directory.systemTemp.createTemp('yd_ffmpeg_test');
    videoWebm = '${temp.path}/video.webm';
    audioWebm = '${temp.path}/audio.webm';
    await runFfmpeg([
      '-y',
      '-f', 'lavfi',
      '-i', 'testsrc=duration=1:size=320x240:rate=10',
      '-c:v', 'libvpx-vp9', '-b:v', '0', '-crf', '40',
      videoWebm,
    ]);
    await runFfmpeg([
      '-y',
      '-f', 'lavfi',
      '-i', 'sine=frequency=440:duration=1',
      '-c:a', 'libopus',
      audioWebm,
    ]);
    subtitleVtt = '${temp.path}/subs.vtt';
    await File(subtitleVtt).writeAsString(
        'WEBVTT\n\n00:00.000 --> 00:01.000\nLegenda de teste\n');
  });

  tearDownAll(() async {
    if (available) await temp.delete(recursive: true);
  });

  test('webm video+audio para MP4 (transcodificação)', () async {
    final converter = FfmpegConverter(executablePath: ffmpeg.path);
    final output = '${temp.path}/out.mp4';
    await converter.convert(
      videoInput: videoWebm,
      audioInput: audioWebm,
      format: OutputFormat.mp4,
      outputPath: output,
    );
    expect(File(output).existsSync(), isTrue);
    expect(File(output).lengthSync(), greaterThan(0));
  }, skip: skipReason);

  test('webm video+audio para MKV (remux)', () async {
    final converter = FfmpegConverter(executablePath: ffmpeg.path);
    final output = '${temp.path}/out.mkv';
    await converter.convert(
      videoInput: videoWebm,
      audioInput: audioWebm,
      format: OutputFormat.mkv,
      outputPath: output,
    );
    expect(File(output).existsSync(), isTrue);
    expect(File(output).lengthSync(), greaterThan(0));
  }, skip: skipReason);

  test('legendas embutidas no MP4 gerem stream de subtitle', () async {
    final converter = FfmpegConverter(executablePath: ffmpeg.path);
    final output = '${temp.path}/out_legendado.mp4';
    await converter.convert(
      videoInput: videoWebm,
      audioInput: audioWebm,
      format: OutputFormat.mp4,
      outputPath: output,
      subtitleInput: subtitleVtt,
    );
    expect(File(output).existsSync(), isTrue);

    final probe = await Process.run(ffmpeg.path, ['-i', output]);
    expect(probe.stderr, contains('Subtitle'));
  }, skip: skipReason);

  test('audio webm para MP3', () async {
    final converter = FfmpegConverter(executablePath: ffmpeg.path);
    final output = '${temp.path}/out.mp3';
    await converter.convert(
      audioInput: audioWebm,
      format: OutputFormat.mp3,
      outputPath: output,
    );
    expect(File(output).existsSync(), isTrue);
    expect(File(output).lengthSync(), greaterThan(0));
  }, skip: skipReason);
}
