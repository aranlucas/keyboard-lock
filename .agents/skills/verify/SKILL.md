---
name: verify
description: Check a Keyboard Lock change by drawing the real macOS window offscreen in every state and running the lock's countdown without locking the keyboard. Use after changing the lock model, the cleaning window or the build. Skip for docs, release config or CI-only changes.
---

# Verify Keyboard Lock

Keyboard Lock blocks the keyboard of the Mac it runs on, and that Mac is someone's machine.
Don't do any of these unless the user says yes to that exact step:

- click **Lock Keyboard**, or call `lock()` with access granted
- click **Grant Access**, or change anything in System Settings
- open the built app (it takes focus)

Everything below is safe: no window on screen, no event tap, no permission prompt. `tools/preview/main.swift` draws the real window and calls `startCountdown`, which runs the lock's clock without the event tap that blocks keys.

## Launch

Needs macOS 14 or later with Xcode 16 or later. Run from the repo root, in one zsh shell.

```sh
EVIDENCE=${VERIFY_EVIDENCE:-$(mktemp -d)}; BUILD=$(mktemp -d) && : > "$BUILD/.verify-run" || BUILD=
preview() { swiftc -swift-version 6 -o "$BUILD/$1" "Keyboard Lock/KeyboardLock.swift" "Keyboard Lock/CleaningView.swift" "$2"; }
preview preview tools/preview/main.swift; echo "build $?"
```

`build 0` means it is ready. Runs can go side by side: each has its own folders, and nothing listens on a port.

## Doctor

```sh
xcodebuild -version | head -1; sw_vers -productVersion
[ -x "$BUILD/preview" ] && [ -z "$(find "Keyboard Lock" tools/preview -name '*.swift' -newer "$BUILD/preview")" ] && echo "built from this checkout"
grep -nE '\.(lock|requestPermission|openPermissionSettings)\(' tools/preview/main.swift || echo "preview is safe"
pgrep -lx "Keyboard Lock" || echo "app not running"
```

Expect versions that meet the minimum, `built from this checkout`, `preview is safe` and `app not running`. If the preview is not safe, do not run it. If the app is running, it belongs to the user: leave it alone.

## Drive

[features/README.md](features/README.md) lists each feature. Run both for a change to `KeyboardLock.swift`, and `cleaning-window.md` for a change to the view.

Then run the tests and build the app without opening it:

```sh
swift test --scratch-path "$BUILD/tests" > "$EVIDENCE/tests.log" 2>&1; echo "tests $?"
xcodebuild -quiet -project KeyboardLock.xcodeproj -scheme KeyboardLock -configuration Release -destination 'generic/platform=macOS' -derivedDataPath "$BUILD/app" build > "$EVIDENCE/build.log" 2>&1; echo "app $?"
APP="$BUILD/app/Build/Products/Release/Keyboard Lock.app"
codesign --verify --deep --strict "$APP" && lipo -archs "$APP/Contents/MacOS/Keyboard Lock"
```

Expect `tests 0`, `app 0` and `x86_64 arm64`.

## Evidence

`$EVIDENCE` holds the printed states, one PNG per state and both logs. Open the PNGs. A printed state without its picture, or a picture without its state, is half a proof.

## Clean up

```sh
[ -f "${BUILD:?}/.verify-run" ] && rm -rf "$BUILD"
ls "$EVIDENCE" && git status --short
```

Nothing stays running. Keep `$EVIDENCE`. The checkout must show only your own changes.

## Report

Give the printed states, what the PNGs showed, the test and build results, and the evidence path.

Not verified: these need the user's go-ahead, because they act on the real keyboard or on macOS permissions. Say so in the report: button clicks, the menu bar item, real key blocking, media keys, the permission prompt, and unlocking on sleep, session switch, window close or quit.
