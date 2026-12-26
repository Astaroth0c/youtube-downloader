library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/services.dart';
import 'app_strings.dart';
import 'pages/download_page.dart';
import 'pages/queue_page.dart';
import 'pages/settings_page.dart';
import 'settings_controller.dart';

class MainPage extends StatefulWidget {
  final SourceResolver resolver;

  const MainPage({super.key, required this.resolver});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<SettingsController>().value.locale;
    String t(String key) => AppStrings.t(locale, key);

    final pages = [
      DownloadPage(resolver: widget.resolver),
      const QueuePage(),
      const SettingsPage(),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(t('appTitle'))),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.download),
            label: t('tabDownload'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.queue_music),
            label: t('tabQueue'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings),
            label: t('tabSettings'),
          ),
        ],
      ),
    );
  }
}
