import SwiftUI

struct ContentView: View {
    let audioGraph: AudioGraph

    var body: some View {
        Text("Halfstep is a work in progress")
        Toggle("Passthrough", isOn: Binding(
            get: { audioGraph.isRunning },
            set: { $0 ? audioGraph.start() : audioGraph.stop() }
        ))
        if let errorMessage = audioGraph.errorMessage {
            Text(errorMessage)
        }
        Divider()
        Button("Quit Halfstep") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}

#Preview {
    ContentView(audioGraph: AudioGraph())
}
