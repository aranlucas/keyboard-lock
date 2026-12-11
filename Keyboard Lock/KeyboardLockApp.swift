import AppKit
import SwiftUI

@main
struct KeyboardLockApp: App {
    @State private var keyboardLock = KeyboardLock()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("Keyboard Lock", id: "main") {
            CleaningView(keyboardLock: keyboardLock)
                .preferredColorScheme(.dark)
                .onAppear { keyboardLock.refreshPermission() }
                .onDisappear { keyboardLock.unlock() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    keyboardLock.refreshPermission()
                }
                .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.willSleepNotification)) { _ in
                    keyboardLock.unlock()
                }
                .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidResignActiveNotification)) { _ in
                    keyboardLock.unlock()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }

        MenuBarExtra {
            if keyboardLock.isLocked {
                Button("Unlock Keyboard") { keyboardLock.unlock() }
            }
            Button("Show Keyboard Lock") {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }
            Divider()
            Button("Quit Keyboard Lock") {
                keyboardLock.unlock()
                NSApp.terminate(nil)
            }
        } label: {
            Label("Keyboard Lock", systemImage: keyboardLock.isLocked ? "lock.fill" : "keyboard")
        }
    }
}
