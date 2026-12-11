<img src="Keyboard%20Lock/Assets.xcassets/AppIcon.appiconset/Icon-128.png" width="64" height="64" alt="">

# Keyboard Lock

A native macOS utility that pauses keyboard input while you clean your keys. Your mouse and trackpad stay active.

## Use the app

1. Open **Keyboard Lock** on macOS 14 or later.
2. On first launch, click **Grant Access** and follow the macOS prompt. On macOS 14 through 27.2, the permission is under **System Settings → Privacy & Security → Accessibility**. If macOS asks you to reopen the app, do so.
3. Choose **30 sec**, **1 min**, or **2 min**, then click **Lock Keyboard**.
4. Click **Unlock Keyboard** in the window or menu bar to finish early. The keyboard also unlocks when the countdown ends, when you close the window or quit the app, and when your Mac goes to sleep or switches sessions.

The app discards keyboard events during cleaning and keeps no keystroke history. Handling of media keys depends on which events macOS exposes to the app. Touch ID and the hardware power button remain available.

## Build from source

Open `KeyboardLock.xcodeproj` in Xcode and run the `KeyboardLock` scheme, or build a universal release from the project directory.

```sh
xcodebuild -project KeyboardLock.xcodeproj -scheme KeyboardLock \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build build
open 'build/Build/Products/Release/Keyboard Lock.app'
```

The project uses SwiftUI and system frameworks. The resulting app is ad-hoc signed for local use.

## Publish a release

From **Actions → Release Keyboard Lock**, run the workflow on `main` and enter a version such as `1.0.0`. The workflow builds a universal app, creates the GitHub release with ReleaseMe, and publishes it after uploading `Keyboard-Lock-macOS.zip`. GitHub builds are ad-hoc signed and ship without Apple notarization.
