# Version 0.4.1 - full block in landscape

The previous layout used a vertically scrolling exercise list inside a landscape phone screen. Titles, guidance and two rows of controls consumed most of its height; mirroring to a larger TV enlarged that same limited viewport.

Landscape now uses a dedicated layout with four equal exercise rows and no exercise-list scrolling. Each row contains its exercise name (up to two lines), prescription and resistance. Compact workout/block headings and countdown remain above the list. Strength controls share the bottom bar with session controls. The narrower sidebar retains live HR/zone, session time, points, labeled calorie estimate and current activity. Longer instructions and position pictures remain in the exercise detail view. Portrait retains its scrolling layout.

The bundled library has exactly four exercises per warm-up and strength block. Imported libraries retain validated four-exercise strength blocks. An unusually large custom warm-up or an accessibility text size beyond the tested configuration may need additional layout work.

The separate session/strength timer fix from version 0.4 is included. No phone installation of the timer or landscape changes has occurred yet.

## Verification

Source: 4752da08bea3616f33e374581cbecefc92ffd43c.

[Native checks](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47701206442) and [device packaging](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47701206383) both passed. All 12 core tests and the complete landscape UI flow passed. The UI test checks that all four rows exist, are tappable, have usable height, and remain inside the window above the control bar for the warm-up and both strength blocks. The same flow verifies exercise pictures/zoom, Bike-first timing, strength pause/resume, activity switches, history and CSV.

Physical mirroring on the user's 55-inch Hisense remains to be checked. Screen Mirroring follows the iPhone aspect ratio; this layout change does not claim a separate TV-resolution display or edge-to-edge picture on every television.

The first strength-block screenshot was visually reviewed: all four exercise names, prescriptions and resistance levels are visible together with the board timer, session metrics and bottom controls. Preview saved as `outputs/HomeGym-landscape-preview.png`.

Device artifact: [unsigned iPhone package](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47701206383/artifacts/16009188358). Downloaded and SHA-256 verified locally: `bd38ab2f0c4ee4c5a713172e3978afa0b5cc6c90018c020821242e822c83cb73`. Installation remains pending.
