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
import Observation
import CoreAudio

@Observable
final class ConsoleManager {      // final means uninheritable
    
    // MARK: - Groups
    var mainGroup = ChannelGroup() {
        didSet {
            applyGains()      // a slider moves, the taps hear it
            saveSession()     // and the console writes it down
        }
    }
    var hiddenGroup = ChannelGroup(isHidden: true) {
        didSet {
            applyGains()
            saveSession()
        }
    }
    var showsHidden = false
    
    var allChannels: [Channel] {
        mainGroup.channels + hiddenGroup.channels
    }
    
    // MARK: - Audio
    var taps: [String: ChannelTap] = [:]
    var outputs: [OutputDevice] = []
    @ObservationIgnored private var mainOutputUID = CoreAudioBridge.findOutputUID()
    var consoleOutput = SessionBridge.loadText("consoleOutput") {      // nil means main follows macOS
        didSet {
            SessionBridge.saveText(consoleOutput, "consoleOutput")
            refreshOutputs()      // every channel on main moves with it
        }
    }
    
    // MARK: - Settings
    var showsAssignButton = SessionBridge.loadFlag("showsAssignButton") {
        didSet { SessionBridge.saveFlag(showsAssignButton, "showsAssignButton") }
    }
    var usesStudioSound = SessionBridge.loadFlag("usesStudioSound") {
        didSet {
            SessionBridge.saveFlag(usesStudioSound, "usesStudioSound")
            applyGains()      // every fader changes its curve at once
        }
    }
    var usesPan = SessionBridge.loadFlag("usesPan", default: true) {
        didSet {
            SessionBridge.saveFlag(usesPan, "usesPan")
            applyGains()      // every knob steps aside, or comes back
        }
    }
    var showsSystemSounds = SessionBridge.loadFlag("showsSystemSounds", default: true) {
        didSet {
            SessionBridge.saveFlag(showsSystemSounds, "showsSystemSounds")
            if !showsSystemSounds { removeSystemSounds() }      // the alerts go back to macOS
        }
    }
    var remembersMuteSolo = SessionBridge.loadFlag("remembersMuteSolo") {
        didSet {
            SessionBridge.saveFlag(remembersMuteSolo, "remembersMuteSolo")
            if !remembersMuteSolo { forgetMuteSolo() }      // off means start clean next time
        }
    }
    
    // MARK: - Session
    @ObservationIgnored private var savedVolumes = SessionBridge.loadVolumes()
    @ObservationIgnored private var savedPans = SessionBridge.loadPans()
    @ObservationIgnored private var savedHidden = SessionBridge.loadHidden()
    @ObservationIgnored private var savedOrder = SessionBridge.loadList("order")
    @ObservationIgnored private var savedOutputs = SessionBridge.loadOutputs()
    @ObservationIgnored private var savedMuted = SessionBridge.loadSet("muted")
    @ObservationIgnored private var savedSoloed = SessionBridge.loadSet("soloed")
    
