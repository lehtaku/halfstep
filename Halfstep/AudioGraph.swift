import CoreAudio
import Foundation
import Observation

/// Captures all system audio except Halfstep's own with a muted process tap, pitch-shifts it and
/// plays it to the default output device through a private aggregate device.
@Observable
final class AudioGraph {
    private(set) var isRunning = false
    private(set) var errorMessage: String?
    private(set) var latencyMilliseconds: Double?

    var semitones: Float = 0 {
        didSet {
            if let shifter { HSPitchShifterSetSemitones(shifter, semitones) }
        }
    }

    @ObservationIgnored private var tapID = AudioObjectID(kAudioObjectUnknown)
    @ObservationIgnored private var aggregateDeviceID = AudioObjectID(kAudioObjectUnknown)
    @ObservationIgnored private var ioProcID: AudioDeviceIOProcID?
    @ObservationIgnored private var shifter: OpaquePointer?

    func start() {
        guard !isRunning else { return }
        do {
            let tapUID = try createTap()
            let format = try tapFormat()
            let shifter = try createShifter(format: format)
            try createAggregateDevice(tapUID: tapUID)
            try check(
                AudioDeviceCreateIOProcIDWithBlock(
                    &ioProcID, aggregateDeviceID, nil,
                    Self.makeIOBlock(shifter: shifter, channels: format.mChannelsPerFrame)
                ),
                "create the IOProc"
            )
            try check(AudioDeviceStart(aggregateDeviceID, ioProcID), "start the aggregate device")
            isRunning = true
            errorMessage = nil
        } catch {
            stop()
            errorMessage = error.localizedDescription
        }
    }

    func stop() {
        if aggregateDeviceID != kAudioObjectUnknown {
            if let ioProcID {
                AudioDeviceStop(aggregateDeviceID, ioProcID)
                AudioDeviceDestroyIOProcID(aggregateDeviceID, ioProcID)
                self.ioProcID = nil
            }
            AudioHardwareDestroyAggregateDevice(aggregateDeviceID)
            aggregateDeviceID = AudioObjectID(kAudioObjectUnknown)
        }
        if let shifter {
            HSPitchShifterDestroy(shifter)
            self.shifter = nil
            latencyMilliseconds = nil
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
        isRunning = false
    }

    private func createTap() throws -> String {
        // Excluding Halfstep's own output prevents a feedback loop through the aggregate device.
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [try ownProcessObject()])
        description.uuid = UUID()
        description.isPrivate = true
        description.muteBehavior = .mutedWhenTapped
        try check(AudioHardwareCreateProcessTap(description, &tapID), "create the process tap")
        return description.uuid.uuidString
    }

    private func tapFormat() throws -> AudioStreamBasicDescription {
        var address = propertyAddress(kAudioTapPropertyFormat)
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        try check(AudioObjectGetPropertyData(tapID, &address, 0, nil, &size, &format), "read the tap format")
        let isFloat = format.mFormatFlags & kAudioFormatFlagIsFloat != 0
        let isInterleaved = format.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0
        guard format.mFormatID == kAudioFormatLinearPCM, isFloat, isInterleaved, format.mBitsPerChannel == 32 else {
            throw AudioGraphError(errorDescription: "Unsupported tap format (flags \(format.mFormatFlags), "
                + "\(format.mBitsPerChannel) bits, \(format.mChannelsPerFrame) channels)")
        }
        return format
    }

    private func createShifter(format: AudioStreamBasicDescription) throws -> OpaquePointer {
        guard let shifter = HSPitchShifterCreate(Int32(format.mChannelsPerFrame), Float(format.mSampleRate)) else {
            throw AudioGraphError(errorDescription: "Failed to create the pitch shifter")
        }
        self.shifter = shifter
        HSPitchShifterSetSemitones(shifter, semitones)
        latencyMilliseconds = Double(HSPitchShifterLatencySamples(shifter)) / format.mSampleRate * 1000
        return shifter
    }

    private func createAggregateDevice(tapUID: String) throws {
        let outputUID = try defaultOutputDeviceUID()
        let description: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Halfstep",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapUIDKey: tapUID,
                kAudioSubTapDriftCompensationKey: true,
            ]],
        ]
        try check(
            AudioHardwareCreateAggregateDevice(description as CFDictionary, &aggregateDeviceID),
            "create the aggregate device"
        )
    }

    private func ownProcessObject() throws -> AudioObjectID {
        var address = propertyAddress(kAudioHardwarePropertyTranslatePIDToProcessObject)
        var pid = getpid()
        var processObject = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        try check(
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &address,
                UInt32(MemoryLayout<pid_t>.size), &pid, &size, &processObject
            ),
            "find Halfstep's audio process"
        )
        guard processObject != kAudioObjectUnknown else {
            throw AudioGraphError(errorDescription: "Halfstep's audio process was not found")
        }
        return processObject
    }

    private func defaultOutputDeviceUID() throws -> String {
        var address = propertyAddress(kAudioHardwarePropertyDefaultOutputDevice)
        var deviceID = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        try check(
            AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID),
            "find the default output device"
        )
        return try stringProperty(deviceID, kAudioDevicePropertyDeviceUID, "read the output device UID")
    }

    private func stringProperty(
        _ objectID: AudioObjectID, _ selector: AudioObjectPropertySelector, _ action: String
    ) throws -> String {
        var address = propertyAddress(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        try check(AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, &value), action)
        guard let value else { throw AudioGraphError(errorDescription: "Failed to \(action)") }
        return value.takeRetainedValue() as String
    }

    private func propertyAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain
        )
    }

    /// The returned block runs on the HAL's real-time IO thread: no allocation, locks or main-actor
    /// access. Assumes the output stream has the tap's layout (interleaved float32, same channels).
    private nonisolated static func makeIOBlock(shifter: OpaquePointer, channels: UInt32) -> AudioDeviceIOBlock {
        { _, input, _, output, _ in
            let inputBuffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
            let outputBuffers = UnsafeMutableAudioBufferListPointer(output)
            for buffer in outputBuffers {
                if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
            }
            guard inputBuffers.count > 0, outputBuffers.count > 0, outputBuffers[0].mNumberChannels == channels,
                  let inputData = inputBuffers[0].mData, let outputData = outputBuffers[0].mData
            else { return }
            let bytesPerFrame = UInt32(channels) * UInt32(MemoryLayout<Float>.size)
            let frames = min(inputBuffers[0].mDataByteSize, outputBuffers[0].mDataByteSize) / bytesPerFrame
            HSPitchShifterProcess(
                shifter,
                inputData.assumingMemoryBound(to: Float.self),
                outputData.assumingMemoryBound(to: Float.self),
                Int32(frames)
            )
        }
    }
}

struct AudioGraphError: LocalizedError {
    let errorDescription: String?
}

private func check(_ status: OSStatus, _ action: String) throws {
    guard status == noErr else {
        throw AudioGraphError(errorDescription: "Failed to \(action) (OSStatus \(status))")
    }
}
