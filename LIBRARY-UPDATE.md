# Version 0.2 — six-week strength library

The library is now bundled in the native app and maintained as JSON, separate from the Swift screens and session-tracking code. No additional purchase or service is required.

## Included

- 24 primary sessions: Upper, Lower, Upper + Core, and Full Body in each of six weeks.
- Six optional lighter Lower + Stability sessions and six optional supplemental Core sessions.
- 32 reusable exercise records, with equipment, muscles, movement category, descriptions, steps, cues, safety considerations and alternatives.
- Upper/Lower: 30 minutes; Full: 60 minutes; supplemental Core: 15 minutes. Every workout has a separate four-minute warm-up, followed by automatically advancing 15-minute circuits.
- Exercise names on the whiteboard open instructions. Resistance uses L/M/H/BW; no absolute weights or individual exercise countdowns are imposed.
- Week/category selection, workout previews, remembered selection, JSON import preview/confirmation, file validation, export and previous-library restore.
- Existing history remains readable; new CSV rows also identify program, week and workout IDs. HR, Bluetooth, zones, continuous activity tracking, estimated calories and the corrected Start button remain in place.

## Files

- [JSON format guide](library/README.md)
- [Exact JSON Schema](library/home-gym-library.schema.json)
- [Valid example](library/library-example.json)
- [Full six-week program](iOS/Resources/foundation-six-weeks.json)

## Verification

The schema and both JSON files passed Draft 2020-12 validation locally. Eleven Swift core tests passed, including complete coverage, all exercise references, invalid import rejection, warm-up/block boundaries and legacy-session decoding. Device and simulator compilation succeeded on source commit `9e65ade3949acc7e99bcb816894879bb4c45d0f1`.

The updated physical-device package is available from [the Mac packaging run](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47675577076/artifacts/15998727843). It still requires signing through Sideloadly. Package availability does not establish installation of version 0.2.

The [final simulator check passed](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47676584015) on commit `2b60ae6c58be2401f76ef54b494c91b08b1c86a7`: 11 core tests plus the native UI flow for opening/scanning exercise instructions, starting a session, changing activity, skipping warm-up into strength block 1, advancing to block 2, pausing, saving, and preparing CSV sharing. The native app and bundled library are identical to the device-package source; only test/documentation/workflow files changed afterward. An earlier UI check relied on a section heading outside the initial viewport; the final check scrolls to and verifies the actual technique text.

Actual use of the new library on the user's iPhone has not yet been verified. Earlier app installation, live BLE heart rate and landscape TV mirroring were reported working by the user before this update. The final test result does not constitute a new real Bluetooth or AirPlay test.

The specific six-week plan is original, using broad movement, stability and recovery principles from the sources linked in the format guide. It is not a diagnosis, a rehabilitation treatment plan, or a program authored or endorsed by those coaches.
