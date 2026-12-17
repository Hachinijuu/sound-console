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

nonisolated final class ChannelTap {
    // MARK: - Resources
    private var tap: AudioHardwareTap?
    private var device: AudioHardwareAggregateDevice?
    private var ioProcID: AudioDeviceIOProcID?
    private let audioQueue = DispatchQueue(label: "com.vibware.SoundConsole.audio", qos: .userInteractive)

    // MARK: - Action
    init(processes: [AudioObjectID]) {
        // 1. the tap: copy these processes' audio, mute the original while we read it
        let description = CATapDescription(stereoMixdownOfProcesses: processes)
        description.muteBehavior = .mutedWhenTapped
        description.isPrivate = true
        guard let tap = try? AudioHardwareSystem.shared.makeProcessTap(description: description),
              let tapUID = try? tap.uid else { print("tap failed"); return }
        self.tap = tap

        // 2. the output macOS is using right now
        guard let outputUID = try? AudioHardwareSystem.shared.defaultOutputDevice?.uid else { print("no output"); return }

        // 3. the private aggregate device: tap in, output out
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

        // 4. the audio function: runs on the audio thread, once per buffer
        let status = AudioDeviceCreateIOProcIDWithBlock(&ioProcID, device.id, audioQueue) { _, inputData, _, outputData, _ in
            let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputData))
            let outputs = UnsafeMutableAudioBufferListPointer(outputData)
            for i in 0..<min(inputs.count, outputs.count) {
                guard let source = inputs[i].mData, let target = outputs[i].mData else { continue }
                let bytes = min(inputs[i].mDataByteSize, outputs[i].mDataByteSize)
                memcpy(target, source, Int(bytes))   // copy what comes in to what goes out
            }
        }
        guard status == noErr, let procID = ioProcID else { print("audio function failed"); return }

        // 5. start reading
        AudioDeviceStart(device.id, procID)
    }
}
