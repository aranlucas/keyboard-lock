import SwiftUI

struct CleaningView: View {
    @Bindable var keyboardLock: KeyboardLock

    private var isLocked: Bool { keyboardLock.isLocked }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Spacer(minLength: 24)
            HStack(alignment: .center, spacing: 30) {
                controls
                    .frame(width: 254, alignment: .leading)
                KeyboardIllustration(isLocked: isLocked)
            }
            Spacer(minLength: 24)
            footer
        }
        .padding(.horizontal, 36)
        .padding(.top, 51)
        .padding(.bottom, 24)
        .frame(width: 720, height: 492)
        .foregroundStyle(Palette.ink)
        .background {
            Palette.canvas
                .overlay(alignment: .topTrailing) {
                    RadialGradient(
                        colors: [Palette.accent.opacity(0.07), .clear],
                        center: .topTrailing,
                        startRadius: 0,
                        endRadius: 390
                    )
                }
                .ignoresSafeArea()
        }
    }

    private var permissionHint: String {
        if #available(macOS 27.3, *) {
            return keyboardLock.requestedPermission
                ? "Choose All Apps for Keyboard Lock in System & App Protection Override."
                : "Pausing typing across your Mac requires access to all apps."
        }
        return keyboardLock.requestedPermission
            ? "Allow Keyboard Lock in System Settings, then return here."
            : "macOS requires permission to pause typing across apps."
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "keyboard")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.accent)
                .frame(width: 34, height: 34)
                .background(Palette.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 9))
                .accessibilityHidden(true)

            Text("Keyboard Lock")
                .font(.system(size: 15, weight: .semibold))

            Spacer()

            Label {
                Text(isLocked ? "Locked" : "Unlocked")
                    .font(.system(size: 12, weight: .medium))
            } icon: {
                Circle()
                    .fill(isLocked ? Palette.accent : Palette.secondary)
                    .frame(width: 6, height: 6)
            }
            .foregroundStyle(isLocked ? Palette.accent : Palette.secondary)
            .padding(.horizontal, 11)
            .frame(height: 27)
            .background {
                Capsule().strokeBorder(Palette.border, lineWidth: 1)
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(isLocked ? "Keyboard\nlocked." : "Clean your\nkeyboard.")
                .font(.system(size: 46, weight: .semibold))
                .tracking(-2.8)
                .lineSpacing(-4)
                .fixedSize(horizontal: true, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text(isLocked ? "Wipe the keys, then click Unlock when you’re done." : "Pause typing while you give your keys a wipe.")
                .font(.system(size: 14))
                .foregroundStyle(Palette.secondary)
                .lineSpacing(3)
                .frame(height: 42, alignment: .topLeading)
                .padding(.top, 9)

            Group {
                if isLocked {
                    CountdownView(keyboardLock: keyboardLock)
                } else {
                    durationPicker
                }
            }
            .frame(height: 51, alignment: .topLeading)
            .padding(.top, 15)
            .padding(.bottom, 13)

            let action = keyboardLock.primaryAction
            Button {
                keyboardLock.perform(action)
            } label: {
                HStack {
                    Text(action.title)
                    Spacer()
                    Image(systemName: action.icon)
                        .accessibilityHidden(true)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            // Cancel an in-flight Unlock press if the countdown ends before mouse-up.
            .id(action)
        }
    }

    private var durationPicker: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Auto-unlock")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.secondary)
                .accessibilityHidden(true)

            Picker("Auto-unlock", selection: $keyboardLock.duration) {
                ForEach(KeyboardLock.durations, id: \.self) { duration in
                    Text(duration < 60 ? "\(duration) sec" : "\(duration / 60) min")
                        .tag(duration)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.regular)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Rectangle()
                .fill(Palette.border)
                .frame(height: 1)
                .accessibilityHidden(true)

            Group {
                if let message = keyboardLock.message {
                    Label(message, systemImage: "info.circle")
                } else if !keyboardLock.hasPermission {
                    Label(permissionHint, systemImage: "hand.raised")
                } else {
                    Label("Your mouse and trackpad stay active.", systemImage: "cursorarrow")
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.secondary)
        }
    }
}

private extension KeyboardLock.PrimaryAction {
    var title: String {
        switch self {
        case .unlock: "Unlock Keyboard"
        case .lock: "Lock Keyboard"
        case .openSettings: "Open System Settings"
        case .requestPermission: "Grant Access"
        }
    }

    var icon: String {
        switch self {
        case .unlock: "lock.open"
        case .lock: "lock"
        case .openSettings, .requestPermission: "arrow.up.right"
        }
    }
}

// Its own view so the per-second countdown reads `secondsRemaining` here, invalidating
// only this subtree instead of the whole window and keyboard illustration.
private struct CountdownView: View {
    let keyboardLock: KeyboardLock

    var body: some View {
        let seconds = keyboardLock.secondsRemaining
        let time = String(format: "%d:%02d", seconds / 60, seconds % 60)

        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Auto-unlock in")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.secondary)
                Spacer()
                Text(time)
                    .font(.system(size: 17, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Palette.accent)
                    .accessibilityLabel("\(seconds) seconds")
            }
            ProgressView(value: Double(seconds), total: Double(keyboardLock.duration))
                .progressViewStyle(.linear)
                .tint(Palette.accent)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Palette.canvas)
            .padding(.horizontal, 15)
            .frame(height: 44)
            .background(
                Palette.accent.opacity(configuration.isPressed ? 0.8 : 1),
                in: RoundedRectangle(cornerRadius: 9)
            )
    }
}

