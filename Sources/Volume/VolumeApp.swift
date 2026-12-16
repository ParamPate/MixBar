import SwiftUI

@main
struct VolumeApp: App {
    var body: some Scene {
        MenuBarExtra("Volume", systemImage: "slider.horizontal.3") {
            VStack(alignment: .leading, spacing: 8) {
                Text("Volume").font(.headline)
                Text("No apps are playing sound.").foregroundStyle(.secondary)
                Divider()
                Button("Quit Volume") { NSApplication.shared.terminate(nil) }
            }
            .padding()
            .frame(width: 280)
        }
        .menuBarExtraStyle(.window)
    }
}
