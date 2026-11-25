# Instagram Clone (Flutter + Supabase)

A full Android Instagram-inspired social app built with Flutter, Riverpod, GoRouter, and Supabase.

## Features

- Email/password auth (register, login, logout, forgot password, persistent sessions)
- Home feed with likes, comments, saves, share
- Stories (upload, viewer, 24h expiry)
- Explore search (users + posts) and media grid
- Create posts (multi-image / video) uploaded to Supabase Storage
- Reels (vertical feed, like, follow, upload)
- Profiles (edit, follow/unfollow, followers/following, posts grid)
- Direct messages with Supabase Realtime
- Notifications (follow, like, comment, message)
- Bottom navigation: Home · Explore · Create · Reels · Profile

## Prerequisites

- Flutter 3.50+ / Dart 3.14+ (on this machine: `C:\Users\Legion\sdk\flutter`)
- Android SDK 36 + Build-Tools 28.0.3+ (on this machine: `C:\Users\Legion\android-sdk`)
- JDK 17
- A [Supabase](https://supabase.com) project

If Windows Application Control blocks Flutter tools (`impellerc`, `gen_snapshot`), add an exclusion for your Flutter SDK folder, or use the working SDK path above.

## Supabase setup

1. Create a Supabase project.
2. Open **SQL Editor** and run the migrations in order:
   - `supabase/migrations/0001_initial_schema.sql`
   - `supabase/migrations/0002_storage_buckets.sql`
   - `supabase/migrations/0003_profile_trigger.sql`
3. In **Project Settings → API**, copy:
   - Project URL
   - `anon` `public` key
4. Paste them into `lib/core/config/supabase_config.dart`:

```dart
static const String _defaultUrl = 'https://YOUR_PROJECT.supabase.co';
static const String _defaultAnonKey = 'YOUR_ANON_KEY';
```

Or pass at build/run time:

```bash
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
```

5. In **Authentication → Providers**, enable Email.
6. (Optional) Disable “Confirm email” while testing locally.

Until credentials are set, the app still launches and shows a setup banner. Auth and data calls require a configured project.

## Run on Android emulator

```bash
flutter pub get
flutter run
```

## Build APK

```bash
flutter pub get
flutter analyze
flutter build apk --debug
```

Debug APK:

`build/app/outputs/flutter-apk/app-debug.apk`

Release APK:

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Project structure

```
lib/
  core/          theme, router, supabase config
  data/          models + repositories (Supabase CRUD)
  features/      auth, home, stories, explore, create, reels, profile, messages, notifications
  shared/        reusable widgets
supabase/migrations/
```

## Demo mode

Without Supabase credentials the app uses a local demo session (SharedPreferences). You can log in with any email/password, create posts/stories, follow users, and chat — data stays on device.

## GitHub + free hosting

Repo: [github.com/sherzod0I/insta_clone](https://github.com/sherzod0I/insta_clone)

**Web demo (GitHub Pages):** after the first successful Actions deploy:

https://sherzod0I.github.io/insta_clone/

In the repo: **Settings → Pages → Source = GitHub Actions**.

**Android APK:** attach `app-debug.apk` under **Releases**, or download from Actions artifacts.

## Notes

- Media buckets: `avatars`, `posts`, `stories`, `reels` (public read, owner write).
- Sessions persist via `supabase_flutter` local storage.
- Native target is Android; web build is for the free GitHub Pages demo.
