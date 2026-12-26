library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/download_manager.dart';
import '../../domain/models.dart';
import '../app_strings.dart';
import '../settings_controller.dart';

class QueuePage extends StatelessWidget {
  const QueuePage({super.key});

  String _statusKey(DownloadStatus status) => switch (status) {
        DownloadStatus.pending => 'statusPending',
        DownloadStatus.resolving => 'statusResolving',
        DownloadStatus.downloading => 'statusDownloading',
        DownloadStatus.converting => 'statusConverting',
        DownloadStatus.completed => 'statusCompleted',
        DownloadStatus.failed => 'statusFailed',
        DownloadStatus.cancelled => 'statusCancelled',
      };

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<SettingsController>().value.locale;
    String t(String key) => AppStrings.t(locale, key);

    return Consumer<DownloadManager>(
      builder: (context, manager, _) {
        final items = manager.items;
        if (items.isEmpty) {
          return Center(child: Text(t('emptyQueue')));
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final canCancel = item.status == DownloadStatus.pending ||
                item.status == DownloadStatus.resolving ||
                item.status == DownloadStatus.downloading;
            return ListTile(
              title: Text(item.video.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t(_statusKey(item.status))),
                  if (item.status == DownloadStatus.downloading)
                    LinearProgressIndicator(value: item.progress),
                  if (item.status == DownloadStatus.converting)
                    const LinearProgressIndicator(),
                  if (item.errorMessage case final error?)
                    Text(error, style: const TextStyle(color: Colors.red)),
                  if (item.outputPath case final path?)
                    Text(path,
                        style: Theme.of(context).textTheme.bodySmall),
                  if (item.subtitlesEmbedded)
                    Text(t('subtitlesEmbedded'),
                        style: Theme.of(context).textTheme.bodySmall),
                  if (item.subtitlePath case final path?)
                    if (!item.subtitlesEmbedded)
                      Text(path,
                          style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              trailing: canCancel
                  ? IconButton(
                      icon: const Icon(Icons.cancel),
                      tooltip: t('cancel'),
                      onPressed: () => manager.cancel(item.id),
                    )
                  : (item.status == DownloadStatus.failed ||
                          item.status == DownloadStatus.cancelled)
                      ? IconButton(
                          icon: const Icon(Icons.refresh),
                          tooltip: t('retry'),
                          onPressed: () => manager.retry(item.id),
                        )
                      : null,
            );
          },
        );
      },
    );
  }
}