private struct KeyboardIllustration: View {
    let isLocked: Bool

    private static let rows: [[Key]] = [
        [.init("esc", 1.3), .init("F1"), .init("F2"), .init("F3"), .init("F4"), .init("F5"), .init("F6"), .init("F7"), .init("F8"), .init("F9"), .init("F10"), .init("F11"), .init("F12")],
        [.init("~"), .init("1"), .init("2"), .init("3"), .init("4"), .init("5"), .init("6"), .init("7"), .init("8"), .init("9"), .init("0"), .init("−"), .init("+"), .init("⌫", 1.6)],
        [.init("⇥", 1.5), .init("Q"), .init("W"), .init("E"), .init("R"), .init("T"), .init("Y"), .init("U"), .init("I"), .init("O"), .init("P"), .init("["), .init("]"), .init("\\")],
        [.init("⇪", 1.8), .init("A"), .init("S"), .init("D"), .init("F"), .init("G"), .init("H"), .init("J"), .init("K"), .init("L"), .init(";"), .init("'"), .init("↵", 1.9)],
        [.init("⇧", 2.2), .init("Z"), .init("X"), .init("C"), .init("V"), .init("B"), .init("N"), .init("M"), .init(","), .init("."), .init("/"), .init("⇧", 2.2)],
        [.init("fn"), .init("⌃"), .init("⌥"), .init("⌘", 1.4), .init("space", 5.7), .init("⌘", 1.4), .init("⌥"), .init("◀"), .init("▲"), .init("▶")]
    ]

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 17)
                .fill(Palette.panel)

            RadialGradient(
                colors: [Palette.accent.opacity(isLocked ? 0.18 : 0.09), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 185
            )
            .clipShape(RoundedRectangle(cornerRadius: 17))

            dotGrid
                .padding(16)

            keyboard
                .rotationEffect(.degrees(-7))
                .shadow(color: .black.opacity(0.48), radius: 16, x: 0, y: 14)

            Image(systemName: "sparkle")
                .font(.system(size: 21, weight: .light))
                .foregroundStyle(Palette.accent)
                .position(x: 322, y: 44)

            Image(systemName: "sparkle")
                .font(.system(size: 12, weight: .light))
                .foregroundStyle(Palette.accent.opacity(0.6))
                .position(x: 41, y: 195)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 17)
                .strokeBorder(Palette.border, lineWidth: 1)
        }
        .frame(width: 364, height: 248)
        .accessibilityHidden(true)
    }

    private var dotGrid: some View {
        Canvas { context, size in
            var dots = Path()
            for x in stride(from: 6.0, to: size.width, by: 12.0) {
                for y in stride(from: 6.0, to: size.height, by: 12.0) {
                    dots.addEllipse(in: CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            context.fill(dots, with: .color(Palette.secondary.opacity(0.22)))
        }
    }

    private var keyboard: some View {
        VStack(spacing: 4) {
            ForEach(Self.rows.indices, id: \.self) { index in
                let row = Self.rows[index]
                let unit = (270 - CGFloat(row.count - 1) * 4) / row.reduce(0) { $0 + $1.units }

                HStack(spacing: 4) {
                    ForEach(row.indices, id: \.self) { index in
                        keycap(row[index], width: unit * row[index].units)
                    }
                }
            }
        }
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(Palette.deck.gradient.shadow(.inner(color: .black.opacity(0.65), radius: 3, x: 0, y: -2)))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Palette.rim, lineWidth: 1)
        }
    }

    private func keycap(_ key: Key, width: CGFloat) -> some View {
        let isSpace = key.label == "space"
        let fill = isSpace ? (isLocked ? Palette.accent : Palette.spacebar) : Palette.keycap

        return ZStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(fill.gradient.shadow(.inner(color: .black.opacity(0.40), radius: 1, x: 0, y: -1)))
            if isSpace {
                Image(systemName: isLocked ? "lock.fill" : "space")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(isLocked ? Palette.canvas : Palette.accent)
            } else {
                Text(key.label)
                    .font(.system(size: 6.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(Palette.secondary)
            }
        }
        .frame(width: width, height: 19)
    }

    private struct Key {
        let label: String
        let units: CGFloat

        init(_ label: String, _ units: CGFloat = 1) {
            self.label = label
            self.units = units
        }
    }
}

private enum Palette {
    static let canvas = Color(rgb: 0x171C18)
    static let ink = Color(rgb: 0xF4F6EE)
    static let secondary = Color(rgb: 0xB0BDB0)
    static let accent = Color(rgb: 0xD6F876)
    static let panel = Color(rgb: 0x202721)
    static let border = Color(rgb: 0x384239)
    static let deck = Color(rgb: 0x343E35)
    static let rim = Color(rgb: 0x59675A)
    static let keycap = Color(rgb: 0x232D25)
    static let spacebar = Color(rgb: 0x404F31)
}

private extension Color {
    init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 255) / 255,
            green: Double((rgb >> 8) & 255) / 255,
            blue: Double(rgb & 255) / 255
        )
    }
}
