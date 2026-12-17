# WTS Repairs

Flutter app (Android + Web) for ultrasound repair jobs. It uses the same
Supabase project as the inventory app, so accounts and existing repair data
are shared.

## Features

- Repair jobs: who sent it, received date, items (from stock or typed in),
  problem and status.
- Send back: return date, who collected it, notes and money received.
- Money: estimated cost, final cost, money received and who received it.
- Flags: colour + note on a job, from the shared flag library.
- Filters: state, item type, money, date range and flagged-only.
- Search by customer, job number, model or serial.

## Setup

```powershell
flutter pub get
flutter run            # Android / device
flutter build web      # web bundle in build/web
flutter build apk      # Android APK
```

Supabase settings live in `lib/core/config.dart` (URL + publishable anon key,
safe to ship). `.env` holds the service-role key and database password for
maintenance scripts - it is git-ignored.

## Deploy

- Web: `web-dist/` is the committed build and `vercel.json` points Vercel at
  it, so the repo imports with no build settings.
- Android: `build/app/outputs/flutter-apk/app-release.apk`.

After a code change, rebuild the committed web bundle before pushing:

```powershell
flutter build web --release --no-wasm-dry-run
Remove-Item web-dist -Recurse -Force
Copy-Item build\web web-dist -Recurse
Remove-Item web-dist\flutter_service_worker.js -Force
git add -A; git commit -m "Update web build"; git push
```

The shared database schema and RPCs live in the inventory repository
(`wisetech-system`) under `supabase/migrations/`.
