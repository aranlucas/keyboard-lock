// Only exercise the pure calculation. Never create a lock or install an event tap.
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
        precondition(actual == expected, "After \(elapsed) of \(duration)s, expected \(expected), got \(actual)")
    }
}

// Unlocking on sleep clears the deadline, even if time remains.
precondition(KeyboardLock.remainingSeconds(until: nil, at: start) == 0)
