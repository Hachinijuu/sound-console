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
    var onAssign: (String?) -> Void = { _ in }
    var onExclusiveSolo: () -> Void = {}
    var onToggleHidden: () -> Void = {}
    @State private var lastSoloTap = Date.distantPast
    var body: some View {
        HStack {
            Image(nsImage: channel.icon)    //App Image
                .resizable()
                .frame (width: 32, height: 32)
            VStack(alignment: .leading) {
                HStack {
                    Text(channel.name)      // App Name
                        .font(.system(size:13, weight: .bold))
                    if let assignedName {
                        Text(assignedName)      // where it's been sent
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.assignOn)
                    }
                }
                Slider(value: $channel.volume, in: 0...1)   //Volume Slider
                    .tint(.white)
                    .opacity(isSounding ? 1 : 0.4)      // a silent channel fades, the rest stays
            }
            ChannelButton(letter: "M", isOn: channel.isMuted, onColor: .muteOn)
                .onTapGesture { channel.isMuted.toggle() }
            ChannelButton(letter: "S", isOn: channel.isSoloed, onColor: .soloOn)
                .onTapGesture { tapSolo() }
            //Record
            //Pan Knob
        }
        .padding(.horizontal, 6)
        .opacity(isHidden ? 0.6 : 1)      // out of sight, still in the mix
        .contentShape(Rectangle())
        .contextMenu {
            Picker("Assign", selection: Binding(get: { channel.assignedOutput }, set: { uid in onAssign(uid) })) {
                Text("Main (macOS)").tag(String?.none)
                ForEach(outputs) { output in
                    Text(output.name).tag(Optional(output.id))
                }
            }
            Button(isHidden ? "Unhide" : "Hide") { onToggleHidden() }
        }
    }

    private var assignedName: String? {
        guard let uid = channel.assignedOutput else { return nil }
        return outputs.first(where: { output in output.id == uid })?.name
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
