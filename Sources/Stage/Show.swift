import AppKit
import SimKit
import SwiftUI
import WebKit

final class ScreenWindow: NSWindow {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }
}
@MainActor
final class Show: NSObject, ObservableObject, NSApplicationDelegate, WKScriptMessageHandler,
  WKNavigationDelegate, WKUIDelegate, NSWindowDelegate
{
  static let assets = Bundle.main.resourceURL!.appendingPathComponent("StageWeb")
  let preview = PreviewServer()
  private var rehearsal = ""
  private var webLoaded = false
  private var activeAddress = ""
  private var activePhone = ""
  private var activeBundle = ""
  private var imageSize = CGSize(width: 1206, height: 2622)
  private var scene = 0, reviewing = false, presenting = false
  private var monitor: Any?
  private var idle: NSObjectProtocol?
  private var stage: ScreenWindow!
  private var panel: NSWindow!
  private var deck: WKWebView!
  private let browser = WKWebView(frame: .zero)
  private let phone = SimulatorScreenView(frame: NSMakeRect(0, 0, 402, 874))
  private var cover = Curtain()
  private let defaults = UserDefaults.standard
  @Published var devices: [Phone] = []
  @Published var choice = "" {
    didSet {
      if choice != oldValue { phoneMessage = phoneOK ? "기기 연결 완료" : "연결을 누르면 선택한 기기에서 앱을 엽니다." }
    }
  }
  @Published var busy = false
  @Published var useURL = false {
    didSet {
      if oldValue != useURL { loadWeb() }
    }
  }
  @Published var address = "" {
    didSet {
      if useURL && address != oldValue { webMessage = webOK ? "웹 연결 완료" : "주소를 입력하고 열기를 누르세요." }
    }
  }
  @Published var bundle = "app.olvar.dashboard" {
    didSet {
      if bundle != oldValue { phoneMessage = phoneOK ? "기기 연결 완료" : "앱 ID를 비우면 현재 화면을 그대로 연결합니다." }
    }
  }
  @Published var webMessage = "브라우저 준비 중"
  @Published var phoneMessage = "iPhone 목록을 가져오는 중"
  @Published var deckOK = false
  @Published var phoneLoaded = false
  private var selectedURL: String {
    (useURL ? address : rehearsal).trimmingCharacters(in: .whitespacesAndNewlines)
  }
  var webOK: Bool { webLoaded && activeAddress == selectedURL && !activeAddress.isEmpty }
  var phoneOK: Bool { phoneLoaded && choice == activePhone && activeBundle == bundle && !busy }
  var allReady: Bool { webOK && phoneOK && deckOK }

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    menus()
    let area = NSScreen.main!.frame
    stage = ScreenWindow(
      contentRect: area, styleMask: [.borderless], backing: .buffered, defer: false)
    stage.backgroundColor = .black
    stage.hasShadow = false
    stage.isReleasedWhenClosed = false
    stage.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    stage.level = .floating
    stage.animationBehavior = .none
    stage.acceptsMouseMovedEvents = true
    let config = WKWebViewConfiguration()
    config.userContentController.add(self, name: "deck")
    deck = WKWebView(frame: stage.contentView!.bounds, configuration: config)
    deck.underPageBackgroundColor = .black
    deck.autoresizingMask = [.width, .height]
    let page = Self.assets.appendingPathComponent("index.html")
    stage.contentView!.addSubview(deck)
    deck.loadFileURL(page, allowingReadAccessTo: Self.assets)
    browser.frame = deck.frame
    browser.autoresizingMask = [.width, .height]
    browser.navigationDelegate = self
    browser.uiDelegate = self
    browser.allowsBackForwardNavigationGestures = true
    browser.isHidden = true
    stage.contentView!.addSubview(browser)
    phone.isHidden = true
    phone.showTouchIndicators = false
    phone.wantsLayer = true
    phone.layer?.masksToBounds = true
    phone.layer?.cornerCurve = .continuous
    phone.onImageSizeChange = { [weak self] size in
      self?.imageSize = size
      self?.layoutPhone()
    }
    stage.contentView!.addSubview(phone)
    cover.wantsLayer = true
    cover.layer?.backgroundColor = NSColor.black.cgColor
    cover.frame = deck.frame
    cover.autoresizingMask = [.width, .height]
    cover.alphaValue = 0
    stage.contentView!.addSubview(cover)
    panel = NSWindow(
      contentRect: NSMakeRect(0, 0, 810, 536), styleMask: [.titled, .closable, .miniaturizable],
      backing: .buffered, defer: false)
    panel.title = "Olvar Stage"
    panel.appearance = NSAppearance(named: .darkAqua)
    panel.isReleasedWhenClosed = false
    panel.delegate = self
    panel.contentView = NSHostingView(rootView: Setup(show: self))
    panel.center()
    panel.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
      if self?.handle(e) == true { return nil }
      return e
    }
    address = defaults.string(forKey: "address") ?? ""
    bundle = defaults.string(forKey: "bundle") ?? "app.olvar.dashboard"
    preview.start { [weak self] base in
      guard let self else { return }
      self.rehearsal = base
      if !self.useURL { self.loadWeb() }
    }
    refresh()
  }
  func menus() {
    let menu = NSMenu()
    let appMenu = NSMenu()
    let edit = NSMenu(title: "편집")
    let a = NSMenuItem()
    let b = NSMenuItem()
    menu.addItem(a)
    menu.addItem(b)
    a.submenu = appMenu
    b.submenu = edit
    appMenu.addItem(
      withTitle: "Olvar Stage 종료", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    for (title, key, action) in [
      ("실행 취소", "z", "undo:"), ("잘라내기", "x", "cut:"), ("복사", "c", "copy:"), ("붙여넣기", "v", "paste:"),
      ("모두 선택", "a", "selectAll:"),
    ] {
      edit.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
    }
    NSApp.mainMenu = menu
  }
  func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }
  func applicationWillTerminate(_ n: Notification) {
    if let monitor { NSEvent.removeMonitor(monitor) }
    if let idle { ProcessInfo.processInfo.endActivity(idle) }
    phone.detach()
  }
  func refresh() {
    Task {
      let result = await Task.detached { Simulator.list() }.value
      let saved = defaults.string(forKey: "device")
      devices = result
      choice =
        result.first(where: { $0.id == choice })?.id ?? result.first(where: { $0.id == saved })?.id
        ?? result.first(where: { $0.name == "Olvar Stage Rehearsal" })?.id ?? result.first(where: {
          $0.state == "Booted"
        })?.id ?? result.first?.id ?? ""
      if choice.isEmpty { phoneMessage = "Xcode에서 iPhone 시뮬레이터를 추가하세요." }
    }
  }
  func connect() {
    guard !busy, !choice.isEmpty else { return }
    bundle = bundle.trimmingCharacters(in: .whitespacesAndNewlines)
    guard
      bundle.isEmpty
        || bundle.range(of: "^[A-Za-z0-9][A-Za-z0-9.-]*$", options: .regularExpression) != nil
    else {
      phoneMessage = "앱 ID를 확인하세요."
      return
    }
    busy = true
    phoneLoaded = false
    phone.detach()
    phoneMessage = "iPhone을 켜고 있습니다. 처음에는 1분 정도 걸립니다."
    let id = choice
    let bid = bundle
    Task {
      let error = await Task.detached { Simulator.launch(id, bid) }.value
      defer { busy = false }
      if let error {
        phoneMessage = error
        return
      }
      do {
        try phone.attach(deviceUDID: id)
        activePhone = id
        activeBundle = bid
        defaults.set(id, forKey: "device")
        defaults.set(bid, forKey: "bundle")
        phoneMessage = "연결 완료. 미리보기에서 시작 화면을 확인하세요."
        phoneLoaded = true
      } catch {
        phoneMessage = "연결 실패. Xcode와 기기 상태를 확인한 뒤 다시 연결하세요."
        NSLog("%@", error.localizedDescription)
      }
    }
  }
  func loadWeb() {
    webLoaded = false
    browser.stopLoading()
    activeAddress = selectedURL
    guard let url = URL(string: activeAddress),
      ["https", "http"].contains(url.scheme?.lowercased() ?? ""),
      url.host != nil, url.user == nil, url.password == nil
    else {
      webMessage =
        useURL ? "http:// 또는 https:// 로 시작하는 주소를 입력하세요." : "리허설 웹을 열지 못했습니다. 직접 연결을 선택하세요."
      return
    }
    if useURL && url.query == nil && url.fragment == nil {
      defaults.set(activeAddress, forKey: "address")
    }
    webMessage = "브라우저 연결 중"
    browser.load(
      URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20))
  }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    webLoaded = true
    webMessage =
      webOK
      ? (useURL ? "페이지 로드 완료. 로그인은 미리보기에서 하세요." : "이 Mac의 Olvar 웹 빌드입니다. 실제 센서와 연결되지 않습니다.")
      : "열기를 눌러 주소를 적용하세요."
  }
  func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
    failed(e)
  }
  func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { failed(e) }
  private func failed(_ e: Error) {
    if (e as NSError).code == NSURLErrorCancelled { return }
    webLoaded = false
    webMessage = "페이지를 열 수 없습니다. 주소와 서버를 확인하세요."
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
    decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void
  ) {
    if response.isForMainFrame, let http = response.response as? HTTPURLResponse,
      http.statusCode >= 400
    {
      webLoaded = false
      webMessage = "서버 응답 오류 (HTTP \(http.statusCode)). 웹 주소를 확인하세요."
      decisionHandler(.cancel)
    } else {
      decisionHandler(.allow)
    }
  }
  func webViewWebContentProcessDidTerminate(_ w: WKWebView) { w.reload() }
  func webView(
    _ view: WKWebView, createWebViewWith config: WKWebViewConfiguration,
    for action: WKNavigationAction, windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    if action.targetFrame == nil, let url = action.request.url,
      ["http", "https"].contains(url.scheme ?? "")
    {
      view.load(action.request)
    }
    return nil
  }
  func userContentController(_ controller: WKUserContentController, didReceive m: WKScriptMessage) {
    guard m.webView === deck, m.frameInfo.isMainFrame else { return }
    if m.body as? String == "ready" {
      deckOK = true
    } else if m.body as? String == "next" && presenting && scene < 6 {
      step(1)
    }
  }
  func layoutPhone() {
    guard let bounds = stage?.contentView?.bounds, imageSize.height > 0 else { return }
    let factor = min(bounds.height * 0.973 / imageSize.height, bounds.width / imageSize.width)
    let size = CGSize(width: imageSize.width * factor, height: imageSize.height * factor)
    phone.frame = NSRect(
      x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2, width: size.width,
      height: size.height)
    phone.layer?.cornerRadius = min(size.width, size.height) * 0.145
  }
  func applicationDidChangeScreenParameters(_ notification: Notification) {
    if presenting {
      stage.setFrame((stage.screen ?? NSScreen.main)!.frame, display: true)
      layoutPhone()
    }
  }
  func showScene(_ i: Int, review: Bool = false) {
    guard (0...8).contains(i) else { return }
    let fade = !presenting || (scene != i && (i == 6 || i == 7 || scene == 6 || scene == 7))
    if !presenting {
      if (i == 6 && !webOK) || (i == 7 && !phoneOK) { return }
      reviewing = review
      let screen = panel.screen ?? NSScreen.main!
      stage.setFrame(screen.frame, display: true)
      layoutPhone()
      NSApp.presentationOptions = [.autoHideMenuBar, .autoHideDock]
      idle = ProcessInfo.processInfo.beginActivity(
        options: [.idleDisplaySleepDisabled, .userInitiated], reason: "Olvar")
      presenting = true
    }
    if fade && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
      cover.alphaValue = 1
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.32
        context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        cover.animator().alphaValue = 0
      }
    }
    scene = i
    deck.evaluateJavaScript("showScene(\(i))", completionHandler: nil)
    deck.isHidden = (i == 6 || i == 7)
    phone.isHidden = i != 7
    phone.isPaused = i != 7
    browser.isHidden = i != 6
    stage.makeKeyAndOrderFront(nil)
    panel.orderOut(nil)
    if i == 7 {
      stage.makeFirstResponder(phone)
    } else if i == 6 {
      stage.makeFirstResponder(browser)
    } else {
      stage.makeFirstResponder(deck)
      NSCursor.setHiddenUntilMouseMoves(true)
    }
  }
  func leave() {
    presenting = false
    if let idle {
      ProcessInfo.processInfo.endActivity(idle)
      self.idle = nil
    }
    NSApp.presentationOptions = []
    phone.isPaused = true
    panel.makeKeyAndOrderFront(nil)
    stage.orderOut(nil)
  }
  func step(_ d: Int) {
    var next = scene + d
    while (next == 6 && (reviewing || !webOK)) || (next == 7 && (reviewing || !phoneOK)) {
      next += d
    }
    if next != scene && (0...8).contains(next) { showScene(next) }
  }
  func handle(_ e: NSEvent) -> Bool {
    guard presenting && stage.isKeyWindow else { return false }
    let command = e.modifierFlags.contains(.command)
    let shift = e.modifierFlags.contains(.shift)
    let code = e.keyCode
    let live = scene == 6 || scene == 7
    if code == 53 {
      leave()
      return true
    }
    if command {
      switch code {
      case 36, 76:
        if !e.isARepeat { step(shift ? -1 : 1) }
        return true
      case 18:
        showScene(0)
        return true
      case 19:
        if webOK { showScene(6) }
        return true
      case 20:
        if phoneOK { showScene(7) }
        return true
      case 21:
        showScene(8)
        return true
      case 125, 126:
        guard scene == 7 else { return false }
        if !e.isARepeat {
          let down = code == 125
          let start = CGPoint(x: 0.5, y: down ? (shift ? 0.08 : 0.32) : 0.76)
          let end = CGPoint(x: 0.5, y: down ? 0.90 : 0.24)
          phone.swipe(normalizedFrom: start, to: end, duration: 0.21)
        }
        return true
      case 15 where scene == 6:
        browser.reload()
        return true
      case 24 where scene == 6:
        browser.pageZoom = min(browser.pageZoom + 0.1, 2.2)
        return true
      case 27 where scene == 6:
        browser.pageZoom = max(browser.pageZoom - 0.1, 0.6)
        return true
      case 29 where scene == 6:
        browser.pageZoom = 1
        return true
      default: return false
      }
    }
    if code == 121 || code == 116 {
      if !e.isARepeat { step(code == 121 ? 1 : -1) }
      return true
    }
    if live { return false }
    if !e.isARepeat {
      switch code {
      case 124, 125, 49, 36, 76: step(1)
      case 123, 126, 51: step(-1)
      case 115: showScene(0)
      case 119: showScene(8)
      default: break
      }
    }
    return true
  }
}

final class Curtain: NSView {
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