    // MARK: - Action
    init() {
        Task {
            while true {
                refreshOutputs()
                refreshChannels()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
    
    func refreshChannels() {
        let playingIDs = CoreAudioBridge.findPlayingProcesses()      // ask core audio once
        
        for app in AppBridge.findRunningApps() {
            guard let processes = playingIDs[app.id] else { continue }      // silent, pass
            
            let isListed = allChannels.contains(where: { channel in channel.id == app.id })
            if !isListed { join(app) }
            retap(app.id, processes)
        }
        if showsSystemSounds { refreshSystemSounds() }
    }
    
    // MARK: - System Sounds
    // alerts get a channel too, tapped from the start so the first chime already obeys
    func refreshSystemSounds() {
        let id = CoreAudioBridge.systemSoundsID
        let processes = CoreAudioBridge.findSystemSoundProcesses()
        guard !processes.isEmpty else { return }
        if !allChannels.contains(where: { channel in channel.id == id }) {
            let icon = NSWorkspace.shared.icon(forFile: "/System/Applications/System Settings.app")
            join(Channel(id: id, name: "System", icon: icon))
        }
        retap(id, processes)
    }
    
    func removeSystemSounds() {
        let id = CoreAudioBridge.systemSoundsID
        taps[id] = nil      // the tap lets go and macOS plays them as before
        mainGroup.channels.removeAll { channel in channel.id == id }
        hiddenGroup.channels.removeAll { channel in channel.id == id }
    }
    
    // a voice steps in with everything it had last time
    func join(_ newcomer: Channel) {
        var channel = newcomer
        let id = channel.id
        channel.volume = savedVolumes[id] ?? 1.0      // it comes back where it was left
        channel.pan = savedPans[id] ?? 0
        channel.assignedOutput = savedOutputs[id]
        if remembersMuteSolo {
            channel.isMuted = savedMuted.contains(id)
            channel.isSoloed = savedSoloed.contains(id)
        }
        if savedHidden.contains(id) {
            var hidden = hiddenGroup.channels
            seat(channel, in: &hidden)      // it remembers it was hidden
            hiddenGroup.channels = hidden
        } else {
            var main = mainGroup.channels
            seat(channel, in: &main)      // a new voice joins at the end, or back in its old seat
            mainGroup.channels = main
        }
    }
    
    func retap(_ id: String, _ processes: [AudioObjectID]) {
        if let tap = taps[id], Set(processes).isSubset(of: tap.processes) { return }      // same voices, same tap
        guard let channel = allChannels.first(where: { channel in channel.id == id }) else { return }
        taps[id] = ChannelTap(processes: processes, outputUID: outputUID(for: channel), gains: gains(for: channel))      // the old tap dissolves as the new one takes its place
    }
    
    func applyGains() {
        for channel in allChannels {
            taps[channel.id]?.setGains(gains(for: channel))
        }
    }
    
    func gain(for channel: Channel) -> Float {
        guard isSounding(channel) else { return 0 }
        if usesStudioSound {
            return Float(channel.volume * channel.volume)      // studio sound: the ear hears in curves
        }
        return Float(channel.volume)      // by default, a straight percentage like the system slider
    }
    
    // the knob leans the sound: the far side thins out, the near side stays whole
    func gains(for channel: Channel) -> (left: Float, right: Float) {
        let level = gain(for: channel)
        let pan = usesPan ? Float(channel.pan) : 0      // with pan off, everyone stands in the middle
        let left: Float = pan > 0 ? 1 - pan : 1
        let right: Float = pan < 0 ? 1 + pan : 1
        return (level * left, level * right)
    }
    
    // MARK: - Outputs
    func refreshOutputs() {
        let found = CoreAudioBridge.findOutputDevices()
        if found != outputs { outputs = found }      // the menu only redraws when something plugs in or out
        if let chosen = consoleOutput, outputs.contains(where: { output in output.id == chosen }) {
            mainOutputUID = chosen      // the console keeps its own speakers, whatever macOS does
        } else {
            mainOutputUID = CoreAudioBridge.findOutputUID()      // or follows the system, also while its choice is away
        }
        rebuildTaps()
    }
    
    // how main introduces itself in each channel's list
    var mainLabel: String {
        guard let chosen = consoleOutput,
              let device = outputs.first(where: { output in output.id == chosen }) else { return "Main (macOS)" }
        return "Main (\(device.name))"
    }
    
    func outputUID(for channel: Channel) -> String? {
        if let assigned = channel.assignedOutput, outputs.contains(where: { output in output.id == assigned }) {
            return assigned      // its own speakers, while they're here
        }
        return mainOutputUID      // otherwise it follows macOS, and keeps its choice for later
    }
    
    func rebuildTaps() {
        for channel in allChannels {
            guard let tap = taps[channel.id] else { continue }
            let target = outputUID(for: channel)
            if tap.outputUID == target { continue }      // already speaking where it should
            taps[channel.id] = ChannelTap(processes: Array(tap.processes), outputUID: target, gains: gains(for: channel))      // the new tap is born before the old one lets go, so nothing slips through
        }
    }
    
    func assign(_ id: String, to uid: String?) {
        if let i = mainGroup.channels.firstIndex(where: { channel in channel.id == id }) {
            mainGroup.channels[i].assignedOutput = uid
        } else if let i = hiddenGroup.channels.firstIndex(where: { channel in channel.id == id }) {
            hiddenGroup.channels[i].assignedOutput = uid
        }
        rebuildTaps()
    }
    
    func saveSession() {
        for channel in allChannels {
            savedVolumes[channel.id] = channel.volume
        }
        SessionBridge.saveVolumes(savedVolumes)
        for channel in allChannels {
            savedPans[channel.id] = channel.pan
        }
        SessionBridge.savePans(savedPans)
        for channel in allChannels {
            savedOutputs[channel.id] = channel.assignedOutput
        }
        SessionBridge.saveOutputs(savedOutputs)
        
        guard remembersMuteSolo else { return }
        for channel in allChannels {
            if channel.isMuted { savedMuted.insert(channel.id) } else { savedMuted.remove(channel.id) }
            if channel.isSoloed { savedSoloed.insert(channel.id) } else { savedSoloed.remove(channel.id) }
        }
        SessionBridge.saveSet(savedMuted, "muted")
        SessionBridge.saveSet(savedSoloed, "soloed")
    }
    
    func forgetMuteSolo() {
        savedMuted = []
        savedSoloed = []
        SessionBridge.saveSet(savedMuted, "muted")
        SessionBridge.saveSet(savedSoloed, "soloed")
    }
    
    // MARK: - Mute & Solo
    func isSounding(_ channel: Channel) -> Bool {
        if channel.isMuted { return false }      // muted, always quiet
        let anySolo = allChannels.contains(where: { other in other.isSoloed })
        return !anySolo || channel.isSoloed      // with a solo in the room, only the soloed sing
    }
    
    func soloExclusively(_ id: String) {
        var main = mainGroup.channels
        for i in main.indices {
            main[i].isSoloed = (main[i].id == id)
        }
        var hidden = hiddenGroup.channels
        for i in hidden.indices {
            hidden[i].isSoloed = (hidden[i].id == id)
        }
        mainGroup.channels = main
        hiddenGroup.channels = hidden
    }
    
    // MARK: - Order
    // a returning voice sits where it used to; a new one sits at the end
    private func seat(_ channel: Channel, in channels: inout [Channel]) {
        guard let rank = savedOrder.firstIndex(of: channel.id) else {
            channels.append(channel)
            return
        }
        let spot = channels.firstIndex(where: { other in (savedOrder.firstIndex(of: other.id) ?? Int.max) > rank }) ?? channels.endIndex
        channels.insert(channel, at: spot)
    }
    
    func move(_ id: String, onto targetID: String) {
        guard id != targetID else { return }
        var main = mainGroup.channels
        var hidden = hiddenGroup.channels
        guard reorder(&main, id, targetID) || reorder(&hidden, id, targetID) else { return }      // only within its own group
        mainGroup.channels = main
        hiddenGroup.channels = hidden
        rememberOrder()
    }
    
    // dragged down it lands after the target, dragged up it lands before
    private func reorder(_ channels: inout [Channel], _ id: String, _ targetID: String) -> Bool {
        guard let from = channels.firstIndex(where: { channel in channel.id == id }),
              let target = channels.firstIndex(where: { channel in channel.id == targetID }) else { return false }
        let channel = channels.remove(at: from)
        channels.insert(channel, at: target)
        return true
    }
    
    private func rememberOrder() {
        let current = allChannels.map { channel in channel.id }
        savedOrder = current + savedOrder.filter { id in !current.contains(id) }      // the absent keep their place in line
        SessionBridge.saveList(savedOrder, "order")
    }
    
    // MARK: - Hidden
    func isHidden(_ id: String) -> Bool {
        hiddenGroup.channels.contains(where: { channel in channel.id == id })
    }
    
    func toggleHidden(_ id: String) {
        if let i = mainGroup.channels.firstIndex(where: { channel in channel.id == id }) {
            let channel = mainGroup.channels.remove(at: i)
            hiddenGroup.channels.append(channel)      // it steps into the shade
            savedHidden.insert(id)
        } else if let i = hiddenGroup.channels.firstIndex(where: { channel in channel.id == id }) {
            let channel = hiddenGroup.channels.remove(at: i)
            mainGroup.channels.append(channel)      // and back into the light, at the end
            savedHidden.remove(id)
        }
        SessionBridge.saveHidden(savedHidden)
    }
}
