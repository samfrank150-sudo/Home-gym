# Verified prototype results — December 6, 2026

The native app source is on `codex/native-iphone-prototype` in `samfrank150-sudo/Home-gym`. The original web app on main is unchanged. GitHub's connector refused draft PR creation (403), so no pull request was created.

## Native app checks

Verified in [Mac runner build and simulator test](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47667761689), source commit `dccde30d3840f458083c39434bf0fcb68d7f68e6`:

- Six Swift core tests passed, zero failures.
- Unsigned native iOS simulator app compiled successfully.
- One XCTest UI test passed, zero failures: landscape launch, Start, switch Strength to Run without stopping, Next block, Pause, Finish/save, History, prepare CSV and show Share CSV.
- Simulator screenshots and the test result bundle are available in that run's artifacts. These are automated simulator captures, not real iPhone/TV photos, and have not been visually reviewed by the author.

## Device package

Verified in [unsigned iPhone packaging run](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47668216868), source commit `701fcced9aa1873eb78334a9d32f01658cba08f0` (native app source unchanged from the simulator test):

- Release app compiled for the physical iPhone SDK.
- `HomeGym-unsigned.ipa` packaged and ZIP integrity check passed.
- Download artifact: [HomeGym unsigned iPhone IPA](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47668216868/artifacts/15995398671). GitHub sign-in may be needed. The artifact expires December 13, 2026; rerun the workflow to regenerate it.
- The artifact includes a SHA256 file for the IPA. It contains no Apple signing credentials.

**This package is unsigned.** It must be personally signed before installation; downloading or building it does not verify installation. See [Windows signing and other installation routes](iOS/INSTALLATION.md). The user can borrow a Mac but prefers to avoid that inconvenience, so evaluate Windows signing first and keep Mac/Xcode as the fallback.

## Still unverified

Physical iPhone signing/installation, Bluetooth permissions on the user's phone, real chest strap measurements/disconnect behavior, actual TV AirPlay layout, chime routing and calorie accuracy. No Apple membership or paid service has been purchased. Full physical acceptance steps are in [VALIDATION.md](iOS/VALIDATION.md).
