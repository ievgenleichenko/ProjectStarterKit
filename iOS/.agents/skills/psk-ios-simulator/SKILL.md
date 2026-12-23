---
name: psk-ios-simulator
description: "Build, install, launch and drive an iOS app in Simulator. Use for taps, typing, swipes, screenshots, manual UI bug reproduction and verification of changed screens using Xcode MCP device interaction and simctl."
---

# Run the app in Simulator

## Sessions (Xcode MCP)

- Use `DeviceInteractionStartSession` without a workspace. Workspace sessions can fail on `DeviceInteractionSynthesize` with `Session not found`.
- Use a new session title each time. Ended keys cannot be reused.
- Start the session after installation, immediately before interaction. Reinstalling the app or leaving the session idle can invalidate the key.
- Use the exact session key for `DeviceInteractionSynthesize`. If interaction is delegated, pass the key and simulator UDID to the person or agent driving the UI.
- Trust the current hierarchy when `applicationState` reports `NotRun` while the app is visibly running.
- Never hardcode tap coordinates. Find each element by label or identifier in the latest hierarchy and tap its `hitPoint`. Recapture after every step.
- End the session with `DeviceInteractionEndSession` when done, including on failure.

## Build, install, launch

Use the shared app scheme and the same simulator as the build and tests. Run these commands from the Xcode project directory. Set `SCHEME` to the scheme name and `SIM` to the selected simulator UDID.

```bash
xcrun simctl list devices available
xcodebuild -scheme "$SCHEME" -showdestinations
```

Build once for the current code. Reuse the matching Debug build from verification. Use the app target’s `TARGET_BUILD_DIR` and `FULL_PRODUCT_NAME` from the build settings to set `APP` to the full path of its .app bundle.

```bash
xcodebuild -scheme "$SCHEME" -configuration Debug -destination "platform=iOS Simulator,id=$SIM" build
xcodebuild -scheme "$SCHEME" -configuration Debug -destination "platform=iOS Simulator,id=$SIM" -showBuildSettings
```

Read the bundle identifier from the built app. Boot the simulator and wait for it to be ready. Install the build before starting a new interaction session. Skip installation when continuing a session on the same build.

```bash
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")
xcrun simctl bootstatus "$SIM" -b
xcrun simctl install "$SIM" "$APP"
xcrun simctl launch "$SIM" "$BUNDLE_ID"
```

## Drive the flow

1. Capture the current screen. Start from the requested state. Reuse a signed-in test session when it already meets the preconditions. Use authorized test data and credentials. Never assume permission to accept consent, grant access or delete data.
2. Tap the intended control and verify the next screen or state. For repeated labels, scope the match to the visible container. Collapsed rows can still expose descendants in the hierarchy.
3. Focus the field, check for prefilled text, clear it when replacing the value and type. Confirm the displayed value. Use the visible submit button unless testing Return explicitly.
4. Scroll obscured controls into view. Watch for the keyboard, floating buttons and overlays intercepting taps. For a long press or swipe, derive the gesture from the current element frame.
5. Wait for an observable result such as a changed label, a dismissed sheet or a loaded row. For selections that lack an accessibility state or drawings on a canvas, verify the screenshot.
6. Reopen saved records to verify their values. Exercise loading, failure, retry, dismissal and re-entry for changed screens. Keep hardware-dependent checks separate.

## Screenshots and relaunch

Capture a screenshot without an interaction session. Set `SCREENSHOT` to a fresh PNG path. Keep sensitive data out of shared captures.

```bash
xcrun simctl io "$SIM" screenshot "$SCREENSHOT"
```

For restoration checks, terminate and relaunch the app without reinstalling it. Reuse the active device session and refresh the hierarchy.

```bash
xcrun simctl terminate "$SIM" "$BUNDLE_ID"
xcrun simctl launch "$SIM" "$BUNDLE_ID"
```

If the session expires, start a fresh one and recapture the screen before repeating an action. Confirm whether the previous action completed first, especially for writes. If device-interaction tools are unavailable, use simctl for launch and screenshots and run the relevant UI tests. Report any gestures or states that remain unverified.

## Report

Give the scheme, simulator and OS version, starting state, actions, expected and observed results, screenshot paths and remaining device-only checks. For a bug, include the shortest reproducible sequence. End the interaction session and leave unrelated simulators and data alone.
