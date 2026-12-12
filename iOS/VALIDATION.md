# Verification status and acceptance checklist

## Status

Version 0.5 background implementation and its current results/limitations are documented in [BACKGROUND-TRACKING.md](../BACKGROUND-TRACKING.md). The installed version 0.4.1 did not support background tracking.

- Native source implementation is supplied. Windows has no installed Swift/Xcode toolchain in this task.
- The macOS GitHub workflow runs actual Swift core tests and an unsigned iOS simulator build when pushed. Its result must be inspected; merely providing a workflow is not a passing check.
- Earlier installation completion was witnessed in Sideloadly, and the user reported live strap HR and successful mirroring. Background HR delivery, phone locking, restoration and Peloton interoperability in version 0.5 still require physical acceptance testing. A simulator cannot verify these.
- No developer account, signed device binary, TestFlight release, paid cloud build account, or App Store submission has been created.

## Automated coverage

`swift test` covers 8/16-bit Heart Rate Measurement parsing, optional-packet truncation, contact flags, zone boundaries, stale sample accounting, cumulative points across activities, MET estimates, board boundary catch-up, CSV escaping and JSON round-trip. An unsigned simulator build checks SwiftUI/CoreBluetooth integration compiles. Core tests do not establish real BLE interoperability or on-screen layout quality.

## Physical iPhone + strap

- Install via the selected signing route. Confirm Bluetooth permission text and accept/deny handling. Deny, then re-enable in Settings and rescan.
- Toggle Bluetooth off/on. Scan with no strap and verify the 15-second timeout message. Scan two straps and select the intended one.
- Wear/wake a standard BLE Heart Rate Service strap (ANT+ alone will not work). Close competing apps if the strap has one connection slot.
- Verify connection, notification subscription and plausible live BPM. Compare with the strap manufacturer's app sequentially, avoiding competing connections.
- Remove strap contact or disconnect: reading clears or expires within five seconds, missing HR grows, Zone Points stop. Reconnect using Scan; session time must stay continuous.
- Cross 158/159 and 173/174 thresholds. Confirm live colors and cumulative points (two separate 30-second periods at 159+ earn one point). Verify settings survive relaunch and are frozen during a session.
- Confirm unknown/unnamed devices, a connection timeout, and unsupported services yield useful status rather than a frozen connection screen.

## Clocks, board, sound, landscape

- Run through at least one real 15-minute boundary; board advances once and chimes. Tap Test chime first with the phone's volume raised.
- Switch Strength → Run → Bike during a session: total time and board remain continuous; activity totals partition active session time.
- Pause for one minute then Resume: neither clock nor metrics include the pause. Skip a board block: elapsed session time must not jump.
- Complete all 45 minutes of the sample board: tracking continues until Finish, with board complete message.
- Rotate on the smallest target iPhone. Verify exercise text scrolls, controls are reachable, numeric fields can be edited and portrait layout remains usable. Test large accessibility text.
- Mirror to the actual TV using Control Center, return to the app and Resume if needed. Verify landscape, margins, readability, chime output, and a full transition. No computer should be in the gym.
- Lock the phone or switch to Peloton: the session must remain running. Finish and inspect actual timestamped background HR observations and coverage, not just elapsed time. Follow the detailed background acceptance test in BACKGROUND-TRACKING.md.

## History and export

- Finish a mixed-activity session. Verify total active time, average/peak HR over covered time, zone totals, missing coverage, Zone Points and labeled estimated kcal.
- Relaunch: history remains. Force-close mid-session and relaunch: recovered session appears once in history and is labeled interrupted, with no closed-app time invented (checkpoint loss can be up to five seconds).
- Prepare CSV → Share → save to Files. Read it in a spreadsheet: one row per session, UTC dates, per-activity/zone seconds, sample coverage, calorie estimate, weight and zone settings.
- Export before uninstalling; local app history is not a cloud backup.

## Intentional prototype limits

Bundled six-week library with validated JSON import/export; no custom graphical library editor, HealthKit integration, live pace/distance or external display-only scene. Background Bluetooth mode and automatic reconnect/restoration are implemented but require physical verification. Calories are fixed-MET gross estimates using user weight; default weight 75 kg is a placeholder to change. Zone Points stay fixed at 159+ even if the colored zone starts are edited. Screen layout, timing accuracy, chime and disconnect behavior remain subject to physical-device acceptance checks.
