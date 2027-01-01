import CoreGraphics
import Foundation
import IOKit.hidsystem
import Testing
@testable import KeyboardLockCore

@MainActor
@Test func remainingSeconds() {
    let start = ContinuousClock.now
    for duration in KeyboardLock.durations {
        let deadline = start + .seconds(duration)
        let cases: [(elapsed: Duration, expected: Int)] = [
            (.zero, duration),
            (.milliseconds(999), duration),
            (.seconds(1), duration - 1),
            (.seconds(duration) - .nanoseconds(1), 1),
            (.seconds(duration), 0),
            (.seconds(duration) + .nanoseconds(1), 0),
            (.seconds(3600), 0),
        ]
        for (elapsed, expected) in cases {
            let actual = KeyboardLock.remainingSeconds(until: deadline, at: start + elapsed)
            #expect(actual == expected, "After \(elapsed) of \(duration)s, expected \(expected), got \(actual)")
        }
    }

    // Unlocking on sleep clears the deadline, even if time remains.
    #expect(KeyboardLock.remainingSeconds(until: nil, at: start) == 0)
}

// Fire unscheduled timers manually. No system permission queries or event taps.
@MainActor
final class FakeAccess {
    var authorized = true
    var active = true
}

enum ReleaseCause: CaseIterable {
    case tapInterrupted, permissionLostOnTick, permissionLostOnRefresh
}

@MainActor
@Test(arguments: ReleaseCause.allCases)
func verifyRelease(_ cause: ReleaseCause) {
    let access = FakeAccess()
    let model = KeyboardLock { access.authorized }
    let timer = model.startCountdown { access.active }
    #expect(timer.isValid && model.isLocked && model.secondsRemaining > 0)

    switch cause {
    case .tapInterrupted:
        access.active = false
        timer.fire()
    case .permissionLostOnTick:
        access.authorized = false
        timer.fire()
    case .permissionLostOnRefresh:
        access.authorized = false
        model.refreshPermission()
    }

    func checkReleased() {
        #expect(!timer.isValid && !model.isLocked && model.secondsRemaining == 0)
        #expect(model.hasPermission == access.authorized)
        #expect((model.message != nil) == (cause == .tapInterrupted))
    }

    checkReleased()
    timer.fire()
    model.refreshPermission()
    model.unlock()
    checkReleased()
}

// The window shows a message in place of the permission instructions.
@MainActor
@Test func losingAccessClearsInterruptionMessage() {
    let access = FakeAccess()
    let model = KeyboardLock { access.authorized }
    model.startCountdown { false }.fire()
    model.refreshPermission()
    #expect(model.message != nil)

    access.authorized = false
    model.refreshPermission()

    #expect(!model.hasPermission)
    #expect(model.message == nil)
}

@MainActor
@Test func countdownExpiresOnTick() {
    let model = KeyboardLock { true }
    let start = ContinuousClock.now - .seconds(model.duration + 1)
    let timer = model.startCountdown(at: start) { true }
    #expect(timer.isValid && model.isLocked && model.secondsRemaining > 0)

    timer.fire()

    #expect(!timer.isValid)
    #expect(!model.isLocked)
    #expect(model.secondsRemaining == 0)
    #expect(model.message == nil)
}

@MainActor
@Test func unlockPressSpanningExpiryDoesNotRestartCountdown() throws {
    let model = KeyboardLock { true }
    let start = ContinuousClock.now - .seconds(model.duration + 1)
    let timer = model.startCountdown(at: start) { true }
    let pressed = model.primaryAction
    try #require(pressed == .unlock)

    timer.fire()
    #expect(model.primaryAction == .lock)
    model.perform(pressed)

    #expect(!model.isLocked && model.secondsRemaining == 0)
    #expect(!timer.isValid)
    #expect(model.message == nil)
}

@MainActor
@Test func unlockPressDuringCountdownReleasesImmediately() throws {
    let model = KeyboardLock { true }
    let timer = model.startCountdown { true }
    let pressed = model.primaryAction
    try #require(pressed == .unlock)

    model.perform(pressed)

    #expect(!timer.isValid && !model.isLocked && model.secondsRemaining == 0)
    #expect(model.primaryAction == .lock)
}

@Test func keyFilter() throws {
    let systemDefined = try #require(CGEventType(rawValue: UInt32(NX_SYSDEFINED)))
    let mediaKey = Int16(NX_SUBTYPE_AUX_CONTROL_BUTTONS)

    #expect(KeyboardLock.shouldDropEvent(.keyDown, subtype: nil))
    #expect(KeyboardLock.shouldDropEvent(.keyUp, subtype: nil))
    #expect(KeyboardLock.shouldDropEvent(.flagsChanged, subtype: nil))
    #expect(KeyboardLock.shouldDropEvent(systemDefined, subtype: mediaKey))
    #expect(!KeyboardLock.shouldDropEvent(systemDefined, subtype: 0))
    #expect(!KeyboardLock.shouldDropEvent(systemDefined, subtype: nil))
    #expect(!KeyboardLock.shouldDropEvent(.leftMouseDown, subtype: mediaKey))
}

@MainActor
@Test func allAppsAccessUsesSameScopeForChecksAndRequests() throws {
    guard #available(macOS 27.3, *) else { return }
    for prompt in [false, true] {
        var evaluated = false
        let granted = KeyboardLock.systemAccess(prompt: prompt) { options in
            evaluated = true
            let values = options as NSDictionary
            #expect(values["AXTrustedCheckOptionTargetBundleIdentifier"] as? String == "*")
            #expect((values["AXTrustedCheckOptionPrompt"] as? Bool ?? false) == prompt)
            return false
        }
        #expect(evaluated)
        #expect(!granted)
    }
}
