import CoreAudio
import Testing
@testable import MixBar

@Test func scalesSamplesAndSilencesExtraOutput() {
    var input: [Float] = [1, -0.5, 0.25, 1]
    var output = [Float](repeating: 9, count: 6)   // longer than input: the tail must become silence
    input.withUnsafeMutableBytes { inBytes in
        output.withUnsafeMutableBytes { outBytes in
            let inList = AudioBufferList.allocate(maximumBuffers: 1)
            let outList = AudioBufferList.allocate(maximumBuffers: 1)
            defer { free(inList.unsafeMutablePointer); free(outList.unsafeMutablePointer) }
            inList[0] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(inBytes.count), mData: inBytes.baseAddress)
            outList[0] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(outBytes.count), mData: outBytes.baseAddress)
            applyGain(0.5, from: inList, to: outList)
        }
    }
    #expect(output == [0.5, -0.25, 0.125, 0.5, 0, 0])
}
