//
// ==============================================--------==============================================
// ===================================------------------------------===================================
// =============================------------------------------------------=============================
// ==========================------------------------------------------------==========================
// =======================------------------------------------------------------=======================
// =====================----------------------------------------------------------=====================
// =====================----------------------------------------------------------=====================
// =====================----------------------------------------------------------=====================
// =====================---=====================----------=====================---=====================
// ===============--------=========================----=========================--------===============
// ==========---------------==================--------------==================---------------==========
// =======----------------------===========--------------------===========----------------------=======
// =====------------------------------====----------------------====------------------------------=====
// =====------------------------------------------------------------------------------------------=====
// =====----------------------------------======================----------------------------------=====
// =====----------------------------------======================----------------------------------=====
// =====-----------------------------------====================-----------------------------------=====
// =======-----------------------------------================-----------------------------------=======
// ==========----------------------------------============----------------------------------==========
// ===============----------------------------------------------------------------------===============
// ===================-----------------------------====-----------------------------===================
// ==============================-------==========================-------==================
//
// vibware
//
// by sam kut

// tap → aggregate device → io proc, following:
// apple: "capturing system audio with core audio taps"
// insidegui/AudioCap (bsd-2)

import CoreAudio
import Foundation
import Synchronization

nonisolated final class ChannelTap {
    // MARK: - Resources
    private var tap: AudioHardwareTap?
    private var device: AudioHardwareAggregateDevice?
    private var ioProcID: AudioDeviceIOProcID?
    private let audioQueue = DispatchQueue(label: "com.vibware.SoundConsole.audio", qos: .userInteractive)

    // MARK: - Gain
    private let gainBits = Atomic<UInt32>(Float(1).bitPattern)   // one number, two threads, no waiting

    func setGain(_ gain: Float) {
        gainBits.store(gain.bitPattern, ordering: .relaxed)
    }

    // MARK: - Action
    init(processes: [AudioObjectID]) {
        // the tap listens to these processes and hushes the original while we listen
        let description = CATapDescription(stereoMixdownOfProcesses: processes)
        description.muteBehavior = .mutedWhenTapped
        description.isPrivate = true
        guard let tap = try? AudioHardwareSystem.shared.makeProcessTap(description: description),
              let tapUID = try? tap.uid else { print("tap failed"); return }
        self.tap = tap

        // whatever macOS is speaking through right now
        guard let outputUID = try? AudioHardwareSystem.shared.defaultOutputDevice?.uid else { print("no output"); return }

        // a hidden device: the tap goes in, the speakers come out
        let deviceDescription: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Sound Console Tap",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true, kAudioSubTapUIDKey: tapUID]]
        ]
        guard let device = try? AudioHardwareSystem.shared.makeAggregateDevice(description: deviceDescription) else { print("device failed"); return }
        self.device = device

        // the heartbeat, a buffer every few milliseconds on the audio thread
        let status = AudioDeviceCreateIOProcIDWithBlock(&ioProcID, device.id, audioQueue) { _, inputData, _, outputData, _ in
            let gain = Float(bitPattern: self.gainBits.load(ordering: .relaxed))
            let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputData))
            let outputs = UnsafeMutableAudioBufferListPointer(outputData)
            for i in 0..<min(inputs.count, outputs.count) {
                guard let source = inputs[i].mData?.assumingMemoryBound(to: Float.self),
                      let target = outputs[i].mData?.assumingMemoryBound(to: Float.self) else { continue }
                let bytes = min(inputs[i].mDataByteSize, outputs[i].mDataByteSize)
                let samples = Int(bytes) / MemoryLayout<Float>.size

                // every sample passes through the gain
                for s in 0..<samples {
                    target[s] = source[s] * gain
                }
            }
        }
        guard status == noErr, let procID = ioProcID else { print("audio function failed"); return }

        // and it starts to breathe
        AudioDeviceStart(device.id, procID)
    }
}
