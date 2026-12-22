library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/download_manager.dart';
import '../../domain/models.dart';
import '../../domain/services.dart';
import '../app_strings.dart';
import '../settings_controller.dart';

class DownloadPage extends StatefulWidget {
  final SourceResolver resolver;

  const DownloadPage({super.key, required this.resolver});

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final _urlController = TextEditingController();
  ResolvedSource? _resolved;
  bool _resolving = false;
  String? _error;

  String get _locale => context.read<SettingsController>().value.locale;

  String t(String key, {int? count}) =>
      AppStrings.t(_locale, key, count: count);

  Future<void> _resolve() async {
    setState(() {
      _resolving = true;
      _error = null;
      _resolved = null;
    });
    try {
      final source = await widget.resolver.resolve(_urlController.text);
      if (!mounted) return;
      setState(() {
        if (source.videos.isEmpty) {
          _error = t('noVideos');
        } else {
          _resolved = source;
        }
      });
    } on FormatException {
      if (mounted) setState(() => _error = t('invalidUrl'));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _updateSettings(AppSettings settings) =>
      context.read<SettingsController>().update(settings);

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>().value;
    final formats = settings.audioOnly
        ? [OutputFormat.mp3, OutputFormat.m4a]
        : [OutputFormat.mp4, OutputFormat.mkv, OutputFormat.webm];
    final selectedFormat = formats.contains(settings.format)
        ? settings.format
        : formats.first;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _urlController,
          decoration: InputDecoration(
            labelText: t('urlLabel'),
            border: const OutlineInputBorder(),
            hintText: 'https://www.youtube.com/...',
          ),
          onSubmitted: (_) => _resolving ? null : _resolve(),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: Text(t('audioOnly')),
          value: settings.audioOnly,
          onChanged: (value) => _updateSettings(settings.copyWith(
            audioOnly: value,
            format: value
                ? (settings.format.isAudio ? settings.format : OutputFormat.mp3)
                : (settings.format.isAudio
                    ? OutputFormat.mp4
                    : settings.format),
          )),
        ),
        DropdownButtonFormField<OutputFormat>(
          initialValue: selectedFormat,
          decoration: InputDecoration(
            labelText: t('format'),
            border: const OutlineInputBorder(),
          ),
          items: formats
              .map((format) => DropdownMenuItem(
                    value: format,
                    child: Text(format.extension.toUpperCase()),
                  ))
              .toList(),
          onChanged: (format) {
            if (format != null) {
              _updateSettings(settings.copyWith(format: format));
            }
          },
        ),
        const SizedBox(height: 8),
        Text(t('quality')),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _resolving ? null : _resolve,
          child: _resolving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(t('resolve')),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        if (_resolved case final source?) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${t(_typeKey(source.type))}: ${source.title}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(t('videosCount', count: source.videos.length)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: Text(t('download')),
                    onPressed: () {
                      context
                          .read<DownloadManager>()
                          .addSource(source, settings);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t('addedToQueue'))),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _typeKey(SourceType type) => switch (type) {
        SourceType.video => 'previewVideo',
        SourceType.playlist => 'previewPlaylist',
        SourceType.channel => 'previewChannel',
      };
}
