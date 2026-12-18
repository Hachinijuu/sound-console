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

import SwiftUI

struct SettingsView: View {
    @Bindable var console: ConsoleManager

    var body: some View {
        TabView {
            GeneralSettings(console: console)
                .tabItem { Label("General", systemImage: "gearshape") }
            OutputSettings(console: console)
                .tabItem { Label("Outputs", systemImage: "hifispeaker.2") }
        }
        .frame(width: 460)
    }
}

struct GeneralSettings: View {
    @Bindable var console: ConsoleManager
    @State private var opensAtLogin = LoginBridge.isEnabled
    @State private var needsApproval = LoginBridge.needsApproval

    var body: some View {
        Form {
            Section {
                SettingToggle(title: "Open at Login",
                              isOn: Binding(get: { opensAtLogin }, set: { isOn in
                                  LoginBridge.setEnabled(isOn)
                                  readLogin()
                              }),
                              onText: "Sound Console starts when you log in.",
                              offText: "Sound Console waits until you open it.")
                if needsApproval {
                    Button("Allow in Login Items…") { LoginBridge.openLoginItems() }
                }
            }
            Section("Console") {
                SettingToggle(title: "Remember Mute & Solo",
                              isOn: $console.remembersMuteSolo,
                              onText: "Mute and solo come back the way you left them.",
                              offText: "No muted channels at the start of a session.")
                SettingToggle(title: "Show Assign Button",
                              isOn: $console.showsAssignButton,
                              onText: "Each channel shows its Assign button.",
                              offText: "Outputs live in the right-click menu.")
                SettingToggle(title: "Show Hidden Channels",
                              isOn: $console.showsHidden,
                              onText: "Hidden channels appear at the end, grayed out.",
                              offText: "Hidden channels stay out of sight, still playing.")
            }
        }
        .formStyle(.grouped)
        .onAppear { readLogin() }      // it may have changed in System Settings
    }

    private func readLogin() {
        opensAtLogin = LoginBridge.isEnabled
        needsApproval = LoginBridge.needsApproval
    }
}

struct OutputSettings: View {
    @Bindable var console: ConsoleManager
    @State private var soundEffectsUID = CoreAudioBridge.findSoundEffectsUID()

    var body: some View {
        Form {
            Section {
                Picker(selection: $soundEffectsUID) {
                    ForEach(console.outputs) { output in
                        Text(output.name).tag(Optional(output.id))
                    }
                } label: {
                    Text("System Sounds")
                    Text("Alerts and notifications play through this device.")
                }
                .onChange(of: soundEffectsUID) { _, uid in
                    if let uid { CoreAudioBridge.setSoundEffects(uid) }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { soundEffectsUID = CoreAudioBridge.findSoundEffectsUID() }
    }
}
