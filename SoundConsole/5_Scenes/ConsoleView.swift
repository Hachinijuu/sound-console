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
import UniformTypeIdentifiers

struct ConsoleView: View {
    @Bindable var console: ConsoleManager   // Reports to:
    let panel: PanelManager
    @State private var listHeight: CGFloat = 0
    @State private var rowHeight: CGFloat = 36      // measured from a real row
    @State private var showsDock = false
    @State private var draggingID: String?
    @State private var isOverTitle = false
    private let gap: CGFloat = 8
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sound Console")                            //title
                    .font(.system(size:13, weight: .bold))
                if panel.isWindowed {
                    Image(systemName: panel.isAlwaysOnTop ? "pin.fill" : "pin")      // pinned floats above everything
                        .font(.system(size: 11))
                        .foregroundStyle(panel.isAlwaysOnTop ? Color.primary : Color.secondary)
                        .contentShape(Rectangle())
                        .onTapGesture { panel.isAlwaysOnTop.toggle() }
                        .help(panel.isAlwaysOnTop ? "Unpin: let other windows cover it" : "Pin: keep it above every window")
                }
                Spacer()
            }
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
            .gesture(WindowDragGesture())      // the title is the handle
            .onTapGesture(count: 2) { panel.dock() }      // two clicks send it home, one stray click doesn't
            .overlay(alignment: .trailing) {
                consoleAssign      // outside the handle, so it never carries the window
                    .padding(.trailing, 6)
                    .opacity(isOverTitle ? 1 : 0)
                    .allowsHitTesting(isOverTitle)
            }
            .onHover { isNear in
                withAnimation(.easeOut(duration: 0.15)) { isOverTitle = isNear }
            }
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach($console.mainGroup.channels) { $channel in
                        ChannelRow(channel: $channel,
                                   isSounding: console.isSounding(channel),
                                   outputs: console.outputs,
                                   showsAssignButton: console.showsAssignButton,
                                   showsPan: console.usesPan,
                                   showsDecibels: console.usesStudioSound,
                                   mainLabel: console.mainLabel,
                                   onAssign: { uid in console.assign(channel.id, to: uid) },
                                   onExclusiveSolo: { console.soloExclusively(channel.id) },
                                   onToggleHidden: { console.toggleHidden(channel.id) },
                                   onPickUp: { draggingID = channel.id })
                        .onDrop(of: [.text], delegate: ReorderDrop(targetID: channel.id, draggingID: $draggingID, console: console))
                        .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.height } action: { height in rowHeight = height }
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
                                       showsPan: console.usesPan,
                                       showsDecibels: console.usesStudioSound,
                                       mainLabel: console.mainLabel,
                                       onAssign: { uid in console.assign(channel.id, to: uid) },
                                       onExclusiveSolo: { console.soloExclusively(channel.id) },
                                       onToggleHidden: { console.toggleHidden(channel.id) },
                                   onPickUp: { draggingID = channel.id })
                        .onDrop(of: [.text], delegate: ReorderDrop(targetID: channel.id, draggingID: $draggingID, console: console))
                        }
                    }
                }
                .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.height } action: { height in listHeight = height }
            }
            .scrollIndicators(.never)      // no scroll bar, ever
            .frame(height: min(listHeight, visibleHeight))      // 1:3 or 1:6 before it scrolls
            
            if !hidesMenu {
                Divider()
                settingsMenu
            }
        }   // VSTack allignments and padding:
        .padding(.top, 14)
        .padding(.horizontal, 6)
        .padding(.bottom, 6)
        .frame(width: console.usesPan ? 376 : 340)      // the knobs bring their own room, the fader keeps its length
        .overlay(alignment: .bottom) {
            if hidesMenu { dock }
        }
        .modifier(ConsoleBackground())
    }
    
    // only a window hides its menu, and only if asked to
    private var hidesMenu: Bool {
        panel.isWindowed && panel.autoHidesSettings
    }
    
    // the console's own a: where main plays, in the same column as the channels' a
    private var consoleAssign: some View {
        Menu {
            ConsoleOutputPicker(console: console).pickerStyle(.inline)
        } label: {
            ChannelButton(letter: "A", isOn: console.consoleOutput != nil, onColor: .assignOn)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Console Output: where Main plays")
    }
    
    private var settingsMenu: some View {
        SettingsMenu(console: console, onOpenSettings: { panel.openSettings() })
    }
    
    // docked it shows whole rows; as a window the menu hides, and half a row peeks out instead
    private var visibleHeight: CGFloat {
        let rows = CGFloat(panel.visibleRows)
        let whole = rows * rowHeight + (rows - 1) * gap
        return hidesMenu ? whole + gap + rowHeight / 2 : whole
    }
    
    // as a window, the menu rests below the edge and rises when the pointer comes near, like the dock
    private var dock: some View {
        VStack(spacing: 0) {
            if showsDock {
                settingsMenu
                    .padding(4)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 14, alignment: .bottom)
        .padding(.horizontal, 6)
        .padding(.bottom, 6)
        .contentShape(Rectangle())
        .onHover { isNear in
            withAnimation(.easeOut(duration: 0.2)) { showsDock = isNear }
        }
    }
}
