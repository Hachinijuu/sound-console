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

import Foundation

enum SessionBridge {
    private static let volumesKey = "volumes"

    // what the console remembers from last time
    static func loadVolumes() -> [String: Double] {
        UserDefaults.standard.dictionary(forKey: volumesKey) as? [String: Double] ?? [:]
    }

    static func saveVolumes(_ volumes: [String: Double]) {
        UserDefaults.standard.set(volumes, forKey: volumesKey)
    }

    private static let pansKey = "pans"

    static func loadPans() -> [String: Double] {
        UserDefaults.standard.dictionary(forKey: pansKey) as? [String: Double] ?? [:]
    }

    static func savePans(_ pans: [String: Double]) {
        UserDefaults.standard.set(pans, forKey: pansKey)
    }

    private static let outputsKey = "outputs"

    static func loadOutputs() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: outputsKey) as? [String: String] ?? [:]
    }

    static func saveOutputs(_ outputs: [String: String]) {
        UserDefaults.standard.set(outputs, forKey: outputsKey)
    }

    static func loadFlag(_ key: String) -> Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    static func loadFlag(_ key: String, default value: Bool) -> Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? value
    }

    static func saveFlag(_ isOn: Bool, _ key: String) {
        UserDefaults.standard.set(isOn, forKey: key)
    }

    static func loadNumber(_ key: String, default value: Double) -> Double {
        UserDefaults.standard.object(forKey: key) as? Double ?? value
    }

    static func saveNumber(_ value: Double, _ key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    static func loadSet(_ key: String) -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func saveSet(_ ids: Set<String>, _ key: String) {
        UserDefaults.standard.set(Array(ids), forKey: key)
    }

    static func loadText(_ key: String) -> String? {
        UserDefaults.standard.string(forKey: key)
    }

    static func saveText(_ text: String?, _ key: String) {
        UserDefaults.standard.set(text, forKey: key)
    }

    static func loadList(_ key: String) -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func saveList(_ ids: [String], _ key: String) {
        UserDefaults.standard.set(ids, forKey: key)
    }

    private static let hiddenKey = "hidden"

    static func loadHidden() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: hiddenKey) ?? [])
    }

    static func saveHidden(_ ids: Set<String>) {
        UserDefaults.standard.set(Array(ids), forKey: hiddenKey)
    }
}
