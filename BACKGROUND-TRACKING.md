# Background workout tracking - version 0.5.0

## Architecture audit and verdict

The previous native SwiftUI/Core Bluetooth app could be extended to support the requested workflow, but the installed 0.4.1 implementation did not support it. Its scene-phase handler explicitly paused the session whenever the app became inactive. Its property list lacked `bluetooth-central`, its manager had no restoration identifier, recovery saved only a summary, and HR readings had no durable timestamped observation history. A displayed Bluetooth connection was not proof of recording.

This version keeps the native architecture and adds event-driven background central support. No Apple Watch, HealthKit permission, subscription, paid build service or new paid account is required by these changes. HealthKit workout sessions on newer iOS are another architecture option; they are not necessary to receive the existing standard chest strap through Core Bluetooth. Watch-only `workout-processing`, silent-audio keepalive, location background mode, BGAppRefresh and a continuous background Timer are not used.

## Implementation

- `UIBackgroundModes = [bluetooth-central]` is generated into both device and simulator app property lists. A packaging check reads the compiled app's actual Info.plist.
- `WorkoutTracker` is a serial, Codable state machine. It accounts actual timestamp intervals on every received BLE observation, explicit pause/resume/activity change, background/foreground transition and recovery. The foreground Timer merely updates the display.
- Each 2A37 reading closes the previous reading's interval BEFORE replacing it. Valid HR contributes to average, peak, zone time and accumulated 159+ seconds. A reading expires after five seconds. Invalid packets, bad skin contact and disconnect events clear it immediately. Missing intervals do not earn points.
- Every HR observation has a receipt timestamp, optional BPM and background-receipt flag. Background callbacks save the full current checkpoint atomically before yielding. Raw observations and updated statistics are preserved together; this is not just a display-timer correction.
- Elapsed time, activity time and MET calorie estimates continue from the last accounting timestamp even when there are no callbacks. Returning to the foreground reconciles the remaining interval once, without double-counting. Calories are still activity/weight/time estimates, not measured burn or inferred from HR.
- The separate strength board advances only if explicitly started/resumed in Strength; it retains its independent pause and automatic block boundaries. Background HR events also advance an armed board. With no callbacks, it reconciles on return. Exact-time background chimes are not promised; audio isn't used to keep the process alive or interfere with Peloton.
- A stable Core Bluetooth restoration identifier, restored peripheral delegate/subscription handling, saved selected strap ID and pending reconnect requests support system-initiated restoration. A UIApplication delegate instantiates the shared model/manager during launch, including a Bluetooth background relaunch. The old unconditional scan-on-power-on behavior was replaced with restored/reconnect/explicit-scan routing.
- In-progress recovery persists session, board, activity, running/paused state, accounting anchor and observations. Old summary-only checkpoints migrate into History. Existing summary/history JSON remains readable. Unreadable recovery/history files block starting a replacement session, preserving them for recovery.
- History/checkpoint files use encrypted protection until first user authentication, allowing subsequent locked-screen reads/writes after the phone has been unlocked once following boot.
- Session summaries and history CSV include background time and background HR coverage. Each session can export a separate timestamped HR observation CSV, including invalid/disconnect observations as blank BPM rows.

## Limits that affect the requested assurance

Background central mode provides BLE-event execution, not unlimited CPU time. The app processes each event briefly and checkpoints. iOS can still terminate or throttle an app. State restoration requests relaunch for qualifying Bluetooth events; it does not guarantee recovery in every circumstance, particularly after the user force-quits the app. After a reboot, protected files require the first unlock. Use Pause/Finish to stop a session rather than force-quitting it.

The standard Heart Rate Measurement packet does not contain an absolute measurement timestamp or a replayable history. Observations therefore record receipt times, not fabricated hardware timestamps. Lost/delayed intervals cannot be reconstructed reliably from a final BPM; gaps are reported. A strap that permits only one app/connection may drop Home Gym when Peloton connects. This software cannot override that strap limit. Peloton should use a second supported strap channel or avoid taking Home Gym's connection during the acceptance test.

