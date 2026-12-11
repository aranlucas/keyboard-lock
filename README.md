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

Every merge to `main` publishes a release. The **Release Keyboard Lock** workflow uses ReleaseMe to choose the next version from [Conventional Commit](https://www.conventionalcommits.org/) messages since the last release:

- `feat:` bumps the minor version.
- `fix:` bumps the patch version.
- `feat!:`, `fix!:` or a `BREAKING CHANGE:` footer bumps the major version.
- Any other message still releases a patch version. These releases have empty notes.

With squash merges, the PR title becomes the commit message, so give the PR a conventional title when the bump matters. The workflow builds a universal app, creates a draft release with ReleaseMe, uploads `Keyboard-Lock-macOS.zip`, then publishes the release. If the run fails, it deletes the draft. To retry, run the workflow on `main` from **Actions**. Builds from GitHub are ad-hoc signed and are not notarized by Apple.
