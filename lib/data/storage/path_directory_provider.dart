library;

import 'package:path_provider/path_provider.dart';

import '../../domain/services.dart';

class PathDirectoryProvider implements DirectoryProvider {
  @override
  Future<String> temporaryDirectory() async =>
      (await getTemporaryDirectory()).path;
}
