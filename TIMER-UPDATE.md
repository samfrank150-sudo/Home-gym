# Version 0.4 — separate session and strength controls

A reported bug let a Bike session start and advance the strength board immediately. Both timers shared the session running flag. The board now has its own explicit started/running state and only accumulates time while strength is running, the selected activity is Strength, and the session is running.

## Using the controls

1. Choose Bike (or Run) and tap **Start session**. Session time, heart rate, zones, points and estimated calories track the selected activity. The strength board stays at its initial warm-up; Next block is disabled.
2. When ready, tap **Start strength** on the whiteboard. This selects Strength and begins its separate four-minute warm-up, followed by the auto-advancing 15-minute blocks.
3. **Pause strength** freezes only the board. The overall session keeps tracking. **Resume strength** continues from the same board position.
4. Switching to Bike or Run pauses the strength board. Selecting Strength alone does not resume it; tap **Resume strength** when ready.
5. **Pause session** pauses all tracking. **Resume session** resumes the session and any strength board that was running when the session was paused. **Finish** saves the whole session.

The whiteboard shows Strength not started / running / paused / complete. Automatic transitions and the existing optional chime only occur while the strength board is running. The chime still depends on the iPhone volume and audio route; sound on the user's equipment has not been newly verified.

## Verification

Source: b52bccfa35897cff158a7df69437b95e154350d3.

- Regression test: a 20-minute bike start cannot advance the board; selecting Strength alone does not start it; explicit start reaches warm-up and block boundaries; pausing strength preserves session time; Run and session-pause intervals cannot advance the board; resume preserves its position.
- Landscape UI regression: start on Bike, verify the initial 04:00 remains across real timer ticks, start strength, pause strength independently, switch to Run, explicitly resume, advance blocks, pause session and export history CSV. Existing exercise picture/zoom checks remain in the same flow.
- [Native checks](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47697140317) and [unsigned iPhone package](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47697140366): passed. All 12 core tests and the complete landscape UI regression passed.
- Physical installation and user testing of this timer fix are pending. No new Bluetooth or TV tests are claimed.

Device package artifact: [download for personal signing](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47697140366/artifacts/16007063805). It must be signed through the existing Sideloadly process; no paid service is required.
