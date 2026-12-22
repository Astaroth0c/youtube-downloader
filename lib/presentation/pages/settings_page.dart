library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/models.dart';
import '../app_strings.dart';
import '../settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>().value;
    final controller = context.read<SettingsController>();
    final locale = settings.locale;
    String t(String key) => AppStrings.t(locale, key);

    Future<void> pickFolder() async {
      final uri = await FilePicker.pickDirectory();
      if (uri != null) {
        await controller.update(settings.copyWith(savePath: uri.toFilePath()));
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: Text(t('audioOnly')),
          value: settings.audioOnly,
          onChanged: (value) => controller.update(settings.copyWith(
            audioOnly: value,
            format: value
                ? (settings.format.isAudio ? settings.format : OutputFormat.mp3)
                : (settings.format.isAudio
                    ? OutputFormat.mp4
                    : settings.format),
          )),
        ),
        DropdownButtonFormField<OutputFormat>(
          initialValue: settings.format,
          decoration: InputDecoration(
            labelText: t('format'),
            border: const OutlineInputBorder(),
          ),
          items: OutputFormat.values
              .map((format) => DropdownMenuItem(
                    value: format,
                    child: Text(format.extension.toUpperCase()),
                  ))
              .toList(),
          onChanged: (format) {
            if (format != null) {
              controller.update(settings.copyWith(format: format));
            }
          },
        ),
        const SizedBox(height: 16),
        if (!Platform.isAndroid) ...[
          ListTile(
            leading: const Icon(Icons.folder),
            title: Text(t('savePath')),
            subtitle: Text(settings.savePath ?? t('savePathDefault')),
            trailing: IconButton(
              icon: const Icon(Icons.folder_open),
              tooltip: t('chooseFolder'),
              onPressed: pickFolder,
            ),
          ),
          const SizedBox(height: 8),
        ],
        DropdownButtonFormField<String>(
          initialValue: locale,
          decoration: InputDecoration(
            labelText: t('language'),
            border: const OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'pt', child: Text('Português')),
            DropdownMenuItem(value: 'en', child: Text('English')),
          ],
          onChanged: (language) {
            if (language != null) {
              controller.update(settings.copyWith(locale: language));
            }
          },
        ),
      ],
    );
  }
}
