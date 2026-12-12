# iPhone installation decision

Prepared December 6, 2026. No Apple developer membership is assumed. No payment or enrollment has been made. Windows can edit this source, but cannot run Xcode or locally compile/sign the iOS app.

| Route | Cost | Requirements / blocker |
| --- | --- | --- |
| Windows personal signing | No paid Apple membership; third-party tool required | GitHub's Mac runner builds the device IPA. Sideloadly on Windows signs/installs it using your free Apple Account. Seven-day renewal and device trust/Developer Mode apply. This route was used successfully for the earlier app installation; version 0.5 background behavior still requires device testing. |
| Free personal iPhone testing | $0 Apple membership fee | Access to a Mac with compatible Xcode, an Apple Account, iPhone trust/Developer Mode and automatic signing. Free provisioning expires after 7 days; rebuild/reinstall periodically. Windows alone cannot provide this Xcode route. |
| TestFlight | Apple Developer Program: US $99 per year (local pricing/tax may differ) | Developer enrollment, signed iOS builds using Mac/Xcode or a suitable cloud Mac service, App Store Connect setup. TestFlight builds expire after 90 days; external testing may require beta review. No signed build or invitation exists yet. |
| Paid cloud Mac/build provider | Provider-dependent, not selected or purchased | Does not remove Apple signing/enrollment requirements for TestFlight. Needs a concrete quote and approval before use. |
| Existing Safari home-screen web app | No Apple membership | Can preview the old workout interface, but is not the native BLE app and does not satisfy the chest strap requirement. |

Recommended first device test on Windows: evaluate the personal-signing route below before buying anything. If you prefer Apple's own development tools, borrow/use a Mac with a free Personal Team. Convenient ongoing TestFlight installation requires the annual Apple membership and a signed build route. A GitHub download does not install directly on an iPhone. Simulator artifacts cannot be installed on an iPhone; the device IPA still requires personal signing.

## Windows route to evaluate first

The `Unsigned iPhone package for personal signing` workflow produces a **device** IPA. Download its artifact from GitHub Actions and extract `HomeGym-unsigned.ipa`. The standard Mac runner is free for this public repository; no paid build service was selected.

Sideloadly's official documentation supports Windows and free Apple Accounts, with seven-day renewal. Install only from its official site and follow its current Windows prerequisites. Connect/unlock/trust the iPhone by USB, choose the IPA, and perform personal signing yourself. Enable Developer Mode and trust your developer profile if prompted. Keep the same account and app identifier when renewing; export history first. No jailbreak is needed for the documented route.

This requires trusting a third-party signing tool with Apple authentication; do not send credentials here or store them in GitHub. Account authentication, current iOS compatibility and BLE operation remain unverified. A packaging success is not an installation success. The Windows computer is needed for installation/renewal, not in the gym during workouts. If authentication fails, stop and assess the exact error before buying a membership or service.

## Build on a Mac

1. Install a compatible Xcode from Apple, launch once and install its iOS components. Install XcodeGen (`brew install xcodegen`) if using Homebrew. No third-party runtime dependencies are used in the app.
2. In the repository's `iOS` directory, run `swift test`, then `xcodegen generate`.
3. Open `HomeGym.xcodeproj`. Under Signing & Capabilities, choose your own Personal Team or developer team. Change the bundle identifier if Xcode says it is unavailable. Do not put signing keys or credentials in GitHub.
4. Connect/unlock/trust the iPhone, enable Developer Mode when prompted, select it as the run destination and press Run. Apple controls any account/device trust prompts.
5. Accept the Bluetooth permission prompt after tapping Scan. Wear/wake the strap and choose it from the list. Test the checklist in VALIDATION.md before relying on recorded results.

The generated project and Info.plist are intentionally ignored; project.yml is their source. For a longer-lived distribution build, app icon assets and App Store Connect metadata also need to be added. This is a development prototype, not a store submission package.

## TV use without a computer in the room

Install the native app once using the chosen route. In the gym, only the iPhone, BLE strap and AirPlay-compatible TV/Apple TV are needed. Join the same Wi-Fi, open Control Center → Screen Mirroring, select TV, turn off Portrait Orientation Lock, return to Home Gym and rotate into landscape. Mirroring shows the whole screen, including controls. The app keeps the screen awake during a running session. Version 0.5 keeps active session accounting and Bluetooth recording enabled when switching apps or locking the phone. It still requires the documented physical background acceptance test; missing HR intervals are reported rather than assumed.

TV aspect ratio may leave borders. Chime volume/routing, network latency and rotation must be checked on the actual equipment. The Apple TV streaming app alone does not establish AirPlay receiver support. No TV purchase is proposed.

## Sources

- Apple free Personal Team limitations (7-day provisioning): https://developer.apple.com/help/account/basics/about-your-developer-account/
- Apple membership annual pricing: https://developer.apple.com/help/account/membership/program-enrollment/
- Xcode development on Mac: https://developer.apple.com/xcode/
- TestFlight 90-day lifetime: https://testflight.apple.com/
- iPhone mirroring instructions: https://support.apple.com/guide/iphone/stream-video-and-audio-from-your-iphone-iphd668e80e6/ios
- Core Bluetooth: https://developer.apple.com/documentation/corebluetooth
- Heart Rate Service packet specification: https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/HRS_v1.0/out/en/index-en.html
- Sideloadly Windows and free-account installation: https://sideloadly.io/
- Sideloadly renewal limits and prerequisites: https://sideloadly.io/faq
- GitHub standard public-repository runner costs: https://docs.github.com/en/actions/concepts/billing-and-usage

These are deployment constraints, not evidence of a successful install. Account eligibility, iPhone/iOS version, strap model and TV model are still unverified.
