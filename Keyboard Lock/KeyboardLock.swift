import AppKit
@preconcurrency import ApplicationServices
import Carbon
import IOKit.hidsystem
import Observation

@MainActor
@Observable
final class KeyboardLock {
    static let durations = [30, 60, 120]

    var duration = 60
    // Stored rather than derived from `secondsRemaining`, so views and menu items that
    // only care whether the keyboard is locked aren't invalidated by every countdown tick.
    private(set) var isLocked = false
    private(set) var secondsRemaining = 0
    private(set) var hasPermission: Bool
    private let checkPermission: () -> Bool
    private(set) var requestedPermission = false
    private(set) var message: String?

    @ObservationIgnored private var tap: CFMachPort?
    @ObservationIgnored private var tapSource: CFRunLoopSource?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var deadline: ContinuousClock.Instant?

    // Media keys share a system-defined event type with unrelated system events.
    private static let mediaEventMask: CGEventMask = 1 << NX_SYSDEFINED
    private static let keyEventMask: CGEventMask =
        (1 << CGEventType.keyDown.rawValue) |
        (1 << CGEventType.keyUp.rawValue) |
        (1 << CGEventType.flagsChanged.rawValue)

    // Release CI builds with an older SDK. Resolve the two public 27.3 constants
    // at runtime so those builds can also distinguish selected apps from all apps.
    @available(macOS 27.3, *)
    private static let allAppsTarget: [String: String]? = {
        func constant(_ name: String) -> String? {
            guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
            return symbol.load(as: CFString.self) as String
        }
        guard let key = constant("kAXTrustedCheckOptionTargetBundleIdentifier"),
              let target = constant("kAXTrustedCheckTargetAllApplications") else { return nil }
        return [key: target]
    }()

    static func systemAccess(prompt: Bool, evaluate: (CFDictionary) -> Bool = AXIsProcessTrustedWithOptions) -> Bool {
        if #available(macOS 27.3, *) {
            // Plain AX trust can mean access to just one app. Posting events
            // also doesn't establish that we can filter keys across all apps.
            guard let target = allAppsTarget else { return false }
            var options: [String: Any] = target
            if prompt { options[kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String] = true }
            return evaluate(options as CFDictionary)
        }
        if prompt { _ = CGRequestPostEventAccess() }
        return AXIsProcessTrusted() || CGPreflightPostEventAccess()
    }

    init(checkPermission: @escaping () -> Bool = { KeyboardLock.systemAccess(prompt: false) }) {
        self.checkPermission = checkPermission
        hasPermission = checkPermission()
    }

    enum PrimaryAction: Hashable {
        case unlock, lock, openSettings, requestPermission
    }

    var primaryAction: PrimaryAction {
        if isLocked { return .unlock }
        if hasPermission { return .lock }
        return requestedPermission ? .openSettings : .requestPermission
    }

    func perform(_ action: PrimaryAction) {
        guard action == primaryAction else { return }
        switch action {
        case .unlock: unlock()
        case .lock: lock()
        case .openSettings: openPermissionSettings()
        case .requestPermission: requestPermission()
        }
    }

    func refreshPermission() {
        let allowed = checkPermission()
        if hasPermission != allowed {
            hasPermission = allowed
            // An earlier message would hide the permission instructions.
            message = nil
        }
        if isLocked && !hasPermission {
            unlock()
        }
    }

    func requestPermission() {
        requestedPermission = true
        message = nil
        hasPermission = Self.systemAccess(prompt: true)
    }

    func openPermissionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func lock() {
        guard !isLocked else { return }
        message = nil
        refreshPermission()
        guard hasPermission else {
            requestPermission()
            return
        }
        guard !IsSecureEventInputEnabled() else {
            message = "Finish typing in the secure field, then try again."
            return
        }

        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: Self.keyEventMask | Self.mediaEventMask,
            callback: Self.filterEvent,
            userInfo: nil
        ) else {
            message = "macOS couldn’t start the lock. Check access in System Settings."
            return
        }
        guard let source = CFMachPortCreateRunLoopSource(nil, newTap, 0) else {
            CFMachPortInvalidate(newTap)
            message = "The lock couldn’t start. Try again."
            return
        }

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: newTap, enable: true)
        guard CGEvent.tapIsEnabled(tap: newTap) else {
            CFMachPortInvalidate(newTap)
            message = "macOS couldn’t start the lock. Check access in System Settings."
            return
        }

        tap = newTap
        tapSource = source
        let timer = startCountdown {
            CGEvent.tapIsEnabled(tap: newTap) && !IsSecureEventInputEnabled()
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    func startCountdown(at start: ContinuousClock.Instant = .now, canContinue: @escaping @MainActor () -> Bool) -> Timer {
        deadline = start.advanced(by: .seconds(duration))
        secondsRemaining = duration
        isLocked = true

        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            // The timer is installed only on the main run loop.
            MainActor.assumeIsolated {
                guard let self, self.isLocked else { return }
                self.refreshPermission()
                guard self.isLocked else { return }
                self.updateCountdown(canContinue: canContinue())
            }
        }
        self.timer = timer
        return timer
    }

    func unlock() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let tapSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), tapSource, .commonModes)
        }
        tap = nil
        tapSource = nil
        timer?.invalidate()
        timer = nil
        deadline = nil
        secondsRemaining = 0
        if isLocked { isLocked = false }
    }

    private nonisolated static let filterEvent: CGEventTapCallBack = { _, type, event, _ in
        let subtype = type.rawValue == NX_SYSDEFINED ? NSEvent(cgEvent: event)?.subtype.rawValue : nil
        return KeyboardLock.shouldDropEvent(type, subtype: subtype) ? nil : Unmanaged.passUnretained(event)
    }

    nonisolated static func shouldDropEvent(_ type: CGEventType, subtype: Int16?) -> Bool {
        switch type {
        case .keyDown, .keyUp, .flagsChanged:
            return true
        default:
            guard type.rawValue == NX_SYSDEFINED, let subtype else { return false }
            return subtype == NX_SUBTYPE_AUX_CONTROL_BUTTONS
        }
    }

    private func updateCountdown(canContinue: Bool) {
        guard canContinue else {
            unlock()
            message = "macOS interrupted the lock. You can try again."
            return
        }
        let roundedSeconds = Self.remainingSeconds(until: deadline, at: .now)
        guard roundedSeconds > 0 else {
            unlock()
            return
        }
        if roundedSeconds != secondsRemaining {
            secondsRemaining = roundedSeconds
        }
    }

    static func remainingSeconds(until deadline: ContinuousClock.Instant?, at now: ContinuousClock.Instant) -> Int {
        guard let deadline, deadline > now else { return 0 }
        let remaining = now.duration(to: deadline).components
        return Int(remaining.seconds) + (remaining.attoseconds > 0 ? 1 : 0)
    }
}
