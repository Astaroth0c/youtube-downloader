library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/services.dart';

class AppSaveService implements SaveService {
  final String? Function() savePathProvider;
  final MethodChannel? mediaStoreChannel;

  AppSaveService({String? Function()? savePathProvider, this.mediaStoreChannel})
      : savePathProvider = savePathProvider ?? (() => null);

  @override
  Future<String> save({
    required String sourcePath,
    required String fileName,
    required bool isAudio,
  }) async {
    if (Platform.isAndroid && mediaStoreChannel != null) {
      final result = await mediaStoreChannel!.invokeMethod<String>('saveFile', {
        'path': sourcePath,
        'fileName': fileName,
        'isAudio': isAudio,
      });
      if (result == null) {
        throw Exception('Falha ao salvar arquivo no MediaStore.');
      }
      return result;
    }

    final configured = savePathProvider();
    late final Directory directory;
    if (configured != null && configured.isNotEmpty) {
      directory = Directory(configured);
    } else {
      directory = await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    }
    final target = File('${directory.path}/$fileName');
    await target.parent.create(recursive: true);
    await File(sourcePath).copy(target.path);
    return target.path;
  }
}
