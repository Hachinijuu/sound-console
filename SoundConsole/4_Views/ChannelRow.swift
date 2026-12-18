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

struct ChannelRow: View {
    @Binding var channel: Channel
    var isSounding = true
    var isHidden = false
    var outputs: [OutputDevice] = []
    var showsAssignButton = false
    var showsPan = true
    var onAssign: (String?) -> Void = { _ in }
    var onExclusiveSolo: () -> Void = {}
    var onToggleHidden: () -> Void = {}
    @State private var lastSoloTap = Date.distantPast
    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: channel.icon)    //App Image
                .resizable()
                .frame (width: 32, height: 32)
            VStack(alignment: .leading, spacing: 2) {      // the name and its fader, close together
                HStack(spacing: 6) {
                    Text(channel.name)      // App Name
                        .font(.system(size:13, weight: .bold))
                    if channel.assignedOutput != nil {
                        SpeakerBadge(connectedName: connectedName)      // only when it plays somewhere of its own
                    }
                }
                Slider(value: $channel.volume, in: 0...1)   //Volume Slider
                    .tint(.white)
                    .controlSize(.small)      // a thinner fader, the same reach
                    .opacity(isSounding ? 1 : 0.4)      // a silent channel fades, the rest stays
            }
            if showsPan {
                PanKnob(pan: $channel.pan)
            }
            HStack(spacing: 8) {
                ChannelButton(letter: "M", isOn: channel.isMuted, onColor: .muteOn)
                    .onTapGesture { channel.isMuted.toggle() }
                ChannelButton(letter: "S", isOn: channel.isSoloed, onColor: .soloOn)
                    .onTapGesture { tapSolo() }
                //Record
                if showsAssignButton {
                    Menu {
                        assignPicker.pickerStyle(.inline)      // the list opens straight away
                    } label: {
                        ChannelButton(letter: "A", isOn: channel.assignedOutput != nil, onColor: .assignOn)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .menuIndicator(.hidden)
                    .fixedSize()
                }
            }
            .frame(width: buttonsWidth, alignment: .trailing)      // room for three always, so the fader keeps its length
        }
        .padding(.horizontal, 6)
        .opacity(isHidden ? 0.6 : 1)      // out of sight, still in the mix
        .contentShape(Rectangle())
        .contextMenu {
            assignPicker
            Button(isHidden ? "Unhide" : "Hide") { onToggleHidden() }
        }
    }

    // three seats are always kept; only a fourth button takes from the fader
    private var buttonsWidth: CGFloat {
        let count = 2 + (showsAssignButton ? 1 : 0)      // m, s, a; r joins here later
        let seats = CGFloat(max(3, count))
        return seats * 22 + (seats - 1) * 8
    }

    private var connectedName: String? {
        guard let uid = channel.assignedOutput else { return nil }
        return outputs.first(where: { output in output.id == uid })?.name
    }

    // the same choice, from the assign button or the right click
    private var assignPicker: AssignPicker {
        AssignPicker(selection: channel.assignedOutput, outputs: outputs, onAssign: onAssign)
    }

    // the first click answers at once; a second one close behind makes it the only voice
    private func tapSolo() {
        let now = Date()
        if now.timeIntervalSince(lastSoloTap) < NSEvent.doubleClickInterval {
            onExclusiveSolo()
        } else {
            channel.isSoloed.toggle()
        }
        lastSoloTap = now
    }
}
