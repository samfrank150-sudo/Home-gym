# Home Gym

A buildless, landscape-first workout PWA for iPhone and TV screen mirroring.

## Publish
In Settings → Pages, choose **Deploy from a branch**, **main**, **/ (root)**, then Save.
Expected URL: https://samfrank150-sudo.github.io/Home-gym/

Open in Safari → Share → Add to Home Screen. Turn off Portrait Orientation Lock and rotate the phone. iOS may ignore the manifest orientation preference; manual rotation is supported. TV mirroring is controlled by iOS.

## Features
Editable workouts, rounds, work/rest intervals, pause/resume, previous/next, audio cues, best-effort screen wake lock, local saving, JSON backup import/export, and offline caching after a successful online visit. No account, analytics, external dependencies, or build step.

Starter routines are examples and can be replaced in Edit workouts.
Data is browser-local and does not sync. Export backups before clearing browser data.

Timer uses an absolute deadline and catches up when the app returns to the foreground. Background audio and background execution depend on iOS. Keep the app visible during workouts.

## Develop
Serve this directory over localhost (e.g. python -m http.server 8000). Service workers require HTTPS or localhost.
Bump the cache version in sw.js when changing cached files. Close and reopen the app to activate an updated worker.

