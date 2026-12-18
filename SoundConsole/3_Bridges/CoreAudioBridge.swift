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

import AppKit
import CoreAudio

// which process launched this one; how activity monitor knows a helper's parent
@_silgen_name("responsibility_get_pid_responsible_for_pid")
private func responsiblePID(for pid: pid_t) -> pid_t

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
            guard let id = owner(of: process) else { continue }
            idList[id, default: []].append(process.id)      // helpers sing under their app's name
        }
        
        return idList
    }
    
    // the voice behind alerts and notifications, awake or not
    static let systemSoundsID = "systemsoundserverd"

    static func findSystemSoundProcesses() -> [AudioObjectID] {
        guard let processes = try? AudioHardwareSystem.shared.processes else { return [] }
        return processes.filter { process in (try? process.bundleID) == systemSoundsID }.map { process in process.id }
    }

    // browsers play through helpers (webkit, chrome helper…), so each voice is traced back to the app you see
    static func owner(of process: AudioHardwareProcess) -> String? {
        let apps = NSWorkspace.shared.runningApplications.filter { app in app.activationPolicy == .regular }
        
        if let pid = pid(of: process) {
            let parent = responsiblePID(for: pid)
            if let app = apps.first(where: { app in app.processIdentifier == parent }), let id = app.bundleIdentifier {
                return id      // the app that answers for it
            }
        }
        
        guard let id = try? process.bundleID else { return nil }
        if let app = apps.first(where: { app in
            guard let appID = app.bundleIdentifier else { return false }
            return id.hasPrefix(appID + ".")      // com.google.Chrome.helper belongs to com.google.Chrome
        }), let appID = app.bundleIdentifier {
            return appID
        }
        return id
    }
    
    static func pid(of process: AudioHardwareProcess) -> pid_t? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyPID,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var pid: pid_t = 0
        var size = UInt32(MemoryLayout<pid_t>.size)
        let status = AudioObjectGetPropertyData(process.id, &address, 0, nil, &size, &pid)
        return status == noErr ? pid : nil
    }
}
