#define MyAppName "YouTube Downloader"
#define MyAppVersion "1.0.0"

[Setup]
AppId={{8F2B1B3A-0C41-4B7E-9A2D-1F3A5C7E9B01}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={autopf}\YouTube Downloader
DefaultGroupName=YouTube Downloader
OutputDir=..\dist
OutputBaseFilename=YouTubeDownloader-Setup
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\ffmpeg\windows\ffmpeg.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\assets\deno\windows\deno.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\YouTube Downloader"; Filename: "{app}\youtube_downloader.exe"
