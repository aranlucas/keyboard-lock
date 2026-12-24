import AppKit
import SwiftUI

// Draws the real window in each state, offscreen, and prints the model behind it.
// Never call `lock()` or press "Lock Keyboard" here: with the pretend permission it would install a real event tap.
// `startCountdown` runs the same clock without one.
var allowed = false
let model = KeyboardLock { allowed }
NSApplication.shared.setActivationPolicy(.prohibited)
let view = NSHostingView(rootView: CleaningView(keyboardLock: model).preferredColorScheme(.dark))
let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 720, height: 492), styleMask: .borderless, backing: .buffered, defer: false)
window.appearance = NSAppearance(named: .darkAqua)
window.contentView = view

@MainActor func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

@MainActor func shot(_ name: String) throws {
    spin(0.3)
    let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: bitmap)
    let file = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("\(name).png")
    try bitmap.representation(using: .png, properties: [:])!.write(to: file)
    print("\(name): locked=\(model.isLocked) left=\(model.secondsRemaining) message=\(model.message ?? "-")")
}

@MainActor func countdown(_ canContinue: @escaping @MainActor () -> Bool = { true }) {
    RunLoop.main.add(model.startCountdown(canContinue: canContinue), forMode: .common)
}

// The clock ticks every 0.2 seconds, later on a busy Mac. Wait for a release before drawing it.
@MainActor func waitForRelease() {
    for _ in 0..<50 where model.isLocked { spin(0.1) }
}

try shot("no-access")
allowed = true
model.refreshPermission()
try shot("ready")

model.duration = 30
countdown()
try shot("locked")
spin(2)
try shot("two-seconds-later")
model.unlock()
try shot("unlocked")

model.duration = 1
countdown()
waitForRelease()
try shot("time-up")

model.duration = 30
countdown { false }
waitForRelease()
try shot("interrupted")

countdown()
allowed = false
waitForRelease()
try shot("access-removed")
