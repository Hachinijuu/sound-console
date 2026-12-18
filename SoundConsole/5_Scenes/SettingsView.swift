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

struct GeneralSettings: View {
    @Bindable var console: ConsoleManager
    @Bindable var panel: PanelManager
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
            Section("Panel") {
                Picker(selection: $panel.visibleRows) {
                    Text("1:3").tag(3)
                    Text("1:6").tag(6)
                } label: {
                    Text("Size")
                    Text("Shows \(panel.visibleRows) channels before scrolling.")
                }
                .pickerStyle(.segmented)
                SettingToggle(title: "Auto-hide Settings Button",
                              isOn: $panel.autoHidesSettings,
                              onText: "As a window, the Settings button rises when the pointer comes near, like the Dock.",
                              offText: "The Settings button always stays at the bottom.")
            }
            Section("Console") {
                SettingToggle(title: "Studio Sound",
                              isOn: $console.usesStudioSound,
                              onText: "The slider follows the ear, like a studio fader: finer at low volume.",
                              offText: "The slider lowers volume by percentage, like the system slider.")
                SettingToggle(title: "Pan",
                              isOn: $console.usesPan,
                              onText: "Each channel has a knob to lean it left or right.",
                              offText: "Every channel plays centered.")
                SettingToggle(title: "System Sounds Channel",
                              isOn: $console.showsSystemSounds,
                              onText: "Alerts and notifications get a channel of their own.",
                              offText: "Alerts play the way macOS sets them.")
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
        .frame(width: 460, height: 710)      // forms scroll, so each tab needs a size of its own
        .onAppear { readLogin() }      // it may have changed in System Settings
    }

    private func readLogin() {
        opensAtLogin = LoginBridge.isEnabled
        needsApproval = LoginBridge.needsApproval
    }
}

struct OutputSettings: View {
    @Bindable var console: ConsoleManager

    var body: some View {
        Form {
            Section {
                Picker(selection: $console.consoleOutput) {
                    Text("Follow macOS").tag(String?.none)
                    ForEach(console.outputs) { output in
                        Text(output.name).tag(Optional(output.id))
                    }
                } label: {
                    Text("Console Output")
                    Text(console.consoleOutput == nil ? "Main plays wherever macOS plays." : "Main stays on these speakers, whatever macOS does.")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 170)
    }
}
