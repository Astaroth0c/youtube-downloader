library;

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/storage/app_settings_store.dart';
import 'data/youtube/youtube_source_resolver.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppSettingsStore.create();
  final resolver = await YoutubeSourceResolver.create();
  runApp(YouTubeDownloaderApp(store: store, resolver: resolver));
}
