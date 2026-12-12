# Home Gym

## Native iPhone prototype

Version 0.5 adds background Core Bluetooth recording, timestamp-driven workout accounting, restorable in-progress sessions and timestamped HR observation export. See the [architecture audit, limits, build results and required device test](BACKGROUND-TRACKING.md). Device background recording is not verified until the Peloton/locked-phone acceptance test passes.

Version 0.4.1 gives landscape its own compact TV layout: all four exercise rows fit together without scrolling, with names, reps and resistance visible. Heart rate and session metrics sit in a narrower sidebar; separate strength/session controls share the bottom bar. Exercise pictures and full technique cues remain one tap away. Timer separation from version 0.4 is included. See [landscape layout notes](LANDSCAPE-UPDATE.md).

Version 0.4 separates the strength board controls from continuous session tracking. Start the session for Bike/Run/Strength, then explicitly Start strength when ready. Pause strength keeps the session running; switching to Bike/Run pauses strength and requires an explicit resume. See [timer fix notes](TIMER-UPDATE.md).

Version 0.3 adds offline position pictures for every exercise, with enlarged viewing, pinch zoom and pan. See [picture update notes and provenance](PICTURE-UPDATE.md).

Version 0.2 adds a bundled six-week strength program: 36 workouts, 32 reusable exercise records, week/category selection, tappable instructions, a separate warm-up stage, validated JSON import/export and previous-library restore. See [the exact JSON schema and library guide](library/README.md) and [version 0.2 build/test results and package](LIBRARY-UPDATE.md). New workout data can be imported through Files without rebuilding the app.

The native SwiftUI app is in [`iOS/`](iOS/). It uses Apple's Core Bluetooth directly for standard chest straps (180D / 2A37). The original web app below is preserved; installing the website does **not** install the native Bluetooth app.

Read [installation options, costs and blockers](iOS/INSTALLATION.md) before paying for anything. Read [validation and device checklist](iOS/VALIDATION.md) for what is and is not verified.

See [verified build/test results and the unsigned device package](TEST-RESULTS.md). The device package requires personal signing; it is not an already-installed app.

On a Mac with Xcode and XcodeGen: `cd iOS && xcodegen generate`, then open `HomeGym.xcodeproj`, select your signing team and an iPhone, and Run. Core tests: `cd iOS && swift test`. The GitHub workflow compiles an **unsigned simulator app**, not an iPhone installer.

Native features: whiteboard with black Chalkboard SE lettering; 30-minute upper/lower, 60-minute full-body and optional 15-minute core workouts, all with separate four-minute warm-ups; independent continuous session tracking across strength/run/bike; pause/resume; transition chime; adjustable zones/max HR; default zones 95–114 gray, 115–133 blue, 134–158 green, 159–173 orange, 174+ red, max 189; one Zone Point per accumulated minute at 159+; activity MET calorie estimates; local summary/history and Share CSV.

HR samples expire after five seconds. Invalid readings, poor skin contact and disconnected time earn no points. Below-gray HR and missing HR are separate in summaries. Zone/weight settings are frozen per session. Switching activity does not reset either clock. Skipping a block changes only the board. After all blocks, session tracking continues until Finish. Pause strength stops only the board. Pause session stops all tracking. Switching apps or locking the phone keeps an active session running through timestamp-based accounting and background Bluetooth events. Starting a session never starts the strength board. New in-progress sessions restore their clock/board/activity state; old summary-only checkpoints recover into History. HR gaps are never filled with assumed data.

No analytics, remote account, HealthKit access, backend, subscription, or paid build service is configured. History is stored only in the app's iPhone storage; export before uninstalling.

## Original web prototype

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