Screen Mirroring mirrors the foreground app; opening Peloton changes what the TV displays. Background tracking does not create a separate persistent TV whiteboard.

## Verification

Latest code: `02be6de33df1edac0f15608f7af22b41b118f887`.

- [Native checks](https://github.com/samfrank150-sudo/Home-gym/actions/runs/49024146763): passed; 20 core tests, compiled capability check and the full leave/return UI regression succeeded.
- [Unsigned iPhone package](https://github.com/samfrank150-sudo/Home-gym/actions/runs/49024146934): passed, including verification of bluetooth-central in the compiled device app.
- Core regressions cover alternating background HR zones with no foreground ticks, multiple accumulated points, disconnect/poor contact, long stale gaps, exact activity splits and pause exclusion, checkpoint restoration of active and paused sessions, board catch-up, old history and raw CSV, duplicate/out-of-order accounting.
- UI regression backgrounds the app using Home, returns after six seconds, confirms the session stayed running with the full elapsed interval and an unstarted strength board still waiting, then exercises the existing landscape, picture, strength-control, history and CSV flows.
- Simulator tests cannot validate physical Bluetooth notifications, iPhone lock behavior, connection sharing with Peloton, state-restoration relaunch or file protection on real passcode hardware. These are NOT claimed as tested.

## Required physical acceptance test

1. Install over the existing app (do not uninstall). Unlock after any reboot. Connect the worn chest strap in Home Gym and start a Bike session. Note the start time and live HR.
2. Open Peloton for at least 10 minutes while actually exercising. Do not let Peloton take a single-connection strap away from Home Gym. Return and verify the entire elapsed duration, sensible estimated calories and continuous HR coverage. Zone Points should match accumulated measured seconds at 159+, not total workout minutes.
3. Repeat with the phone locked for at least 10 minutes. Return, finish/save, open the summary and check background HR coverage and sample count. Export HR samples CSV and inspect timestamps across the complete away/locked interval; a continuing timer alone is NOT a pass.
4. Deliberately disconnect/wake/reconnect the strap. Confirm time/calories continue, HR missing time increases, points stop during the gap and valid samples resume. Test explicit Pause while backgrounding; paused time must not count.
5. Test system restoration separately using development tooling (not a user force-quit). Verify no duplicate session, restored board/activity/pause state and honestly reported data gaps.

Pass criteria: time/estimates cover all unpaused time, background samples actually exist throughout the observed interval, measured HR coverage is consistent with strap transmission, points agree with the sample timeline and summary totals, and no stale reading fills a dropout.

## Apple sources

- [Core Bluetooth background processing and preservation/restoration](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/CoreBluetoothBackgroundProcessingForIOSApps/PerformingTasksWhileYourAppIsInTheBackground.html)
- [TN3115: Bluetooth restoration relaunch rules](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules)
- [Encrypted file protection after first unlock](https://developer.apple.com/documentation/Foundation/FileProtectionType/completeUntilFirstUserAuthentication)
- [iOS workout APIs and their platform differences](https://developer.apple.com/videos/play/wwdc2025/322/)

Prior full run (8ca6455) passed all 20 core tests, compiled capability verification and the complete Home/background/return UI regression. The final source also reconciles initial foreground presentation on recovery. The final 02be6de runs also passed.

Final device artifact: [unsigned iPhone package](https://github.com/samfrank150-sudo/Home-gym/actions/runs/49024146934/artifacts/16638311195). Downloaded and SHA-256 verified locally: `f5fa734788f5bc0434ed7ad6126e436c759cea72f57bbdbcad49516554a84c21`. Local install file: `outputs/HomeGym-background-update/HomeGym-unsigned.ipa`. Installation and physical background testing remain pending.
