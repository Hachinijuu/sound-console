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
    let processes: Set<AudioObjectID>
    let outputUID: String?
    private var tap: AudioHardwareTap?
    private var device: AudioHardwareAggregateDevice?
    private var ioProcID: AudioDeviceIOProcID?
    private let audioQueue = DispatchQueue(label: "com.vibware.SoundConsole.audio", qos: .userInteractive)

    // MARK: - Gain
    private let left = GainBox()
    private let right = GainBox()

    func setGains(_ gains: (left: Float, right: Float)) {
        left.value = gains.left
        right.value = gains.right
    }

    // MARK: - Action
    init(processes: [AudioObjectID], outputUID: String?, gains startGains: (left: Float, right: Float) = (1, 1)) {
        self.processes = Set(processes)
        self.outputUID = outputUID
        setGains(startGains)      // born already at the right level and side

        // the tap listens to these proce<sses and hushes the original while we listen
        let description = CATapDescription(stereoMixdownOfProcesses: processes)
        description.muteBehavior = .mutedWhenTapped
        description.isPrivate = true
        guard let tap = try? AudioHardwareSystem.shared.makeProcessTap(description: description),
              let tapUID = try? tap.uid else { print("tap failed"); return }
        self.tap = tap

        // the speakers this channel was sent to
        guard let outputUID else { print("no output"); return }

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
        // it holds the gain boxes, never the tap itself, so the tap can still let go
        let left = self.left
        let right = self.right
        let status = AudioDeviceCreateIOProcIDWithBlock(&ioProcID, device.id, audioQueue) { _, inputData, _, outputData, _ in
            let levels = [left.value, right.value]
            let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputData))
            let outputs = UnsafeMutableAudioBufferListPointer(outputData)
            for i in 0..<min(inputs.count, outputs.count) {
                guard let source = inputs[i].mData?.assumingMemoryBound(to: Float.self),
                      let target = outputs[i].mData?.assumingMemoryBound(to: Float.self) else { continue }
                let bytes = min(inputs[i].mDataByteSize, outputs[i].mDataByteSize)
                let samples = Int(bytes) / MemoryLayout<Float>.size
                let width = Int(outputs[i].mNumberChannels)

                // every sample passes through the gain of its side
                for s in 0..<samples {
                    let side = width > 1 ? s % width : i      // woven left, right, left… or one side per buffer
                    target[s] = source[s] * levels[side % 2]
                }
            }
        }
        guard status == noErr, let procID = ioProcID else { print("audio function failed"); return }

        // and it starts to breathe
        AudioDeviceStart(device.id, procID)
    }

    // the tap goes quiet and gives its pieces back
    deinit {
        if let device, let procID = ioProcID {
            AudioDeviceStop(device.id, procID)
            AudioDeviceDestroyIOProcID(device.id, procID)
        }
        if let device { try? AudioHardwareSystem.shared.destroyAggregateDevice(device) }
        if let tap { try? AudioHardwareSystem.shared.destroyProcessTap(tap) }
    }
}

// one number, two threads, no waiting
nonisolated final class GainBox: Sendable {
    private let bits = Atomic<UInt32>(Float(1).bitPattern)

    var value: Float {
        get { Float(bitPattern: bits.load(ordering: .relaxed)) }
        set { bits.store(newValue.bitPattern, ordering: .relaxed) }
    }
}
