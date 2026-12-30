<img src="Keyboard%20Lock/Assets.xcassets/AppIcon.appiconset/Icon-128.png" width="64" height="64" alt="">

# Keyboard Lock

A native macOS utility that pauses keyboard input while you clean your keys. Your mouse and trackpad stay active.

![A lock key and a blue microfiber cloth on a white keyboard.](docs/images/cover.jpg)

## Use the app

1. Open **Keyboard Lock** on macOS 14 or later.
2. On first launch, click **Grant Access** and follow the macOS prompt. On macOS 27.3 or later, open **System Settings → Privacy & Security → System & App Protection Override** and select **Keyboard Lock**. Pausing typing everywhere requires access to all apps. This grants broad control of your Mac, so only approve it for a build you trust. On macOS 14 through 27.2, use **Privacy & Security → Accessibility**. If macOS asks you to reopen the app, do so.
3. Choose **30 sec**, **1 min**, or **2 min**, then click **Lock Keyboard**.
4. Click **Unlock Keyboard** in the window or menu bar to finish early. The keyboard also unlocks when the countdown ends, when you close the window or quit the app, and when your Mac goes to sleep or switches sessions.

The app discards keyboard events during cleaning and keeps no keystroke history. Handling of media keys depends on which events macOS exposes to the app. Touch ID and the hardware power button remain available.

## Run the tests

On macOS 14 or later with Xcode 16 or later, run `swift test` from the project directory.
The tests use simulated access and don't verify the UI or real keyboard input.

## Build from source

Open `KeyboardLock.xcodeproj` in Xcode and run the `KeyboardLock` scheme, or build a universal release from the project directory.

```sh
xcodebuild -project KeyboardLock.xcodeproj -scheme KeyboardLock \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build build
open 'build/Build/Products/Release/Keyboard Lock.app'
```

The resulting app is ad-hoc signed for local use.

## Publish a release

Merge changes into `main` with [Conventional Commit](https://www.conventionalcommits.org/) messages (for squash merges, the PR title). `fix:`, `feat:` and breaking changes make [release-please](https://github.com/googleapis/release-please) open or update a release PR; other types ship with the next release. Merge that PR to tag and publish, and the workflow attaches `Keyboard-Lock-macOS.zip`.

The release is public a few minutes before the zip is attached. If the build fails, open the run in **Actions** and choose **Re-run failed jobs**. Builds from GitHub are ad-hoc signed and are not notarized by Apple.
