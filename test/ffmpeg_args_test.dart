library;

import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_downloader/data/ffmpeg/ffmpeg_args.dart';
import 'package:youtube_downloader/domain/models.dart';

void main() {
  group('FfmpegArgs.build', () {
    test('MP3 a partir de stream de áudio', () {
      final args = FfmpegArgs.build(
        audioInput: '/tmp/audio.webm',
        format: OutputFormat.mp3,
        outputPath: '/tmp/out.mp3',
      );
      expect(args, contains('libmp3lame'));
      expect(args, contains('-vn'));
      expect(args.last, '/tmp/out.mp3');
    });

    test('M4A a partir de muxed', () {
      final args = FfmpegArgs.build(
        muxedInput: '/tmp/muxed.mp4',
        format: OutputFormat.m4a,
        outputPath: '/tmp/out.m4a',
      );
      expect(args, contains('aac'));
      expect(args, contains('-vn'));
    });

    test('conversão de áudio sem fonte de áudio falha', () {
      expect(
        () => FfmpegArgs.build(
          format: OutputFormat.mp3,
          outputPath: '/tmp/out.mp3',
        ),
        throwsArgumentError,
      );
    });

    test('MKV com streams separados sempre remuxa', () {
      final args = FfmpegArgs.build(
        videoInput: '/tmp/video.webm',
        audioInput: '/tmp/audio.webm',
        format: OutputFormat.mkv,
        outputPath: '/tmp/out.mkv',
      );
      expect(args, contains('copy'));
      expect(args, contains('-map'));
      expect(args, isNot(contains('libx264')));
    });

    test('MP4 com entradas MP4 remuxa', () {
      final args = FfmpegArgs.build(
        videoInput: '/tmp/video.mp4',
        audioInput: '/tmp/audio.mp4',
        format: OutputFormat.mp4,
        outputPath: '/tmp/out.mp4',
      );
      expect(args, contains('copy'));
    });

    test('MP4 com entradas WebM transcodifica para H.264/AAC', () {
      final args = FfmpegArgs.build(
        videoInput: '/tmp/video.webm',
        audioInput: '/tmp/audio.webm',
        format: OutputFormat.mp4,
        outputPath: '/tmp/out.mp4',
      );
      expect(args, contains('libx264'));
      expect(args, contains('aac'));
      expect(args, isNot(contains('copy')));
    });

    test('WebM com muxed WebM remuxa', () {
      final args = FfmpegArgs.build(
        muxedInput: '/tmp/muxed.webm',
        format: OutputFormat.webm,
        outputPath: '/tmp/out.webm',
      );
      expect(args, contains('copy'));
    });

    test('WebM com muxed MP4 transcodifica para VP9/Opus', () {
      final args = FfmpegArgs.build(
        muxedInput: '/tmp/muxed.mp4',
        format: OutputFormat.webm,
        outputPath: '/tmp/out.webm',
      );
      expect(args, contains('libvpx-vp9'));
      expect(args, contains('libopus'));
    });

    test('metadados viram opções -metadata', () {
      final args = FfmpegArgs.build(
        audioInput: '/tmp/audio.webm',
        format: OutputFormat.mp3,
        outputPath: '/tmp/out.mp3',
        metadata: {'title': 'Song', 'artist': 'Artist'},
      );
      final metadataIndex = args.indexOf('-metadata');
      expect(metadataIndex, greaterThan(0));
      expect(args[metadataIndex + 1], 'title=Song');
      expect(args, contains('artist=Artist'));
    });

    test('legendas embutidas em MP4 com muxed', () {
      final args = FfmpegArgs.build(
        muxedInput: '/tmp/muxed.mp4',
        format: OutputFormat.mp4,
        outputPath: '/tmp/out.mp4',
        subtitleInput: '/tmp/subs.vtt',
      );
      expect(args, contains('mov_text'));
      expect(args, contains('/tmp/subs.vtt'));
      expect(args, contains('1:0'));
    });

    test('legendas embutidas em MKV com streams separados', () {
      final args = FfmpegArgs.build(
        videoInput: '/tmp/video.webm',
        audioInput: '/tmp/audio.webm',
        format: OutputFormat.mkv,
        outputPath: '/tmp/out.mkv',
        subtitleInput: '/tmp/subs.vtt',
      );
      expect(args, contains('srt'));
      expect(args, contains('2:0'));
    });

    test('legendas são ignoradas em WebM', () {
      final args = FfmpegArgs.build(
        muxedInput: '/tmp/muxed.webm',
        format: OutputFormat.webm,
        outputPath: '/tmp/out.webm',
        subtitleInput: '/tmp/subs.vtt',
      );
      expect(args, isNot(contains('/tmp/subs.vtt')));
      expect(args, isNot(contains('srt')));
    });

    test('nenhuma entrada de vídeo falha', () {
      expect(
        () => FfmpegArgs.build(
          format: OutputFormat.mp4,
          outputPath: '/tmp/out.mp4',
        ),
        throwsArgumentError,
      );
    });
  });
}
