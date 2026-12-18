import SwiftUI

struct PopoverView: View {
    @Bindable var model: AppModel
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            Picker("Mode", selection: $model.mode) {
                Text("Semitones").tag(ShiftMode.semitones)
                Text("Tunings").tag(ShiftMode.tunings)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            switch model.mode {
            case .semitones: semitones
            case .tunings: tunings
            }
            fineTune
            listenTo
            footer
        }
        .padding(16)
        .frame(width: 300)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.upArrow) {
            model.shift += 1
            return .handled
        }
        .onKeyPress(.downArrow) {
            model.shift -= 1
            return .handled
        }
        .onAppear { model.listen = .shifted }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Halfstep")
                        .font(.system(size: 15, weight: .semibold))
                    Text(model.statusLine)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Halfstep on", isOn: Binding(get: { model.isOn }, set: { model.setOn($0) }))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            if let errorMessage = model.audioGraph.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(.orange)
            }
        }
    }

    private var semitones: some View {
        VStack(spacing: 14) {
            HStack {
                RoundButton(systemImage: "minus", accessibilityLabel: "Down one semitone") { model.shift -= 1 }
                Spacer()
                VStack(spacing: 0) {
                    shiftValue(size: 46)
                    Text(ShiftText.caption(semitones: model.shift))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Shift")
                .accessibilityValue(ShiftText.spoken(semitones: model.shift))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: model.shift += 1
                    case .decrement: model.shift -= 1
                    @unknown default: break
                    }
                }
                Spacer()
                RoundButton(systemImage: "plus", accessibilityLabel: "Up one semitone") { model.shift += 1 }
            }
            HStack(spacing: 6) {
                ForEach(-2...2, id: \.self) { value in
                    QuickPickButton(value: value, isSelected: model.shift == value) { model.shift = value }
                }
            }
        }
    }

    private var tunings: some View {
        VStack(spacing: 10) {
            tuningRow("Song is in", selection: $model.songTuning)
            tuningRow("I’m in", selection: $model.myTuning)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                shiftValue(size: 38)
                Text(ShiftText.caption(semitones: model.shift))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Shift")
            .accessibilityValue(ShiftText.spoken(semitones: model.shift))
        }
    }

    private var fineTune: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Fine tune")
                    .font(.system(size: 13))
                Spacer()
                Button(ShiftText.cents(model.cents)) { model.cents = 0 }
                    .buttonStyle(.plain)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .help("Reset to 0 cents")
            }
            Slider(value: Binding(get: { Double(model.cents) }, set: { model.cents = Int($0.rounded()) }),
                   in: -50...50, step: 1) {
                Text("Fine tune")
            }
            .labelsHidden()
        }
    }

    private var listenTo: some View {
        HStack {
            Text("Listen to")
                .font(.system(size: 13))
            Spacer()
            Picker("Listen to", selection: $model.listen) {
                Text("Original").tag(ListenMode.original)
                Text("Shifted").tag(ListenMode.shifted)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 172)
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Divider()
            HStack {
                Button("Settings…") {
                    NSApp.activate()
                    openSettings()
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .buttonStyle(.plain)
            .font(.system(size: 13))
        }
    }

    private func shiftValue(size: CGFloat) -> some View {
        Text(ShiftText.signed(model.shift))
            .font(.system(size: size, weight: .semibold))
            .monospacedDigit()
            .tracking(-size * 0.02)
            .foregroundStyle(model.isOn ? .primary : .secondary)
    }

    private func tuningRow(_ label: String, selection: Binding<Tuning>) -> some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            Picker(label, selection: selection) {
                ForEach(Tuning.allCases) { tuning in
                    Text(tuning.name).tag(tuning)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity)
        }
    }
}

private struct RoundButton: View {
    let systemImage: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44)
                .background(Color.primary.opacity(0.05), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

private struct QuickPickButton: View {
    let value: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(ShiftText.signed(value))
                .font(.system(size: 13, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(isSelected ? Color.accentColor : Color.primary.opacity(0.05),
                            in: RoundedRectangle(cornerRadius: 8))
                .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ShiftText.spoken(semitones: value))
    }
}

#Preview {
    PopoverView(model: AppModel(defaults: UserDefaults(suiteName: "preview") ?? .standard))
}
