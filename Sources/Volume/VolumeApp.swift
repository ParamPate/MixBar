import SwiftUI

@MainActor
final class Mixer: ObservableObject {
    @Published var apps: [AudioApp] = []
    private var timer: Timer?

    init() {
        refresh()
        // shortcut: polls once a second; switch to Core Audio property listeners if CPU use ever matters.
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func refresh() {
        let latest = appsPlayingAudio()
        if latest != apps { apps = latest }
    }
}

@main
struct VolumeApp: App {
    @StateObject private var mixer = Mixer()

    var body: some Scene {
        MenuBarExtra("Volume", systemImage: "slider.horizontal.3") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Volume").font(.headline)
                if mixer.apps.isEmpty {
                    Text("No apps are playing sound.").foregroundStyle(.secondary)
                }
                ForEach(mixer.apps) { app in
                    HStack {
                        if let icon = app.icon { Image(nsImage: icon).resizable().frame(width: 20, height: 20) }
                        Text(app.name)
                    }
                }
                Divider()
                Button("Quit Volume") { NSApplication.shared.terminate(nil) }
            }
            .padding()
            .frame(width: 280)
        }
        .menuBarExtraStyle(.window)
    }
}
