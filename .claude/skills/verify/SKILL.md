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

Everything below is safe: no window on screen, no event tap, no permission prompt.

## Launch

Needs macOS 14 or later with Xcode 16 or later. Run from the repo root.

```sh
OUT=$(mktemp -d)
swiftc -swift-version 6 -o "$OUT/preview" "Keyboard Lock/KeyboardLock.swift" "Keyboard Lock/CleaningView.swift" tools/preview/main.swift
```

## Drive

```sh
"$OUT/preview" "$OUT"
```

It prints one line per state and writes a PNG with the same name. Expect:

- `ready`, `unlocked`, `time-up` and `access-removed`: `locked=false left=0`
- `locked`: `left=30`; `two-seconds-later`: `left=28` (27 on a slow machine)
- `interrupted`: `locked=false` with the message `macOS interrupted the lock. You can try again.`

Open `no-access.png`, `ready.png`, `locked.png` and `interrupted.png`. `access-removed` keeps the message from the state before it. Look for clipped text, the wrong button, or a badge that disagrees with the printed state.

Then try to break what you changed. Edit `tools/preview/main.swift`, rebuild, and don't commit the edit:

- the longest duration (120), to see the time text fit
- a second `countdown()` straight after the first
- `unlock()` twice in a row

Build the app as well, without opening it:

```sh
xcodebuild -quiet -project KeyboardLock.xcodeproj -scheme KeyboardLock -configuration Release -destination 'generic/platform=macOS' -derivedDataPath "$OUT/build" build
codesign --verify --strict "$OUT/build/Build/Products/Release/Keyboard Lock.app" && lipo -archs "$OUT/build/Build/Products/Release/Keyboard Lock.app/Contents/MacOS/Keyboard Lock"
```

Expect `x86_64 arm64`. `swift test` covers event filtering and the timer rules.

## Clean up

Nothing stays running. Remove the output:

```sh
rm -rf "${OUT:?}"
```

## Report

Give the printed states, what the PNGs showed, and the build result.
Say that these were not checked, because they need the user's go-ahead: button clicks, the menu bar item, real key blocking, media keys, the permission prompt, and unlocking on sleep or quit.
