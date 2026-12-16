import CoreAudio
import SwiftUI

@MainActor
final class Mixer: ObservableObject {
    @Published var apps: [AudioApp] = []
    @Published var volumes: [String: Float] = [:]   // app id -> 0...1, missing means 100%
    @Published var error: String?
    private var taps: [String: AppTap] = [:]
    private var outputDevice = defaultOutputDevice()
    private var timer: Timer?

    init() {
        refresh()
        // shortcut: polls once a second; switch to Core Audio property listeners if CPU use ever matters.
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func volume(of app: AudioApp) -> Float { volumes[app.id] ?? 1 }

    func setVolume(_ value: Float, for app: AudioApp) {
        volumes[app.id] = value
        if let tap = taps[app.id] { tap.gain = value } else { updateTap(for: app) }
    }

    func refresh() {
        let latest = appsPlayingAudio()
        if latest != apps { apps = latest }

        // Headphones plugged in or output switched: rebuild every tap on the new device.
        let output = defaultOutputDevice()
        if output != outputDevice { outputDevice = output; taps.removeAll() }

        // Drop taps whose processes have all quit, so nothing stays muted.
        let alive = Set(readObjectList(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyProcessObjectList))
        taps = taps.filter { !$0.value.processObjects.isDisjoint(with: alive) }

        for app in apps { updateTap(for: app) }
    }

    /// At 100% the app plays untouched; otherwise it needs a tap covering all of its playing processes.
    private func updateTap(for app: AudioApp) {
        let value = volume(of: app)
        guard value < 1 else { taps[app.id] = nil; return }
        let existing = taps[app.id]
        if let existing, existing.processObjects.isSuperset(of: app.processObjects) { return }
        guard let outputDevice else { return }
        taps[app.id] = nil  // release the old tap before tapping the same processes again
        let processes = Set(app.processObjects).union(existing?.processObjects ?? [])
        do {
            taps[app.id] = try AppTap(processObjects: processes, gain: value, outputDevice: outputDevice)
            error = nil
        } catch {
            self.error = "\(app.name): \(error). Check System Settings > Privacy & Security > Screen & System Audio Recording."
        }
    }
}

struct AppRow: View {
    let app: AudioApp
    @ObservedObject var mixer: Mixer

    var body: some View {
        let volume = Binding(get: { Double(mixer.volume(of: app)) }, set: { mixer.setVolume(Float($0), for: app) })
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                if let icon = app.icon { Image(nsImage: icon).resizable().frame(width: 18, height: 18) }
                Text(app.name).lineLimit(1)
                Spacer()
                Text("\(Int((volume.wrappedValue * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary)
            }
            HStack {
                Button { volume.wrappedValue = volume.wrappedValue == 0 ? 1 : 0 } label: {
                    Image(systemName: volume.wrappedValue == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill").frame(width: 18)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(volume.wrappedValue == 0 ? "Unmute \(app.name)" : "Mute \(app.name)")
                Slider(value: volume, in: 0...1).accessibilityLabel("\(app.name) volume")
            }
        }
    }
}

@main
struct VolumeApp: App {
    @StateObject private var mixer = Mixer()

    var body: some Scene {
        MenuBarExtra("Volume", systemImage: "slider.horizontal.3") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Volume").font(.headline)
                if mixer.apps.isEmpty {
                    Text("No apps are playing sound.").foregroundStyle(.secondary)
                }
                ForEach(mixer.apps) { AppRow(app: $0, mixer: mixer) }
                if let error = mixer.error {
                    Text(error).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                }
                Divider()
                Button("Quit Volume") { NSApplication.shared.terminate(nil) }
            }
            .padding()
            .frame(width: 300)
        }
        .menuBarExtraStyle(.window)
    }
}
