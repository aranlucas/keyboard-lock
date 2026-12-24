# Lock and release

The user picks 30 seconds, 1 minute or 2 minutes and locks the keyboard. It unlocks when the time is up, when they click Unlock, when macOS interrupts the lock, or when access is taken away.

## Sub-features

- A countdown for each duration.
- Release by hand, by time, by interruption and by lost access.
- Only keyboard and media key events are dropped.

## How to get to it (user POV)

Open the app, choose a duration under **Auto-unlock**, and click **Lock Keyboard**.

## Driving it with the preview tool

Preconditions: Launch and Doctor passed. The first command writes a scratch copy of the preview with extra cases, outside the repo:

```sh
mkdir -p "$BUILD/cases" && cp tools/preview/main.swift "$BUILD/cases/main.swift" && cat >> "$BUILD/cases/main.swift" <<'SWIFT'
allowed = true
model.refreshPermission()
model.duration = 120
countdown()
try shot("longest")
model.unlock()
model.unlock()
try shot("unlocked-twice")
model.duration = 30
countdown()
allowed = false
spin(0.5)
try shot("access-lost-while-locked")
var taps: UInt32 = 0
CGGetEventTapList(0, nil, &taps)
var list = [CGEventTapInformation](repeating: CGEventTapInformation(), count: Int(taps))
CGGetEventTapList(taps, &list, &taps)
print("event taps owned by this process: \(list.prefix(Int(taps)).filter { $0.tappingProcess == getpid() }.count)")
SWIFT
```

| User action | Command | Observable result |
| --- | --- | --- |
| Run every state | `"$BUILD/preview" "$EVIDENCE" \| tee "$EVIDENCE/states.txt"` | the eight lines below |
| Try the edge cases | `mkdir -p "$EVIDENCE/cases"; preview cases-preview "$BUILD/cases/main.swift" && "$BUILD/cases-preview" "$EVIDENCE/cases" \| tee "$EVIDENCE/cases.txt" \| tail -4` | `longest: locked=true left=120`; `unlocked-twice` and `access-lost-while-locked` with `locked=false left=0`; `event taps owned by this process: 0` |

The eight states:

- `no-access`, `ready`, `unlocked`, `time-up` and `access-removed`: `locked=false left=0`
- `locked`: `locked=true left=30`; `two-seconds-later`: `left=28` (27 on a slow machine)
- `interrupted`: `locked=false` with the message `macOS interrupted the lock. You can try again.`

`swift test` in SKILL.md covers which events are dropped and the timer rules.

## Gotchas

- `access-removed` and the extra cases keep the message from `interrupted`. In the app, `lock()` clears it.
- `event taps owned by this process: 0` proves the run could not have blocked a key. Any other number: stop and report it.
- Never add `lock()` to a case. With the pretend permission it installs a real event tap.
