# MELODY

Your music. Your mood. Your Melody.

A local-first music player built with Flutter. Windows first, then Android.

## Features

- Import music folders, or single files on desktop, and rescan them
- Tags and embedded cover art
- Library by songs, albums, artists, genres, recently added and recently played
- Search across songs, artists, albums and playlists
- Playback queue, shuffle, repeat, and resume where you left off
- Playlists, liked songs and listening history

Supported formats: MP3, FLAC, M4A, AAC, OGG, Opus and WAV.

Not built yet: YouTube Music, lyrics, equalizer, statistics, tray and media
keys, Android background playback.

## Run

Needs Flutter 3.47 or newer.

```
flutter pub get
flutter run -d windows
```

For Android, connect a device and run `flutter run`.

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

- **No cover art on songs imported earlier:** rescan the folder in Settings.
- **A song shows "file missing":** it was moved or deleted. Put it back and
  rescan, or choose "Remove from library".
- **Android finds no songs:** allow the audio permission for MELODY.
