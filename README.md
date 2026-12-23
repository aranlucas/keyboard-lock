<img src="Keyboard%20Lock/Assets.xcassets/AppIcon.appiconset/Icon-128.png" width="64" height="64" alt="">

# Keyboard Lock

A native macOS utility that pauses keyboard input while you clean your keys. Your mouse and trackpad stay active.

## Use the app

1. Open **Keyboard Lock** on macOS 14 or later.
2. On first launch, click **Grant Access** and follow the macOS prompt. On macOS 14 through 27.2, the permission is under **System Settings → Privacy & Security → Accessibility**. If macOS asks you to reopen the app, do so.
3. Choose **30 sec**, **1 min**, or **2 min**, then click **Lock Keyboard**.
4. Click **Unlock Keyboard** in the window or menu bar to finish early. The keyboard also unlocks when the countdown ends, when you close the window or quit the app, and when your Mac goes to sleep or switches sessions.

The app discards keyboard events during cleaning and keeps no keystroke history. Handling of media keys depends on which events macOS exposes to the app. Touch ID and the hardware power button remain available.

## Run the tests

On macOS 14 or later with Xcode 16 or later, run `swift test` from the project directory (about 13 seconds on a clean build).
The tests use simulated access and manually fired timers. They never launch the app, request Accessibility access, or install an event tap.
They don't verify the UI, real keyboard input, or the universal build and signature that CI checks separately.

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

Releases go through a release PR that [release-please](https://github.com/googleapis/release-please) maintains:

1. Merge changes into `main` with [Conventional Commit](https://www.conventionalcommits.org/) messages. With squash merges, the PR title becomes the commit message.
2. release-please opens or updates a release PR. That PR bumps `.release-please-manifest.json` and adds the new entries to `CHANGELOG.md`.
3. Merge the release PR. release-please tags the commit and publishes the GitHub release. The workflow then builds a universal app and attaches `Keyboard-Lock-macOS.zip`.

The commit types set the version bump:

- `fix:` bumps the patch version.
- `feat:` bumps the minor version.
- `feat!:`, `fix!:` or a `BREAKING CHANGE:` footer bumps the major version.
- Other types, such as `chore:` and `docs:`, and messages without a type do not open a release PR. They ship with the next release.

The release is public a few minutes before the zip is attached. If the build fails, open the run in **Actions** and choose **Re-run failed jobs**. Builds from GitHub are ad-hoc signed and are not notarized by Apple.
