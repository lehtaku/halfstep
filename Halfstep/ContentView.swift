import SwiftUI

struct ContentView: View {
    let audioGraph: AudioGraph

    var body: some View {
        Text("Halfstep is a work in progress")
        Toggle("Passthrough", isOn: Binding(
            get: { audioGraph.isRunning },
            set: { $0 ? audioGraph.start() : audioGraph.stop() }
        ))
        Picker("Shift: \(Self.label(for: Int(audioGraph.semitones)))", selection: Binding(
            get: { Int(audioGraph.semitones) },
            set: { audioGraph.semitones = Float($0) }
        )) {
            ForEach((-12...12).reversed(), id: \.self) { semitones in
                Text(Self.label(for: semitones)).tag(semitones)
            }
        }
        if let latency = audioGraph.latencyMilliseconds {
            Text("Added latency: \(Int(latency.rounded())) ms")
        }
        if let errorMessage = audioGraph.errorMessage {
            Text(errorMessage)
        }
        Divider()
        Button("Quit Halfstep") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private static func label(for semitones: Int) -> String {
        let sign = semitones > 0 ? "+" : semitones < 0 ? "−" : ""
        let unit = abs(semitones) == 1 ? "semitone" : "semitones"
        return "\(sign)\(abs(semitones)) \(unit)"
    }
}

#Preview {
    ContentView(audioGraph: AudioGraph())
}
