import Foundation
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
