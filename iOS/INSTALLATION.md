# iPhone installation decision

Prepared December 6, 2026. No Apple developer membership is assumed. No payment or enrollment has been made. Windows can edit this source, but cannot run Xcode or locally compile/sign the iOS app.

| Route | Cost | Requirements / blocker |
| --- | --- | --- |
| Free personal iPhone testing | $0 Apple membership fee | Access to a Mac with compatible Xcode, an Apple Account, iPhone trust/Developer Mode and automatic signing. Free provisioning expires after 7 days; rebuild/reinstall periodically. Windows alone cannot provide this Xcode route. |
| TestFlight | Apple Developer Program: US $99 per year (local pricing/tax may differ) | Developer enrollment, signed iOS builds using Mac/Xcode or a suitable cloud Mac service, App Store Connect setup. TestFlight builds expire after 90 days; external testing may require beta review. No signed build or invitation exists yet. |
| Paid cloud Mac/build provider | Provider-dependent, not selected or purchased | Does not remove Apple signing/enrollment requirements for TestFlight. Needs a concrete quote and approval before use. |
| Existing Safari home-screen web app | No Apple membership | Can preview the old workout interface, but is not the native BLE app and does not satisfy the chest strap requirement. |

Recommended first device test: borrow/use a Mac if available and use the free Personal Team. If Mac access is impractical and convenient ongoing installation is the priority, decide whether the annual Apple membership and a build route are worth it **after** the unsigned prototype compiles. Do not buy a service on the assumption that a GitHub download will install directly on an iPhone. Simulator artifacts cannot be installed on an iPhone; an unsigned IPA would not solve signing either.

## Build on a Mac

1. Install a compatible Xcode from Apple, launch once and install its iOS components. Install XcodeGen (`brew install xcodegen`) if using Homebrew. No third-party runtime dependencies are used in the app.
2. In the repository's `iOS` directory, run `swift test`, then `xcodegen generate`.
3. Open `HomeGym.xcodeproj`. Under Signing & Capabilities, choose your own Personal Team or developer team. Change the bundle identifier if Xcode says it is unavailable. Do not put signing keys or credentials in GitHub.
4. Connect/unlock/trust the iPhone, enable Developer Mode when prompted, select it as the run destination and press Run. Apple controls any account/device trust prompts.
5. Accept the Bluetooth permission prompt after tapping Scan. Wear/wake the strap and choose it from the list. Test the checklist in VALIDATION.md before relying on recorded results.

The generated project and Info.plist are intentionally ignored; project.yml is their source. For a longer-lived distribution build, app icon assets and App Store Connect metadata also need to be added. This is a development prototype, not a store submission package.

## TV use without a computer in the room

Install the native app once using the chosen route. In the gym, only the iPhone, BLE strap and AirPlay-compatible TV/Apple TV are needed. Join the same Wi-Fi, open Control Center → Screen Mirroring, select TV, turn off Portrait Orientation Lock, return to Home Gym and rotate into landscape. Mirroring shows the whole screen, including controls. The app keeps the screen awake during a running session. Opening Control Center or otherwise leaving active foreground can pause the session: return and Resume. This is deliberate; background tracking is not implemented.

TV aspect ratio may leave borders. Chime volume/routing, network latency and rotation must be checked on the actual equipment. The Apple TV streaming app alone does not establish AirPlay receiver support. No TV purchase is proposed.

## Sources

- Apple free Personal Team limitations (7-day provisioning): https://developer.apple.com/help/account/basics/about-your-developer-account/
- Apple membership annual pricing: https://developer.apple.com/help/account/membership/program-enrollment/
- Xcode development on Mac: https://developer.apple.com/xcode/
- TestFlight 90-day lifetime: https://testflight.apple.com/
- iPhone mirroring instructions: https://support.apple.com/guide/iphone/stream-video-and-audio-from-your-iphone-iphd668e80e6/ios
- Core Bluetooth: https://developer.apple.com/documentation/corebluetooth
- Heart Rate Service packet specification: https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/HRS_v1.0/out/en/index-en.html

These are deployment constraints, not evidence of a successful install. Account eligibility, iPhone/iOS version, strap model and TV model are still unverified.
