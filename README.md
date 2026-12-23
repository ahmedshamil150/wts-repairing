# WTS Repairs

Flutter app (Android + Web) for ultrasound repair jobs. It uses the same
Supabase project as the inventory app, so accounts and existing repair data
are shared.

## Features

- Repair jobs: who sent it, received date, delivered by, contact, problem,
  accessories, condition on arrival, repair notes, items (type, model,
  serial, quantity, notes) and every status (Received, In Progress,
  Awaiting Parts, Ready, Returned, Cancelled).
- Send back: return date, who collected it, money received, who received
  it, repair notes and return notes.
- Money: estimated cost, final cost, money received and who received it,
  with totals on the Money tab.
- Flags: colour + note on a job from every member, using the shared flag
  library or a custom flag.
- Separate tabs in the app: Overview, Repairs, Money, Flags and More.
- Separate tabs on a job: Overview, Items, Money and Flags; the new/edit
  form has Customer, Problem, Items, Money and Return tabs.
- Every signed-in member (viewer or administrator) can add, edit, send
  back, flag and delete repairs and change every detail of a job.
- Filters: state, exact status, item type, money, date range and
  flagged-only. Search by customer, job number, model, serial or note.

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
flutter build web --release --no-pub --no-wasm-dry-run
Remove-Item web-dist -Recurse -Force
Copy-Item build\web web-dist -Recurse
git add -A; git commit -m "Update web build"; git push
```

The build's `flutter_service_worker.js` is a self-unregistering cleanup
worker. Keep it in `web-dist` so browsers that still have an old Flutter
service worker replace it with this one and load the fresh bundle.
`web/flutter_bootstrap.js` also loads CanvasKit from the bundled
`canvaskit/` folder instead of Google's CDN.

The shared database schema and RPCs live in the inventory repository
(`wisetech-system`) under `supabase/migrations/`.
