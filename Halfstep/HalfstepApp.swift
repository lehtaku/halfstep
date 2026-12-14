import SwiftUI

@main struct HalfstepApp: App {
    @State private var audioGraph = AudioGraph()

    var body: some Scene {
        MenuBarExtra("Halfstep", systemImage: "wrench.and.screwdriver") {
            ContentView(audioGraph: audioGraph)
        }
    }
}
