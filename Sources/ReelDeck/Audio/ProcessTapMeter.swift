import AppKit
import AudioToolbox
import CoreAudio

enum TapError: Error {
    /// L'app non sta ancora producendo audio.
    case processNotFound
    case coreAudio(OSStatus)
}

/// Ascolta l'uscita audio di un'altra app (Spotify, Musica, Amazon Music) solo per misurarne il livello.
/// Il suono non viene registrato né modificato: l'app continua a suonare normalmente.
@available(macOS 14.2, *)
final class ProcessTapMeter {
    let bundleID: String
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "app.reeldeck.tap", qos: .userInteractive)

    var isRunning: Bool { procID != nil }

    init(bundleID: String) {
        self.bundleID = bundleID
    }

    deinit { stop() }

    func start(onLevels: @escaping @Sendable (Float, Float) -> Void) throws {
        stop()
        let processes = Self.audioProcesses(matching: bundleID)
        guard !processes.isEmpty else { throw TapError.processNotFound }

        let description = CATapDescription(stereoMixdownOfProcesses: processes)
        description.uuid = UUID()
        description.muteBehavior = .unmuted
        description.isPrivate = true
        description.name = "Reel Deck VU"

        var newTap = AudioObjectID(kAudioObjectUnknown)
        var status = AudioHardwareCreateProcessTap(description, &newTap)
        guard status == noErr else { throw TapError.coreAudio(status) }
        tapID = newTap

        guard let outputUID = Self.defaultOutputUID() else {
            stop()
            throw TapError.coreAudio(kAudioHardwareBadDeviceError)
        }
        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Reel Deck VU",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapDriftCompensationKey: true,
                kAudioSubTapUIDKey: description.uuid.uuidString,
            ]],
        ]
        var newAggregate = AudioObjectID(kAudioObjectUnknown)
        status = AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &newAggregate)
        guard status == noErr else {
            stop()
            throw TapError.coreAudio(status)
        }
        aggregateID = newAggregate

        var counter = 0
        var newProc: AudioDeviceIOProcID?
        status = AudioDeviceCreateIOProcIDWithBlock(&newProc, aggregateID, queue) { _, input, _, _, _ in
            counter += 1
            guard counter % 3 == 0 else { return }
            let (l, r) = Self.rms(UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)))
            DispatchQueue.main.async { onLevels(l, r) }
        }
        guard status == noErr, let newProc else {
            stop()
            throw TapError.coreAudio(status)
        }
        procID = newProc
        status = AudioDeviceStart(aggregateID, newProc)
        guard status == noErr else {
            stop()
            throw TapError.coreAudio(status)
        }
    }

    func stop() {
        if let procID {
            AudioDeviceStop(aggregateID, procID)
            AudioDeviceDestroyIOProcID(aggregateID, procID)
            self.procID = nil
        }
        if aggregateID != AudioObjectID(kAudioObjectUnknown) {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapID != AudioObjectID(kAudioObjectUnknown) {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
    }

    // MARK: Calcolo del livello

    /// RMS sinistro e destro; il formato del tap è float a 32 bit, di solito interlacciato.
    private static func rms(_ buffers: UnsafeMutableAudioBufferListPointer) -> (Float, Float) {
        var sums: [Float] = [0, 0]
        var counts: [Int] = [0, 0]
        var channelBase = 0
        for buffer in buffers {
            guard let raw = buffer.mData else { continue }
            let channels = max(1, Int(buffer.mNumberChannels))
            let samples = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
            let data = raw.assumingMemoryBound(to: Float.self)
            for i in 0..<samples {
                let c = min(1, channelBase + i % channels)
                sums[c] += data[i] * data[i]
                counts[c] += 1
            }
            channelBase += channels
        }
        let left = counts[0] > 0 ? (sums[0] / Float(counts[0])).squareRoot() : 0
        let right = counts[1] > 0 ? (sums[1] / Float(counts[1])).squareRoot() : left
        return (left, right)
    }

    // MARK: Interrogazioni di Core Audio

    /// Gli oggetti audio dell'app e dei suoi processi di supporto (per esempio "com.spotify.client.helper").
    static func audioProcesses(matching bundleID: String) -> [AudioObjectID] {
        let ids: [AudioObjectID] = arrayProperty(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyProcessObjectList)
        return ids.filter { id in
            guard let processBundle = stringProperty(id, kAudioProcessPropertyBundleID) else { return false }
            return processBundle == bundleID || processBundle.hasPrefix(bundleID + ".")
        }
    }

    static func defaultOutputUID() -> String? {
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        guard status == noErr else { return nil }
        return stringProperty(device, kAudioDevicePropertyDeviceUID)
    }

    private static func arrayProperty(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    private static func stringProperty(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var value: Unmanaged<CFString>?
        let status = withUnsafeMutablePointer(to: &value) { pointer in
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, pointer)
        }
        guard status == noErr, let value else { return nil }
        return value.takeRetainedValue() as String
    }
}
