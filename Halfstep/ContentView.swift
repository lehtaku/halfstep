import SwiftUI
import Playgrounds

struct ContentView: View {
    var body: some View {
        Text("Halfstep is a work in progress")
        Divider()
        Button("Quit Halfstep") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}

#Preview {
    ContentView()
}

#Playground {
    _ = 1 + 2
}
