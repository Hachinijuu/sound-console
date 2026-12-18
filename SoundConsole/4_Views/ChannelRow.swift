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
    var showsDecibels = false      // studio sound speaks in db
    var mainLabel = "Main (macOS)"
    var onAssign: (String?) -> Void = { _ in }
    var onExclusiveSolo: () -> Void = {}
    var onToggleHidden: () -> Void = {}
    var onPickUp: () -> Void = {}
    @State private var lastSoloTap = Date.distantPast
    @State private var isHovering = false
    @State private var isTyping = false
    @State private var typed = ""
    @FocusState private var isFieldFocused: Bool
    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: channel.icon)    //App Image
                .resizable()
                .frame (width: 32, height: 32)
                .onDrag(pickUp, preview: { dragPreview })      // pick it up by its icon
            VStack(alignment: .leading, spacing: 2) {      // the name and its fader, close together
                HStack(spacing: 6) {
                    Text(channel.name)      // App Name
                        .font(.system(size:13, weight: .bold))
                        .onDrag(pickUp, preview: { dragPreview })      // or by its name
                    if channel.assignedOutput != nil {
                        SpeakerBadge(connectedName: connectedName)      // only when it plays somewhere of its own
                    }
                    Spacer(minLength: 0)
                    volumeBadge      // the level shows itself while the pointer is near
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 6))      // a softer shade of the pan knob's dark
                        .opacity(isHovering || isTyping ? 1 : 0)
                }
                Fader(value: $channel.volume)   //Volume Slider, small and white, double click for 0 db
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
        .onHover { isNear in isHovering = isNear }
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

    private func pickUp() -> NSItemProvider {
        onPickUp()      // the console learns who is moving
        return NSItemProvider(object: channel.id as NSString)
    }

    // nothing follows the pointer: the channel itself moves through the list
    private var dragPreview: some View {
        Color.clear.frame(width: 1, height: 1)
    }

    // two clicks open the number for typing, like logic
    @ViewBuilder private var volumeBadge: some View {
        if isTyping {
            TextField("", text: $typed)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .frame(width: showsDecibels ? 40 : 30)
                .focused($isFieldFocused)
                .onAppear { isFieldFocused = true }
                .onSubmit { commitTyped() }
                .onExitCommand { isTyping = false }      // escape leaves it as it was
                .onChange(of: isFieldFocused) { _, isFocused in
                    if !isFocused && isTyping { commitTyped() }      // clicking away keeps what was typed
                }
        } else {
            Text(volumeText)
                .onTapGesture(count: 2) {
                    typed = showsDecibels ? decibelNumber : "\(Int((channel.volume * 100).rounded()))"
                    isTyping = true
                }
        }
    }

    private func commitTyped() {
        let digits = typed.lowercased()
            .replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: "db", with: "")
            .trimmingCharacters(in: .whitespaces)
        if showsDecibels {
            if digits.contains("inf") || digits.contains("∞") {
                channel.volume = 0
            } else if let db = Double(digits) {
                let level = min(db, 0)      // never past 0 db
                channel.volume = level <= -96 ? 0 : pow(10, level / 40)      // the fader is the square root of the gain
            }
        } else if let number = Double(digits) {
            channel.volume = min(max(number, 0), 100) / 100      // never past 100, never below silence
        }
        isTyping = false
    }

    private var volumeText: String {
        if showsDecibels { return "\(decibelNumber) dB" }
        return "\(Int((channel.volume * 100).rounded()))%"
    }

    // gain is the fader squared, and decibels count gain: 20 · log10(v²) = 40 · log10(v)
    private var decibelNumber: String {
        guard channel.volume > 0 else { return "-∞" }
        let db = 40 * log10(channel.volume)
        if db > -0.05 { return "0.0" }
        return String(format: "%.1f", db)
    }

    private var connectedName: String? {
        guard let uid = channel.assignedOutput else { return nil }
        return outputs.first(where: { output in output.id == uid })?.name
    }

    // the same choice, from the assign button or the right click
    private var assignPicker: AssignPicker {
        AssignPicker(selection: channel.assignedOutput, outputs: outputs, onAssign: onAssign, mainLabel: mainLabel)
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
