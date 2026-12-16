import AppKit
import CoreAudio

/// One app that is playing sound. Browsers play through several helper processes, so one app can own many.
struct AudioApp: Identifiable, Equatable {
    let id: String              // bundle ID of the app the user sees
    let name: String
    let icon: NSImage?
    var processObjects: [AudioObjectID]
}

/// Reads a fixed-size Core Audio property, or nil if the object doesn't have it.
func readProperty<T>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector, as: T.Type) -> T? {
    var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var size = UInt32(MemoryLayout<T>.size)
    let value = UnsafeMutablePointer<T>.allocate(capacity: 1)
    defer { value.deallocate() }
    guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, value) == noErr else { return nil }
    return value.pointee
}

func readObjectList(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> [AudioObjectID] {
    var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &ids) == noErr else { return [] }
    return ids
}

// Private but stable libSystem call: maps a helper process (e.g. Safari's WebKit audio process) to the app that launched it.
private let responsiblePID: (@convention(c) (pid_t) -> pid_t)? = {
    guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid") else { return nil }
    return unsafeBitCast(sym, to: (@convention(c) (pid_t) -> pid_t).self)
}()

/// The visible app behind a process ID, following helper processes back to their parent app.
func owningApp(of pid: pid_t) -> NSRunningApplication? {
    let parent = responsiblePID?(pid) ?? pid
    return NSRunningApplication(processIdentifier: parent > 0 ? parent : pid)
        ?? NSRunningApplication(processIdentifier: pid)
}

/// Name of a command-line process that has no app (e.g. `afplay`).
func processName(_ pid: pid_t) -> String? {
    var buffer = [CChar](repeating: 0, count: 256)
    return proc_name(pid, &buffer, UInt32(buffer.count)) > 0 ? String(cString: buffer) : nil
}

/// Every app with at least one process currently sending audio to an output.
func appsPlayingAudio() -> [AudioApp] {
    var apps: [String: AudioApp] = [:]
    let myPID = ProcessInfo.processInfo.processIdentifier
    for process in readObjectList(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyProcessObjectList) {
        guard readProperty(process, kAudioProcessPropertyIsRunningOutput, as: UInt32.self) == 1,
              let pid = readProperty(process, kAudioProcessPropertyPID, as: pid_t.self), pid != myPID else { continue }
        let app = owningApp(of: pid)
        let id = app?.bundleIdentifier ?? "pid.\(pid)"
        let name = app?.localizedName ?? processName(pid) ?? id
        apps[id, default: AudioApp(id: id, name: name, icon: app?.icon, processObjects: [])]
            .processObjects.append(process)
    }
    return apps.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
}
