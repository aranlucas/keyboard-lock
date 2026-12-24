# Cleaning window

One window shows whether the keyboard is locked, how long is left, and the single action that makes sense now. It must never claim the wrong state, because the user cannot type to find out.

## Sub-features

- A Locked or Unlocked badge, with a matching title and keyboard drawing.
- A duration picker that becomes a countdown while locked.
- One button: **Grant Access**, **Lock Keyboard** or **Unlock Keyboard**.
- A footer for permission hints and interruptions.

## How to get to it (user POV)

Open the app. The window is the whole interface, apart from the menu bar item.

## Driving it with the preview tool

Preconditions: both commands in [lock-and-release.md](lock-and-release.md) have run, so the PNGs exist.

| User action | Command | Observable result |
| --- | --- | --- |
| Check every state was drawn | `ls "$EVIDENCE"/*.png "$EVIDENCE"/cases/longest.png \| wc -l` | `9` |
| Open the app without access | open `no-access.png` | Unlocked badge, **Grant Access**, a permission hint |
| Get ready to clean | open `ready.png` | Unlocked badge, duration picker, **Lock Keyboard** |
| Lock for 30 seconds | open `locked.png` | Locked badge, `0:30`, **Unlock Keyboard**, a lit space bar |
| Lock for the longest time | open `cases/longest.png` | `2:00`, not clipped, full progress bar |
| Get interrupted | open `interrupted.png` | Unlocked badge, the interruption message, **Lock Keyboard** |

## Gotchas

- Look for clipped text, the wrong button, or a badge that disagrees with the printed state.
- The pictures are drawn offscreen in the dark appearance the app always uses. They do not prove clicks, focus or VoiceOver.
