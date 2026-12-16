import CoreAudio
import Foundation

struct CoreAudioError: Error, CustomStringConvertible {
    let step: String, status: OSStatus
    var description: String { "\(step) failed (\(status))" }
}

private func check(_ status: OSStatus, _ step: String) throws {
    if status != noErr { throw CoreAudioError(step: step, status: status) }
}

/// Copies tapped audio to the output, scaled by `gain`. Buffers are Float32 samples.
func applyGain(_ gain: Float, from input: UnsafeMutableAudioBufferListPointer, to output: UnsafeMutableAudioBufferListPointer) {
    for (i, out) in output.enumerated() {
        guard let dst = out.mData?.assumingMemoryBound(to: Float.self) else { continue }
        let outCount = Int(out.mDataByteSize) / MemoryLayout<Float>.size
        let src = i < input.count ? input[i].mData?.assumingMemoryBound(to: Float.self) : nil
        let count = src == nil ? 0 : min(outCount, Int(input[i].mDataByteSize) / MemoryLayout<Float>.size)
        for n in 0..<count { dst[n] = src![n] * gain }
        for n in count..<outCount { dst[n] = 0 }
    }
}

func defaultOutputDevice() -> AudioObjectID? {
    readProperty(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice, as: AudioObjectID.self)
}

/// Silences some processes and plays their audio again at our own volume:
/// process tap -> private aggregate device (tap as input, speakers as output) -> gain in the IO callback.
final class AppTap {
    let processObjects: Set<AudioObjectID>
    // shortcut: plain Float shared with the audio thread; aligned 32-bit writes don't tear on Apple hardware.
    var gain: Float

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var ioProc: AudioDeviceIOProcID?

    init(processObjects: Set<AudioObjectID>, gain: Float, outputDevice: AudioObjectID) throws {
        self.processObjects = processObjects
        self.gain = gain
        do { try start(outputDevice) } catch { stop(); throw error }
    }

    deinit { stop() }

    private func start(_ outputDevice: AudioObjectID) throws {
        let description = CATapDescription(stereoMixdownOfProcesses: Array(processObjects))
        description.uuid = UUID()
        description.muteBehavior = .mutedWhenTapped  // the original sound comes back if we stop reading
        description.isPrivate = true
        try check(AudioHardwareCreateProcessTap(description, &tapID), "Create process tap")

        guard let outputUID = readProperty(outputDevice, kAudioDevicePropertyDeviceUID, as: Unmanaged<CFString>.self)?.takeRetainedValue() else {
            throw CoreAudioError(step: "Read output device", status: kAudioHardwareBadDeviceError)
        }
        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Volume tap",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true,
                                               kAudioSubTapUIDKey: description.uuid.uuidString]],
        ]
        try check(AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &aggregateID), "Create aggregate device")

        // shortcut: assumes the tap and the output use the same channel layout (true for built-in speakers and headphones); multi-channel interfaces may need channel mapping.
        try check(AudioDeviceCreateIOProcIDWithBlock(&ioProc, aggregateID, nil) { [unowned self] _, input, _, output, _ in
            applyGain(self.gain, from: UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)),
                      to: UnsafeMutableAudioBufferListPointer(output))
        }, "Create IO callback")
        try check(AudioDeviceStart(aggregateID, ioProc), "Start audio")
    }

    private func stop() {
        if let ioProc {
            AudioDeviceStop(aggregateID, ioProc)
            AudioDeviceDestroyIOProcID(aggregateID, ioProc)
        }
        if aggregateID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggregateID) }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
        ioProc = nil; aggregateID = AudioObjectID(kAudioObjectUnknown); tapID = AudioObjectID(kAudioObjectUnknown)
    }
}
