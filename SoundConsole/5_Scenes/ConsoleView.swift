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

struct ConsoleView: View {
    @Bindable var console: ConsoleManager   // Reports to:
    let panel: PanelManager
    @State private var listHeight: CGFloat = 0
    private let rowHeight: CGFloat = 48
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sound Console")                            //title
                    .font(.system(size:13, weight: .bold))
                Spacer()
                if panel.isWindowed {
                    Image(systemName: panel.isAlwaysOnTop ? "pin.fill" : "pin")      // pinned floats above everything
                        .font(.system(size: 11))
                        .foregroundStyle(panel.isAlwaysOnTop ? Color.primary : Color.secondary)
                        .contentShape(Rectangle())
                        .onTapGesture { panel.isAlwaysOnTop.toggle() }
                        .help(panel.isAlwaysOnTop ? "Unpin: let other windows cover it" : "Pin: keep it above every window")
                }
            }
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
            .gesture(WindowDragGesture())      // the title is the handle
            .onTapGesture(count: 2) { panel.dock() }      // two clicks send it home, one stray click doesn't
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach($console.mainGroup.channels) { $channel in
                        ChannelRow(channel: $channel,
                                   isSounding: console.isSounding(channel),
                                   outputs: console.outputs,
                                   showsAssignButton: console.showsAssignButton,
                                   onAssign: { uid in console.assign(channel.id, to: uid) },
                                   onExclusiveSolo: { console.soloExclusively(channel.id) },
                                   onToggleHidden: { console.toggleHidden(channel.id) })
                    }
                    
                    if console.showsHidden && !console.hiddenGroup.channels.isEmpty {
                        Text("Hidden")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                        ForEach($console.hiddenGroup.channels) { $channel in
                            ChannelRow(channel: $channel,
                                       isSounding: console.isSounding(channel),
                                       isHidden: true,
                                       outputs: console.outputs,
                                       showsAssignButton: console.showsAssignButton,
                                       onAssign: { uid in console.assign(channel.id, to: uid) },
                                       onExclusiveSolo: { console.soloExclusively(channel.id) },
                                       onToggleHidden: { console.toggleHidden(channel.id) })
                        }
                    }
                }
                .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.height } action: { height in listHeight = height }
            }
            .scrollIndicators(.never)      // no scroll bar, ever
            .frame(height: min(listHeight, rowHeight * CGFloat(panel.visibleRows) - 8))      // 1:3 or 1:6 before it scrolls
            
            Divider()
            
            SettingsMenu(console: console, onOpenSettings: { panel.openSettings() })
        }   // VSTack allignments and padding:
        .padding(.top, 14)
        .padding(.horizontal, 6)
        .padding(.bottom, 6)
        .frame(width: 340)
        .modifier(ConsoleBackground())
    }
}
