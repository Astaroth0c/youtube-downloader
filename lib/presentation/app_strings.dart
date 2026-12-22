library;

abstract final class AppStrings {
  static const _pt = <String, String>{
    'appTitle': 'YouTube Downloader',
    'tabDownload': 'Download',
    'tabQueue': 'Fila',
    'tabSettings': 'Configurações',
    'urlLabel': 'URL do vídeo, playlist ou canal',
    'resolve': 'Resolver',
    'resolving': 'Resolvendo...',
    'previewVideo': 'Vídeo',
    'previewPlaylist': 'Playlist',
    'previewChannel': 'Canal',
    'videosCount': '{n} vídeos',
    'download': 'Baixar',
    'addedToQueue': 'Adicionado à fila.',
    'audioOnly': 'Somente áudio',
    'format': 'Formato',
    'quality': 'Qualidade de vídeo: até 1080p',
    'savePath': 'Pasta de salvamento',
    'savePathDefault': 'Padrão (Downloads)',
    'chooseFolder': 'Escolher pasta',
    'language': 'Idioma',
    'statusPending': 'Pendente',
    'statusResolving': 'Resolvendo',
    'statusDownloading': 'Baixando',
    'statusConverting': 'Convertendo',
    'statusCompleted': 'Concluído',
    'statusFailed': 'Falhou',
    'statusCancelled': 'Cancelado',
    'cancel': 'Cancelar',
    'emptyQueue': 'A fila está vazia.',
    'invalidUrl': 'URL ou ID do YouTube inválido.',
    'noVideos': 'Nenhum vídeo encontrado.',
  };

  static const _en = <String, String>{
    'appTitle': 'YouTube Downloader',
    'tabDownload': 'Download',
    'tabQueue': 'Queue',
    'tabSettings': 'Settings',
    'urlLabel': 'Video, playlist or channel URL',
    'resolve': 'Resolve',
    'resolving': 'Resolving...',
    'previewVideo': 'Video',
    'previewPlaylist': 'Playlist',
    'previewChannel': 'Channel',
    'videosCount': '{n} videos',
    'download': 'Download',
    'addedToQueue': 'Added to the queue.',
    'audioOnly': 'Audio only',
    'format': 'Format',
    'quality': 'Video quality: up to 1080p',
    'savePath': 'Save location',
    'savePathDefault': 'Default (Downloads)',
    'chooseFolder': 'Choose folder',
    'language': 'Language',
    'statusPending': 'Pending',
    'statusResolving': 'Resolving',
    'statusDownloading': 'Downloading',
    'statusConverting': 'Converting',
    'statusCompleted': 'Completed',
    'statusFailed': 'Failed',
    'statusCancelled': 'Cancelled',
    'cancel': 'Cancel',
    'emptyQueue': 'The queue is empty.',
    'invalidUrl': 'Invalid YouTube URL or ID.',
    'noVideos': 'No videos found.',
  };

  static String t(String locale, String key, {int? count}) {
    final strings = locale == 'en' ? _en : _pt;
    var value = strings[key] ?? _pt[key] ?? key;
    if (count != null) {
      value = value.replaceAll('{n}', '$count');
    }
    return value;
  }
}
