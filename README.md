# MELODY

Your music. Your mood. Your Melody.

A local-first music player built with Flutter. Windows first, then Android.

## Features

- Import music folders, or single files on desktop, and rescan them
- Tags and embedded cover art
- Library by songs, albums, artists, genres, recently added and recently played
- Search across songs, artists, albums and playlists
- Playback queue, shuffle, repeat, and resume where you left off
- Playlists, liked songs, albums and artists, and listening history
- YouTube search for songs, artists and playlists, opened in YouTube Music

Supported formats: MP3, FLAC, M4A, AAC, OGG, Opus and WAV.

Not built yet: lyrics, equalizer, statistics, tray and media
keys, Android background playback.

## Run

Needs Flutter 3.47 or newer.

```
flutter pub get
flutter run -d windows
```

For Android, connect a device and run `flutter run`.

## YouTube search

MELODY uses the official YouTube Data API and needs your own key.

1. Create a project at https://console.cloud.google.com
2. Enable "YouTube Data API v3".
3. Under Credentials, create an API key and restrict it to that API.
4. Paste it in MELODY under Settings, YouTube.

The key is kept in the OS credential store. Never commit it.

Limits: 100 searches a day by default. There are no album pages, because the
API has no album data. Results open outside MELODY.

## Test

```
flutter analyze
flutter test
```

After changing database tables:

```
dart run build_runner build
```

## Layout

```
lib/
  app/        theme, router, shell
  core/       shared widgets and helpers
  data/       Drift database
  features/   one folder per feature (domain, data, application, presentation)
```

## Troubleshooting

- **Windows build fails on `atlstr.h`:** in the Visual Studio Installer, add
  "C++ ATL" under Individual components.
- **No cover art on songs imported earlier:** rescan the folder in Settings.
- **A song shows "file missing":** it was moved or deleted. Put it back and
  rescan, or choose "Remove from library".
- **Android finds no songs:** allow the audio permission for MELODY.
