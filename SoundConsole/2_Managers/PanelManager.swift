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
import SwiftUI
import Observation

@Observable
final class PanelManager {
    
    // MARK: - State
    var isWindowed = false
    var isAlwaysOnTop = SessionBridge.loadFlag("isAlwaysOnTop") {
        didSet {
            SessionBridge.saveFlag(isAlwaysOnTop, "isAlwaysOnTop")
            applyLevel()
        }
    }
    var autoHidesSettings = SessionBridge.loadFlag("autoHidesSettings", default: true) {
        didSet { SessionBridge.saveFlag(autoHidesSettings, "autoHidesSettings") }
    }
    var visibleRows = Int(SessionBridge.loadNumber("visibleRows", default: 3)) {
        didSet { SessionBridge.saveNumber(Double(visibleRows), "visibleRows") }
    }
    
    // MARK: - Pieces
    @ObservationIgnored let console: ConsoleManager
    @ObservationIgnored private var statusItem: NSStatusItem?
    @ObservationIgnored private var statusTarget: StatusTarget?
    @ObservationIgnored private var panel: ConsolePanel?
    @ObservationIgnored private var settingsWindow: NSWindow?
    @ObservationIgnored private var clickMonitor: Any?
    @ObservationIgnored private var isPlacing = false      // our own moves don't count as the user carrying it
    @ObservationIgnored private var windowedTopLeft: NSPoint?
    
    init(console: ConsoleManager) {
        self.console = console
    }
    
    // MARK: - Action
    func start() {
        // the icon in the menu bar
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "speaker.wave.2.fill", accessibilityDescription: "Sound Console")
        let target = StatusTarget { [weak self] in self?.toggle() }
        item.button?.target = target
        item.button?.action = #selector(StatusTarget.fire)
        statusItem = item
        statusTarget = target
        
        // the panel, holding the console
        let panel = ConsolePanel()
        let host = NSHostingController(rootView: ConsoleView(console: console, panel: self))
        host.sizingOptions = .preferredContentSize
        panel.contentViewController = host
        host.view.wantsLayer = true
        host.view.layer?.cornerRadius = ConsoleBackground.cornerRadius      // the window itself is round, so its shadow is too
        host.view.layer?.masksToBounds = true
        self.panel = panel
        
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelMoved() }
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: panel, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.place()      // it grows down, never up
                self?.panel?.invalidateShadow()      // and the shadow follows the new shape
            }
        }
    }
    
    func toggle() {
        guard let panel else { return }
        if panel.isVisible { hide() } else { show() }
    }
    
    func show() {
        guard let panel else { return }
        applyLevel()
        place()
        panel.orderFrontRegardless()
        panel.invalidateShadow()
        panel.makeKey()
        if !isWindowed { watchOutsideClicks() }
    }
    
    func hide() {
        panel?.orderOut(nil)
        stopWatching()
    }
    
    // back under its icon, closing when you click away
    func dock() {
        isWindowed = false
        windowedTopLeft = nil
        applyLevel()
        place()
        watchOutsideClicks()
    }
    
    func panelMoved() {
        guard !isPlacing, let panel else { return }
        windowedTopLeft = NSPoint(x: panel.frame.minX, y: panel.frame.maxY)
        if !isWindowed {
            isWindowed = true      // it was carried away, so now it stays
            stopWatching()
            applyLevel()
        }
    }
    
    func place() {
        guard let panel else { return }
        var topLeft: NSPoint
        if isWindowed, let saved = windowedTopLeft {
            topLeft = saved
        } else {
            guard let iconFrame = iconFrame() else { return }
            topLeft = NSPoint(x: iconFrame.midX - panel.frame.width / 2, y: iconFrame.minY - 4)
            if let screen = statusItem?.button?.window?.screen?.visibleFrame {
                topLeft.x = min(max(topLeft.x, screen.minX + 8), screen.maxX - panel.frame.width - 8)      // never off the edge
            }
        }
        isPlacing = true
        panel.setFrameTopLeftPoint(topLeft)
        isPlacing = false
    }
    
    // where the menu bar icon sits on screen
    func iconFrame() -> NSRect? {
        guard let button = statusItem?.button, let buttonWindow = button.window else { return nil }
        return buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
    }
    
    func applyLevel() {
        guard let panel else { return }
        if isWindowed {
            panel.level = isAlwaysOnTop ? .floating : .normal
        } else {
            panel.level = .popUpMenu
        }
    }
    
    func watchOutsideClicks() {
        stopWatching()
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.iconFrame()?.contains(NSEvent.mouseLocation) == true { return }      // the icon answers its own click
                self.hide()      // a click anywhere else folds it away
            }
        }
    }
    
    func stopWatching() {
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
    }
    
    // MARK: - Settings window
    func openSettings() {
        if settingsWindow == nil {
            // tabs as a toolbar of icons, like the system settings windows
            let tabs = NSTabViewController()
            tabs.tabStyle = .toolbar
            tabs.addTabViewItem(settingsTab("General", icon: "gearshape", view: GeneralSettings(console: console, panel: self)))
            tabs.addTabViewItem(settingsTab("Outputs", icon: "hifispeaker.2", view: OutputSettings(console: console)))
            let window = NSWindow(contentViewController: tabs)
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate()      // an agent app has to step forward before its window can
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
    
    private func settingsTab(_ label: String, icon: String, view: some View) -> NSTabViewItem {
        let host = NSHostingController(rootView: view)
        host.sizingOptions = .preferredContentSize
        let item = NSTabViewItem(viewController: host)
        item.label = label
        item.image = NSImage(systemSymbolName: icon, accessibilityDescription: label)
        return item
    }
}

// the panel itself: no title bar, takes clicks without stealing focus from your app
final class ConsolePanel: NSPanel {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 340, height: 200),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered,
                   defer: false)
        hidesOnDeactivate = false
        isMovableByWindowBackground = false      // the title carries the window, so the knobs can turn
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }
    
    override var canBecomeKey: Bool { true }
}

// the menu bar button needs an object to call
final class StatusTarget: NSObject {
    let action: () -> Void
    
    init(_ action: @escaping () -> Void) {
        self.action = action
    }
    
    @objc func fire() { action() }
}
