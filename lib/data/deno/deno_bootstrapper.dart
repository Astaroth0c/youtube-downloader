library;

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

/// Localiza ou baixa o Deno necessário para decifrar challenges JS do
/// YouTube no desktop. O binário é baixado sob demanda (zip oficial do
/// Deno) e cacheado no diretório temporário, para não aumentar o
/// instalador e respeita o limite de tamanho do GitHub.
abstract final class DenoBootstrapper {
  static const _version = 'v2.9.10';
  static const _base =
      'https://github.com/denoland/deno/releases/download/$_version';

  static String get _fileName => Platform.isWindows ? 'deno.exe' : 'deno';

  static String get _asset => Platform.isWindows
      ? 'deno-x86_64-pc-windows-msvc.zip'
      : 'deno-x86_64-unknown-linux-gnu.zip';

  static Future<String?> ensureDeno() async {
    final besideExecutable = File(
        '${File(Platform.resolvedExecutable).parent.path}/$_fileName');
    if (await besideExecutable.exists()) return besideExecutable.path;

    final platformDir = Platform.isWindows ? 'windows' : 'linux';
    final devPath = File('assets/deno/$platformDir/$_fileName');
    if (await devPath.exists()) return devPath.path;

    try {
      final result = await Process.run('deno', ['--version']);
      if (result.exitCode == 0) return 'deno';
    } catch (_) {}

    return _downloadDeno();
  }

  static Future<String?> _downloadDeno() async {
    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse('$_base/$_asset'));
      request.headers.set('User-Agent', 'YouTubeDownloader/1.0');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        client.close();
        return null;
      }
      final bytes = await response.fold<List<int>>(
          <int>[], (acc, chunk) => acc..addAll(chunk));
      client.close();

      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/yd_deno');
      await dir.create(recursive: true);
      final target = File('${dir.path}/$_fileName');
      if (await target.exists()) return target.path;

      final archive = ZipDecoder().decodeBytes(bytes);
      for (final file in archive.files) {
        if (file.isFile &&
            (file.name == _fileName || file.name.endsWith('/$_fileName'))) {
          await target.writeAsBytes(file.content as List<int>);
          break;
        }
      }
      if (!await target.exists()) return null;
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', target.path]);
      }
      return target.path;
    } catch (_) {
      return null;
    }
  }
}
