// Klassen-Timer für macOS
// Eine kleine native Hülle um die Web-App: eigenes Fenster, das über allem schwebt
// (auch über Vollbild-Apps), Eule in der Menüleiste, feste Fensterpositionen.
// Der Timer selbst ist derselbe wie auf https://totogruss-oss.github.io/Klassentimer/
// Ohne Internet wird die mitgelieferte Kopie im App-Paket geladen.

import AppKit
import WebKit

let remoteURL = URL(string: "https://totogruss-oss.github.io/Klassentimer/?app=mac")!

final class TimerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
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

    // MARK: Einstellungen

    var alwaysOnTop: Bool {
        get { defaults.object(forKey: "alwaysOnTop") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "alwaysOnTop"); applyWindowBehavior() }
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
        buildMainMenu()
        buildWindow()
        buildStatusItem()
        applyActivationPolicy()
        applyWindowBehavior()
        showWindow()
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
            styleMask: [.titled, .closable, .resizable],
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

    func showWindow() {
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(webView)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func toggleWindow() {
        if window.isVisible && window.isOnActiveSpace {
            window.orderOut(nil)
        } else {
            showWindow()
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        sender.orderOut(nil)   // Schließen versteckt nur; Beenden über Menü oder ⌘Q
        return false
    }

    /// Ohne Dock-Symbol (Zubehör-App) darf das Fenster auch über Vollbild-Apps erscheinen.
    func applyActivationPolicy() {
        NSApp.setActivationPolicy(overFullscreen ? .accessory : .regular)
    }

    func applyWindowBehavior() {
        window.level = alwaysOnTop ? .floating : .normal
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
        return [top, fs]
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
        menu.addItem(NSMenuItem(title: "Klassen-Timer beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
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
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "Klassen-Timer ausblenden", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        appMenu.addItem(NSMenuItem(title: "Klassen-Timer beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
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
        let close = NSMenuItem(title: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        win.addItem(close)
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

    // MARK: Nachrichten aus der Web-App

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "fullscreen":
            toggleBig()
        case "running":
            setKeepAwake(body["value"] as? Bool ?? false)
        default:
            break
        }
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
