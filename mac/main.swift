// Klassen-Timer für macOS
// Eine kleine native Hülle um die Web-App: eigenes Fenster, das über allem schwebt
// (auch über Vollbild-Apps), Eule in der Menüleiste, feste Fensterpositionen.
// Der Timer selbst ist derselbe wie auf https://totogruss-oss.github.io/Klassentimer/
// Ohne Internet wird die mitgelieferte Kopie im App-Paket geladen.
// Ist der Timer verdeckt oder versteckt, schwebt eine kleine Eule am Bildschirmrand:
// ein Klick darauf holt den Timer zurück.

import AppKit
import WebKit
import QuartzCore

let remoteURL = URL(string: "https://totogruss-oss.github.io/Klassentimer/?app=mac")!
// Updates der Mac-Hülle: immer aus dem neuesten Release (normale Download-Links, keine GitHub-API,
// damit viele Geräte im selben Schulnetz nicht an Abfrage-Grenzen stoßen)
let updateBase = "https://github.com/totogruss-oss/Klassentimer/releases/latest/download/"
let releasesPage = URL(string: "https://github.com/totogruss-oss/Klassentimer/releases/latest")!

struct UpdateError: Error { let text: String; init(_ t: String) { text = t } }

final class TimerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: Schwebende Eule

final class BuddyPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Die Eule: Klick holt den Timer, Ziehen verschiebt sie, Rechtsklick zeigt das Menü.
final class BuddyView: NSView {
    var onClick: (() -> Void)?
    var onMoved: ((NSPoint) -> Void)?
    var onRightClick: ((NSEvent) -> Void)?
    let imageView = NSImageView()
    private var downMouse = NSPoint.zero
    private var downOrigin = NSPoint.zero
    private var dragged = false
    private var tracking: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        // Rand rundherum, damit Hüpfen und Vergrößern nicht abgeschnitten werden
        imageView.frame = NSRect(x: 8, y: 4, width: bounds.width - 16, height: bounds.height - 30)
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.wantsLayer = true
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.shadowOffset = NSSize(width: 0, height: -2)
        shadow.shadowBlurRadius = 5
        imageView.shadow = shadow
        addSubview(imageView)
        toolTip = "Klassen-Timer zeigen (Klick) · verschieben (ziehen) · Menü und Beenden (Rechtsklick)"
    }

    required init?(coder: NSCoder) { return nil }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // Alle Klicks landen hier, nicht im Bild
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }

    override func mouseDown(with event: NSEvent) {
        downMouse = NSEvent.mouseLocation
        downOrigin = window?.frame.origin ?? .zero
        dragged = false
    }

    override func mouseDragged(with event: NSEvent) {
        let p = NSEvent.mouseLocation
        let dx = p.x - downMouse.x, dy = p.y - downMouse.y
        if !dragged && abs(dx) < 4 && abs(dy) < 4 { return }
        dragged = true
        window?.setFrameOrigin(NSPoint(x: downOrigin.x + dx, y: downOrigin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        if dragged {
            if let o = window?.frame.origin { onMoved?(o) }
        } else {
            onClick?()
        }
    }

    override func rightMouseDown(with event: NSEvent) { onRightClick?(event) }

    // MARK: Maus darüber: Eule wird etwas größer und wackelt freundlich

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    /// Transformation um einen Punkt unten in der Mitte des Bildes (die Füße)
    private func aroundFeet(_ t: CATransform3D) -> CATransform3D {
        let cx = imageView.bounds.midX, cy = imageView.bounds.height * 0.08
        return CATransform3DConcat(CATransform3DConcat(CATransform3DMakeTranslation(-cx, -cy, 0), t),
                                   CATransform3DMakeTranslation(cx, cy, 0))
    }

    private func grown(_ angle: CGFloat) -> CATransform3D {
        aroundFeet(CATransform3DConcat(CATransform3DMakeRotation(angle, 0, 0, 1), CATransform3DMakeScale(1.12, 1.12, 1)))
    }

    override func mouseEntered(with event: NSEvent) {
        guard let layer = imageView.layer else { return }
        window?.alphaValue = 1
        layer.transform = grown(0)
        let wobble = CAKeyframeAnimation(keyPath: "transform")
        let angles: [CGFloat] = [0, 0.16, -0.13, 0.09, -0.05, 0, 0]
        wobble.values = angles.map { NSValue(caTransform3D: grown($0)) }
        wobble.keyTimes = [0, 0.1, 0.22, 0.34, 0.46, 0.56, 1]
        wobble.duration = 1.6
        wobble.repeatCount = .infinity
        layer.add(wobble, forKey: "wobble")
    }

    override func mouseExited(with event: NSEvent) { resetPose() }

    /// Zurück in die Ruhehaltung (auch wenn die Maus beim Verschwinden noch darüber war)
    func resetPose() {
        guard let layer = imageView.layer else { return }
        layer.removeAllAnimations()
        layer.transform = CATransform3DIdentity
        window?.alphaValue = 0.95
    }

    /// Kleiner Hüpfer, danach geht es weiter.
    func hop(then done: @escaping () -> Void) {
        if let layer = imageView.layer {
            let a = CAKeyframeAnimation(keyPath: "transform.translation.y")
            a.values = [0, 18, 0, 8, 0]
            a.keyTimes = [0, 0.3, 0.55, 0.78, 1]
            a.duration = 0.5
            layer.add(a, forKey: "hop")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { done() }
    }
}

enum Placement: Int {
    case topRight, topLeft, bottomRight, bottomLeft, leftHalf, rightHalf, full, center
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate,
                         WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKDownloadDelegate {

    var window: TimerPanel!
    var webView: WKWebView!
    var statusItem: NSStatusItem!
    var loadedFallback = false
    var awakeActivity: NSObjectProtocol?
    var frameBeforeBig: NSRect?
    let defaults = UserDefaults.standard
    var buddy: BuddyPanel!
    var buddyView: BuddyView!
    var buddyTimer: Timer?
    var pinnedFront = false
    var timerRunning = false      // meldet die Web-App: läuft ein Timer oder die Stecknadelstille?
    var groupsUnsaved = false     // meldet die Web-App: Gruppeneinteilung noch nicht kopiert/gesichert
    var userHidden = false        // bewusst über die Menüleisten-Eule versteckt → keine Rand-Eule
    var clickMonitor: Any?
    var lastBuddyState: Bool?

    // MARK: Protokoll (nur lokal: ~/Library/Logs/Klassen-Timer.log, hilft bei der Fehlersuche)

    lazy var logURL: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/Klassen-Timer.log")

    func log(_ msg: String) {
        let line = ISO8601DateFormatter().string(from: Date()) + "  " + msg + "\n"
        guard let data = line.data(using: .utf8) else { return }
        if let h = try? FileHandle(forWritingTo: logURL) {
            h.seekToEndOfFile()
            h.write(data)
            try? h.close()
        } else {
            try? data.write(to: logURL)
        }
    }

    func startLog() {
        if let attrs = try? FileManager.default.attributesOfItem(atPath: logURL.path),
           let size = attrs[.size] as? NSNumber, size.intValue > 200_000 {
            try? FileManager.default.removeItem(at: logURL)
        }
        let info = Bundle.main.infoDictionary
        let version = (info?["CFBundleShortVersionString"] as? String) ?? "?"
        log("Start: Klassen-Timer \(version), macOS \(ProcessInfo.processInfo.operatingSystemVersionString), "
            + "immer vorn: \(alwaysOnTop), über Vollbild: \(overFullscreen), Eule: \(showBuddy)")
    }

    @objc func showLog() {
        log("Protokoll geöffnet")
        NSWorkspace.shared.activateFileViewerSelecting([logURL])
    }

    // MARK: Einstellungen

    var alwaysOnTop: Bool {
        get { defaults.object(forKey: "alwaysOnTop") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "alwaysOnTop"); applyWindowBehavior() }
    }
    var showBuddy: Bool {
        get { defaults.object(forKey: "showBuddy") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "showBuddy"); refreshMenus(); updateBuddy() }
    }
    var overFullscreen: Bool {
        get { defaults.object(forKey: "overFullscreen") as? Bool ?? true }
        set {
            defaults.set(newValue, forKey: "overFullscreen")
            applyActivationPolicy()
            applyWindowBehavior()
            showWindow()
        }
    }

    // MARK: Start

    func applicationDidFinishLaunching(_ notification: Notification) {
        startLog()
        buildMainMenu()
        buildWindow()
        buildStatusItem()
        buildBuddy()
        applyActivationPolicy()
        applyWindowBehavior()
        showWindow()
        scheduleBuddyUpdate()
        scheduleUpdateChecks()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    // MARK: Fenster

    func buildWindow() {
        let content = WKUserContentController()
        content.add(self, name: "kt")

        let config = WKWebViewConfiguration()
        config.userContentController = content
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()

        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 700), configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.customUserAgent = nil

        window = TimerPanel(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Klassen-Timer"
        window.contentView = webView
        window.minSize = NSSize(width: 320, height: 220)
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.isFloatingPanel = false
        window.becomesKeyOnlyIfNeeded = false
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("KlassenTimerFenster")

        webView.load(URLRequest(url: remoteURL, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 8))
    }

    /// App nach vorn holen. Seit macOS 14 ist `NSApp.activate()` nur noch eine höfliche Bitte,
    /// die Apps wie Browser oder Claude (Chromium/Electron) oft ablehnen. Darum zusätzlich der
    /// ältere, durchsetzungsstärkere Weg – der funktioniert weiterhin.
    func activateApp() {
        if #available(macOS 14.0, *) { NSApp.activate() }
        NSApp.activate(ignoringOtherApps: true)
        NSRunningApplication.current.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
    }

    func showWindow() {
        userHidden = false
        activateApp()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(webView)
    }

    /// Holt den Timer nach vorn: Er wird auf die schwebende Ebene gelegt (wie bei „Immer im Vordergrund“)
    /// und bleibt dort, bis außerhalb des Klassen-Timers geklickt wird. So klappt es auch, wenn macOS
    /// der App das Aktivieren verweigert.
    func bringTimerToFront() {
        if window.isMiniaturized { window.deminiaturize(nil) }
        userHidden = false
        pinnedFront = true
        // Vorübergehend über allem und auf dem gerade sichtbaren Schreibtisch (auch über Vollbild-Apps),
        // damit der Timer selbst dann erscheint, wenn macOS das Aktivieren verweigert.
        window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 2)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.orderFrontRegardless()
        activateApp()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(webView)
        log("Eule geklickt: Timer nach vorn gelegt (App aktiv=\(NSApp.isActive), Timer sichtbar=\(window.isVisible))")
        // Zweiter Versuch, falls die andere App den Fokus beim ersten Mal nicht abgegeben hat
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self = self, self.pinnedFront, !NSApp.isActive else { return }
            self.window.orderFrontRegardless()
            self.activateApp()
            self.window.makeKeyAndOrderFront(nil)
            self.log("Zweiter Versuch: App aktiv=\(NSApp.isActive)")
        }
        if clickMonitor == nil {
            clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                self?.releasePinnedFront()
            }
        }
        scheduleBuddyUpdate()
    }

    /// Klick in eine andere App: Timer wieder auf seine normale Ebene.
    func releasePinnedFront() {
        guard pinnedFront else { return }
        pinnedFront = false
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        applyWindowBehavior()
        log("Klick in andere App: Timer wieder auf normaler Ebene")
        scheduleBuddyUpdate()
    }

    @objc func toggleWindow() {
        if window.isVisible && window.isOnActiveSpace {
            userHidden = true
            window.orderOut(nil)
            scheduleBuddyUpdate()
        } else {
            showWindow()
        }
    }

    /// Roter Knopf = Klassen-Timer beenden. Läuft gerade etwas, wird vorher nachgefragt.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        quitApp(nil)
        return false
    }

    @objc func quitApp(_ sender: Any?) {
        if timerRunning || groupsUnsaved {
            activateApp()
            let alert = NSAlert()
            alert.messageText = "Klassen-Timer beenden?"
            var text: [String] = []
            if groupsUnsaved {
                text.append("Die Gruppeneinteilung wird nicht gespeichert und ist nach dem Beenden weg. "
                    + "Vorher im Reiter „Gruppen“ kopieren oder als Excel bzw. PDF sichern.")
            }
            if timerRunning {
                text.append("Es läuft gerade ein Timer oder die Stecknadelstille. Gesammelte Stecknadel-Zeit bleibt gespeichert.")
            }
            alert.informativeText = text.joined(separator: "\n\n")
            alert.addButton(withTitle: "Beenden")
            alert.addButton(withTitle: "Abbrechen")
            if alert.runModal() != .alertFirstButtonReturn { return }
        }
        log("Beendet")
        buddy?.orderOut(nil)
        NSApp.terminate(nil)
    }

    /// Ohne Dock-Symbol (Zubehör-App) darf das Fenster auch über Vollbild-Apps erscheinen.
    func applyActivationPolicy() {
        NSApp.setActivationPolicy(overFullscreen ? .accessory : .regular)
    }

    func applyWindowBehavior() {
        window.level = (alwaysOnTop || pinnedFront) ? .floating : .normal
        if overFullscreen {
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        } else {
            window.collectionBehavior = [.managed, .fullScreenNone]
        }
        refreshMenus()
    }

    func place(_ p: Placement) {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let v = screen.visibleFrame
        let w = max(440, (v.width * 0.30).rounded())
        let h = max(280, (v.height * 0.32).rounded())
        let m: CGFloat = 12
        var f: NSRect
        switch p {
        case .topRight:    f = NSRect(x: v.maxX - w - m, y: v.maxY - h - m, width: w, height: h)
        case .topLeft:     f = NSRect(x: v.minX + m, y: v.maxY - h - m, width: w, height: h)
        case .bottomRight: f = NSRect(x: v.maxX - w - m, y: v.minY + m, width: w, height: h)
        case .bottomLeft:  f = NSRect(x: v.minX + m, y: v.minY + m, width: w, height: h)
        case .leftHalf:    f = NSRect(x: v.minX, y: v.minY, width: (v.width / 2).rounded(), height: v.height)
        case .rightHalf:   f = NSRect(x: v.midX, y: v.minY, width: (v.width / 2).rounded(), height: v.height)
        case .full:        f = v
        case .center:
            let cw = (v.width * 0.7).rounded(), ch = (v.height * 0.7).rounded()
            f = NSRect(x: v.midX - cw / 2, y: v.midY - ch / 2, width: cw, height: ch)
        }
        if p != .full { frameBeforeBig = nil }
        window.setFrame(f, display: true, animate: true)
        showWindow()
    }

    @objc func placeFromMenu(_ sender: NSMenuItem) {
        if let p = Placement(rawValue: sender.tag) { place(p) }
    }

    func toggleBig() {
        if let old = frameBeforeBig {
            frameBeforeBig = nil
            window.setFrame(old, display: true, animate: true)
        } else {
            frameBeforeBig = window.frame
            place(.full)
            frameBeforeBig = frameBeforeBig ?? window.frame
        }
    }

    // MARK: Schwebende Eule, wenn der Timer verdeckt ist

    func buildBuddy() {
        let size = NSSize(width: 90, height: 117)
        // Nicht aktivierend: Die Eule darf erscheinen, ohne der anderen App den Fokus zu nehmen.
        buddy = BuddyPanel(contentRect: NSRect(origin: .zero, size: size),
                           styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered, defer: false)
        buddy.isOpaque = false
        buddy.backgroundColor = .clear
        buddy.hasShadow = false
        buddy.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        buddy.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        buddy.hidesOnDeactivate = false
        buddy.canHide = false
        buddy.isReleasedWhenClosed = false
        buddy.isFloatingPanel = true
        buddy.alphaValue = 0.95

        buddyView = BuddyView(frame: NSRect(origin: .zero, size: size))
        if let img = Bundle.main.image(forResource: "owl-buddy") {
            buddyView.imageView.image = img
        } else {
            buddyView.imageView.image = NSImage(size: size, flipped: false) { rect in
                ("🦉" as NSString).draw(in: rect, withAttributes: [.font: NSFont.systemFont(ofSize: 58)])
                return true
            }
        }
        buddyView.onClick = { [weak self] in self?.buddyClicked() }
        buddyView.onMoved = { [weak self] origin in
            self?.defaults.set(NSStringFromPoint(origin), forKey: "buddyOrigin")
        }
        buddyView.onRightClick = { [weak self] event in
            guard let self = self else { return }
            NSMenu.popUpContextMenu(self.buildOwlMenu(), with: event, for: self.buddyView)
        }
        buddy.contentView = buddyView
        buddy.setFrameOrigin(buddyStartOrigin(size))

        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(scheduleBuddyUpdate),
                       name: NSWindow.didChangeOcclusionStateNotification, object: window)
        nc.addObserver(self, selector: #selector(scheduleBuddyUpdate),
                       name: NSApplication.didResignActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(scheduleBuddyUpdate),
                       name: NSApplication.didBecomeActiveNotification, object: nil)
        let wc = NSWorkspace.shared.notificationCenter
        wc.addObserver(self, selector: #selector(scheduleBuddyUpdate),
                       name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        wc.addObserver(self, selector: #selector(scheduleBuddyUpdate),
                       name: NSWorkspace.didActivateApplicationNotification, object: nil)
        // Sicherheitsnetz, falls eine Benachrichtigung ausbleibt
        buddyTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.updateBuddy()
        }
    }

    /// Gespeicherte Position, sonst rechter Rand im unteren Drittel.
    func buddyStartOrigin(_ size: NSSize) -> NSPoint {
        if let saved = defaults.string(forKey: "buddyOrigin") {
            let p = NSPointFromString(saved)
            let center = NSPoint(x: p.x + size.width / 2, y: p.y + size.height / 2)
            if NSScreen.screens.contains(where: { $0.frame.contains(center) }) { return p }
        }
        let v = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSPoint(x: v.maxX - size.width - 8, y: v.minY + (v.height * 0.22).rounded())
    }

    func timerIsVisible() -> Bool {
        guard window.isVisible, window.isOnActiveSpace else { return false }
        return window.occlusionState.contains(.visible)
    }

    @objc func scheduleBuddyUpdate() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in self?.updateBuddy() }
    }

    func updateBuddy() {
        guard let buddy = buddy else { return }
        let want = showBuddy && !userHidden && !pinnedFront && !timerIsVisible()
        if want != lastBuddyState {
            lastBuddyState = want
            log("Eule \(want ? "zeigen" : "verstecken"): Timer sichtbar=\(window.isVisible), "
                + "minimiert=\(window.isMiniaturized), auf diesem Space=\(window.isOnActiveSpace), "
                + "nicht verdeckt=\(window.occlusionState.contains(.visible)), App aktiv=\(NSApp.isActive), "
                + "Eulen-Fenster sichtbar=\(buddy.isVisible), Position=\(NSStringFromPoint(buddy.frame.origin))")
        }
        if want && !buddy.isVisible {
            buddyView.resetPose()
            buddy.alphaValue = 0
            buddy.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.35
                buddy.animator().alphaValue = 0.95
            }
        } else if !want && buddy.isVisible {
            buddy.orderOut(nil)
        }
    }

    /// Sofort reagieren – noch während der Klick verarbeitet wird. Nur dann erlaubt macOS
    /// zuverlässig, dass der Timer der gerade aktiven App (Browser, Claude …) den Fokus abnimmt.
    /// Der Hüpfer der Eule läuft nur noch als Rückmeldung nebenher.
    func buddyClicked() {
        bringTimerToFront()
        buddyView.hop {}
    }

    @objc func toggleBuddy() { showBuddy.toggle() }

    // MARK: Menüleiste (Eule)

    func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            if let img = Bundle.main.image(forResource: "statusbar-owl") {
                img.size = NSSize(width: 20, height: 20)
                button.image = img
            } else {
                button.title = "🦉"
            }
            button.toolTip = "Klassen-Timer – Klick: zeigen/verstecken · Rechtsklick: Menü"
            button.target = self
            button.action = #selector(statusClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc func statusClicked(_ sender: Any?) {
        guard let event = NSApp.currentEvent else { toggleWindow(); return }
        let wantsMenu = event.type == .rightMouseUp
            || event.modifierFlags.contains(.control)
            || event.modifierFlags.contains(.option)
        if wantsMenu {
            statusItem.menu = buildOwlMenu()
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggleWindow()
        }
    }

    func placementMenu() -> NSMenu {
        let menu = NSMenu(title: "Position")
        let entries: [(String, Placement, String)] = [
            ("Ecke oben rechts", .topRight, "1"),
            ("Ecke oben links", .topLeft, "2"),
            ("Ecke unten rechts", .bottomRight, "3"),
            ("Ecke unten links", .bottomLeft, "4"),
            ("Rechte Hälfte", .rightHalf, "5"),
            ("Linke Hälfte", .leftHalf, "6"),
            ("Mitte", .center, "7"),
            ("Ganzer Bildschirm", .full, "8"),
        ]
        for (title, p, key) in entries {
            let item = NSMenuItem(title: title, action: #selector(placeFromMenu(_:)), keyEquivalent: key)
            item.keyEquivalentModifierMask = [.command, .option]
            item.tag = p.rawValue
            item.target = self
            menu.addItem(item)
        }
        return menu
    }

    func optionItems() -> [NSMenuItem] {
        let top = NSMenuItem(title: "Immer im Vordergrund", action: #selector(toggleTop), keyEquivalent: "")
        top.target = self
        top.state = alwaysOnTop ? .on : .off
        let fs = NSMenuItem(title: "Auch über Vollbild-Apps (ohne Dock-Symbol)", action: #selector(toggleFullscreenApps), keyEquivalent: "")
        fs.target = self
        fs.state = overFullscreen ? .on : .off
        let owl = NSMenuItem(title: "Eule am Rand zeigen, wenn der Timer verdeckt ist", action: #selector(toggleBuddy), keyEquivalent: "")
        owl.target = self
        owl.state = showBuddy ? .on : .off
        return [top, fs, owl]
    }

    func buildOwlMenu() -> NSMenu {
        let menu = NSMenu()
        let show = NSMenuItem(title: window.isVisible ? "Timer verstecken" : "Timer zeigen", action: #selector(toggleWindow), keyEquivalent: "")
        show.target = self
        menu.addItem(show)
        menu.addItem(.separator())
        let pos = NSMenuItem(title: "Position", action: nil, keyEquivalent: "")
        pos.submenu = placementMenu()
        menu.addItem(pos)
        menu.addItem(.separator())
        optionItems().forEach { menu.addItem($0) }
        menu.addItem(.separator())
        let reload = NSMenuItem(title: "Neu laden", action: #selector(reloadPage), keyEquivalent: "")
        reload.target = self
        menu.addItem(reload)
        let upd = NSMenuItem(title: "Nach Updates suchen …", action: #selector(checkForUpdatesFromMenu), keyEquivalent: "")
        upd.target = self
        menu.addItem(upd)
        let logItem = NSMenuItem(title: "Protokoll anzeigen (für Fehlersuche)", action: #selector(showLog), keyEquivalent: "")
        logItem.target = self
        menu.addItem(logItem)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Klassen-Timer beenden", action: #selector(quitApp(_:)), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        return menu
    }

    @objc func toggleTop() { alwaysOnTop.toggle() }
    @objc func toggleFullscreenApps() { overFullscreen.toggle() }
    @objc func reloadPage() {
        loadedFallback = false
        webView.load(URLRequest(url: remoteURL, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 8))
    }

    // MARK: Hauptmenü (für ⌘Q, Kopieren/Einfügen, Positionen)

    var optionsMenu: NSMenu?

    func buildMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "Über Klassen-Timer", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""))
        let upd = NSMenuItem(title: "Nach Updates suchen …", action: #selector(checkForUpdatesFromMenu), keyEquivalent: "")
        upd.target = self
        appMenu.addItem(upd)
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "Klassen-Timer ausblenden", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        let quit = NSMenuItem(title: "Klassen-Timer beenden", action: #selector(quitApp(_:)), keyEquivalent: "q")
        quit.target = self
        appMenu.addItem(quit)
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Bearbeiten")
        edit.addItem(NSMenuItem(title: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z"))
        edit.addItem(NSMenuItem(title: "Wiederholen", action: Selector(("redo:")), keyEquivalent: "Z"))
        edit.addItem(.separator())
        edit.addItem(NSMenuItem(title: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        edit.addItem(NSMenuItem(title: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        edit.addItem(NSMenuItem(title: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        edit.addItem(NSMenuItem(title: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.submenu = edit
        main.addItem(editItem)

        let winItem = NSMenuItem()
        let win = NSMenu(title: "Fenster")
        let pos = NSMenuItem(title: "Position", action: nil, keyEquivalent: "")
        pos.submenu = placementMenu()
        win.addItem(pos)
        win.addItem(.separator())
        win.addItem(NSMenuItem(title: "Minimieren", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        let hide = NSMenuItem(title: "Timer verstecken", action: #selector(toggleWindow), keyEquivalent: "w")
        hide.target = self
        win.addItem(hide)
        let reload = NSMenuItem(title: "Neu laden", action: #selector(reloadPage), keyEquivalent: "r")
        reload.keyEquivalentModifierMask = [.command, .shift]
        reload.target = self
        win.addItem(reload)
        win.addItem(.separator())
        let opts = NSMenu()
        optionsMenu = opts
        let optsItem = NSMenuItem(title: "Optionen", action: nil, keyEquivalent: "")
        optsItem.submenu = opts
        win.addItem(optsItem)
        winItem.submenu = win
        main.addItem(winItem)

        NSApp.mainMenu = main
        refreshMenus()
    }

    func refreshMenus() {
        guard let opts = optionsMenu else { return }
        opts.removeAllItems()
        optionItems().forEach { opts.addItem($0) }
    }

    // MARK: Updates der Mac-App

    var updating = false
    var updateTimer: Timer?

    /// Stand der Mac-Hülle (zählt beim Bauen automatisch die Änderungen im Ordner mac/)
    var shellVersion: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "KTShellVersion") as? String ?? "") ?? 0
    }

    /// Kurz nach dem Start und danach stündlich nachsehen; gefragt wird höchstens einmal am Tag.
    func scheduleUpdateChecks() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in self?.checkForUpdates(manual: false) }
        updateTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            self?.checkForUpdates(manual: false)
        }
    }

    @objc func checkForUpdatesFromMenu() { checkForUpdates(manual: true) }

    func checkForUpdates(manual: Bool) {
        guard !updating else { return }
        if !manual {
            if timerRunning { return }
            if let last = defaults.object(forKey: "updateLastPrompt") as? Date,
               Date().timeIntervalSince(last) < 20 * 3600 { return }
        }
        guard let url = URL(string: updateBase + "version.json") else { return }
        let req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        URLSession.shared.dataTask(with: req) { [weak self] data, response, _ in
            var remote: Int?
            if (response as? HTTPURLResponse)?.statusCode == 200, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                remote = (json["shell"] as? NSNumber)?.intValue
            }
            DispatchQueue.main.async { self?.handleUpdateInfo(remote, manual: manual) }
        }.resume()
    }

    func handleUpdateInfo(_ remote: Int?, manual: Bool) {
        guard let remote = remote else {
            log("Update-Prüfung: keine Angabe erhalten")
            if manual { infoAlert("Keine Verbindung", "Ob es eine neue Version gibt, konnte gerade nicht geprüft werden. Besteht eine Internetverbindung?") }
            return
        }
        log("Update-Prüfung: installiert \(shellVersion), verfügbar \(remote)")
        guard remote > shellVersion else {
            if manual { infoAlert("Alles aktuell", "Du hast die neueste Version des Klassen-Timers.") }
            return
        }
        if !manual && timerRunning { return }
        defaults.set(Date(), forKey: "updateLastPrompt")
        activateApp()
        let alert = NSAlert()
        alert.messageText = "Neue Version des Klassen-Timers"
        alert.informativeText = "Für die Mac-App gibt es eine neue Version. Jetzt aktualisieren?\n\n"
            + "Das dauert nur ein paar Sekunden, danach startet der Klassen-Timer neu. "
            + "Gesammelte Stecknadel-Zeit, Gutscheine und Einstellungen bleiben erhalten."
            + (timerRunning ? "\n\nAchtung: Ein gerade laufender Timer wird dabei beendet." : "")
            + (groupsUnsaved ? "\n\nAchtung: Die Gruppeneinteilung ist noch nicht gesichert und geht dabei verloren." : "")
        alert.addButton(withTitle: "Jetzt aktualisieren")
        alert.addButton(withTitle: "Später")
        if alert.runModal() == .alertFirstButtonReturn { installUpdate(expected: remote) }
    }

    func infoAlert(_ title: String, _ text: String) {
        activateApp()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    /// Kann nicht selbst aktualisiert werden → Download-Seite anbieten.
    func updateFallback(_ reason: String) {
        updating = false
        log("Update nicht möglich: \(reason)")
        activateApp()
        let alert = NSAlert()
        alert.messageText = "Update bitte von Hand installieren"
        alert.informativeText = reason + "\n\nAuf der Download-Seite die Datei „Klassen-Timer-Mac.zip“ laden, entpacken "
            + "und „Klassen-Timer.app“ in den Ordner Programme ziehen."
        alert.addButton(withTitle: "Download-Seite öffnen")
        alert.addButton(withTitle: "Abbrechen")
        if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(releasesPage) }
    }

    @discardableResult
    func runTool(_ path: String, _ args: [String]) throws -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        return p.terminationStatus
    }

    func installUpdate(expected: Int) {
        let appURL = Bundle.main.bundleURL
        let fm = FileManager.default
        if appURL.path.contains("/AppTranslocation/") {
            updateFallback("Der Klassen-Timer läuft gerade nicht aus dem Ordner Programme (z. B. direkt aus „Downloads“).")
            return
        }
        if !fm.isWritableFile(atPath: appURL.deletingLastPathComponent().path) {
            updateFallback("Für den Ordner, in dem der Klassen-Timer liegt, fehlen die Schreibrechte.")
            return
        }
        guard let zipURL = URL(string: updateBase + "Klassen-Timer-Mac.zip") else { return }
        updating = true
        log("Update: lade Version \(expected)")
        let req = URLRequest(url: zipURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 180)
        URLSession.shared.downloadTask(with: req) { [weak self] tmp, response, _ in
            guard let self = self else { return }
            // Die geladene Datei muss hier sofort weggeschoben werden, danach löscht macOS sie.
            let result: Result<URL, UpdateError>
            do {
                guard let tmp = tmp, (response as? HTTPURLResponse)?.statusCode == 200 else {
                    throw UpdateError("Die neue Version konnte nicht geladen werden.")
                }
                let work = fm.temporaryDirectory.appendingPathComponent("kt-update-" + UUID().uuidString, isDirectory: true)
                try fm.createDirectory(at: work, withIntermediateDirectories: true)
                let zip = work.appendingPathComponent("update.zip")
                try fm.moveItem(at: tmp, to: zip)
                guard try self.runTool("/usr/bin/ditto", ["-x", "-k", zip.path, work.path]) == 0 else {
                    throw UpdateError("Die geladene Datei ließ sich nicht entpacken.")
                }
                let newApp = work.appendingPathComponent("Klassen-Timer.app", isDirectory: true)
                let info = NSDictionary(contentsOf: newApp.appendingPathComponent("Contents/Info.plist"))
                let id = info?["CFBundleIdentifier"] as? String
                let ver = Int(info?["KTShellVersion"] as? String ?? "") ?? 0
                guard id == Bundle.main.bundleIdentifier, ver >= expected else {
                    throw UpdateError("Die geladene Datei ist nicht die erwartete Version.")
                }
                guard try self.runTool("/usr/bin/codesign", ["--verify", "--deep", newApp.path]) == 0 else {
                    throw UpdateError("Die geladene App ist beschädigt.")
                }
                try? self.runTool("/usr/bin/xattr", ["-dr", "com.apple.quarantine", newApp.path])
                result = .success(newApp)
            } catch let e as UpdateError {
                result = .failure(e)
            } catch {
                result = .failure(UpdateError("Beim Vorbereiten des Updates ist ein Fehler aufgetreten."))
            }
            DispatchQueue.main.async {
                switch result {
                case .success(let newApp): self.finishUpdate(newApp: newApp, appURL: appURL)
                case .failure(let e): self.updateFallback(e.text)
                }
            }
        }.resume()
    }

    /// Alte App durch die neue ersetzen und neu starten.
    func finishUpdate(newApp: URL, appURL: URL) {
        do {
            _ = try FileManager.default.replaceItemAt(appURL, withItemAt: newApp)
        } catch {
            updateFallback("Die App konnte nicht ersetzt werden (\(error.localizedDescription)).")
            return
        }
        log("Update installiert, starte neu")
        let pid = ProcessInfo.processInfo.processIdentifier
        let path = appURL.path.replacingOccurrences(of: "'", with: "'\\''")
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done; /usr/bin/open '\(path)'"]
        try? relaunch.run()
        buddy?.orderOut(nil)
        NSApp.terminate(nil)
    }

    // MARK: Nachrichten aus der Web-App

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "fullscreen":
            toggleBig()
        case "running":
            timerRunning = body["value"] as? Bool ?? false
            setKeepAwake(timerRunning)
        case "print":
            printPage()
        case "unsaved":
            groupsUnsaved = body["value"] as? Bool ?? false
        default:
            break
        }
    }

    /// Druckdialog für die Web-App (z. B. Gruppeneinteilung). Dort gibt es unten links „PDF → Als PDF sichern“.
    func printPage() {
        let info = NSPrintInfo.shared.copy() as! NSPrintInfo
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        let op = webView.printOperation(with: info)
        op.showsPrintPanel = true
        op.showsProgressPanel = true
        op.jobTitle = "Klassen-Timer – Gruppen"
        // Ohne Größe druckt WKWebView leere Seiten
        op.view?.frame = webView.bounds
        log("Drucken geöffnet")
        op.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
    }

    /// Verhindert, dass der Bildschirm ausgeht, solange ein Timer läuft.
    func setKeepAwake(_ on: Bool) {
        if on, awakeActivity == nil {
            awakeActivity = ProcessInfo.processInfo.beginActivity(
                options: [.idleDisplaySleepDisabled, .userInitiated],
                reason: "Klassen-Timer läuft")
        } else if !on, let a = awakeActivity {
            ProcessInfo.processInfo.endActivity(a)
            awakeActivity = nil
        }
    }

    // MARK: Laden, Offline-Kopie

    func loadFallback() {
        guard !loadedFallback,
              let dir = Bundle.main.resourceURL?.appendingPathComponent("web", isDirectory: true) else { return }
        loadedFallback = true
        webView.loadFileURL(dir.appendingPathComponent("index.html"), allowingReadAccessTo: dir)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { loadFallback() }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { loadFallback() }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        window.makeFirstResponder(webView)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        reloadPage()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
            return
        }
        // Fremde Links im normalen Browser öffnen
        if let url = navigationAction.request.url,
           navigationAction.navigationType == .linkActivated,
           let scheme = url.scheme, scheme == "http" || scheme == "https",
           url.host != remoteURL.host {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.isForMainFrame,
           let http = navigationResponse.response as? HTTPURLResponse,
           http.statusCode >= 400, !loadedFallback {
            decisionHandler(.cancel)
            DispatchQueue.main.async { self.loadFallback() }
            return
        }
        decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
    }

    // MARK: Mikrofon, Dialoge, Dateien

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(type == .microphone ? .grant : .deny)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = "Klassen-Timer"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
        completionHandler()
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = "Klassen-Timer"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Abbrechen")
        completionHandler(alert.runModal() == .alertFirstButtonReturn)
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.begin { result in completionHandler(result == .OK ? panel.urls : nil) }
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedFilename
        panel.begin { result in
            guard result == .OK, let url = panel.url else { completionHandler(nil); return }
            try? FileManager.default.removeItem(at: url)
            completionHandler(url)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
