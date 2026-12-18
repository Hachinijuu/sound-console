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

import CoreAudio

enum CoreAudioBridge {
    static func findPlayingApps() -> Set<String> {
        return Set(findPlayingProcesses().keys)
    }
    
    // whatever macOS is speaking through right now
    static func findOutputUID() -> String? {
        try? AudioHardwareSystem.shared.defaultOutputDevice?.uid
    }
    
    // where alerts and notifications sound
    static func findSoundEffectsUID() -> String? {
        try? AudioHardwareSystem.shared.defaultSoundEffectsDevice?.uid
    }
    
    static func setSoundEffects(_ uid: String) {
        guard let device = try? AudioHardwareSystem.shared.device(forUID: uid) else { return }
        try? AudioHardwareSystem.shared.setDefaultSoundEffectsDevice(device)
    }
    
    // every place the Mac can speak through
    static func findOutputDevices() -> [OutputDevice] {
        guard let devices = try? AudioHardwareSystem.shared.devices else { return [] }
        var outputs: [OutputDevice] = []
        for device in devices {
            guard let canSpeak = try? device.canBeDefaultOutputDevice, canSpeak else { continue }
            guard let uid = try? device.uid, let name = try? device.name else { continue }
            if name.hasPrefix("Sound Console") { continue }      // our own private devices, not a destination
            outputs.append(OutputDevice(id: uid, name: name))
        }
        return outputs
    }
    
    static func findPlayingProcesses() -> [String: [AudioObjectID]] {
        guard let runningProcesses = try? AudioHardwareSystem.shared.processes else { return [:] }
        var idList: [String: [AudioObjectID]] = [:]
        
        for process in runningProcesses {
            guard let isPlaying = try? process.isRunningOutput else { continue }
            if !isPlaying { continue }
            guard let id = try? process.bundleID else { continue }
            idList[id, default: []].append(process.id)
        }
        
        return idList
    }
}
