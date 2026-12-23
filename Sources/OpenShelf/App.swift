import AppKit
import ShelfCore
import SwiftUI

@main
struct ShelfApp: App {
  @NSApplicationDelegateAdaptor(Delegate.self) var delegate
  var body: some Scene {
    MenuBarExtra("OpenShelf", systemImage: "tray.2.fill") {
      Button("Show Shelf") {
        delegate.model.page = 0
        delegate.show()
      }
      Button("Fransearch   ⇧⌥⌘Space") { delegate.launcher() }
      Button("Floating Basket") { delegate.show(basket: true) }
      Button("Quit OpenShelf") { NSApp.terminate(nil) }
    }
  }
}

final class Panel: NSPanel {
  override var canBecomeKey: Bool { true }
}

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
  let model = Model()
  var shelf: Panel?
  var basket: Panel?
  var shake = Shake()
  var monitor: Any?
  var shortcut: Shortcut?
  func launcher() {
    model.page = 7
    show()
  }
  var hoverTimer: Timer?
  var entered: Date?
  var outside: Date?
  var basketOutside: Date?
  var hoverOpened = false

  func hoverTick() {
    let defaults = UserDefaults.standard
    let point = NSEvent.mouseLocation
    let now = Date()
    guard NSEvent.pressedMouseButtons == 0, NSApp.modalWindow == nil else {
      outside = nil
      basketOutside = nil
      return
    }
    let edge = NSScreen.screens.contains {
      $0.frame.contains(point) && abs($0.frame.midX - point.x) < 115 && $0.frame.maxY - point.y < 7
    }
    if edge && defaults.bool(forKey: "showOnHover") && defaults.bool(forKey: "shelfEnabled")
      && shelf?.isVisible != true
    {
      entered = entered ?? now
      if now.timeIntervalSince(entered ?? now) >= defaults.double(forKey: "showOnHoverDelay") {
        show(activate: false)
        hoverOpened = true
        if defaults.bool(forKey: "enableHoverHaptic") {
          NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
      }
    } else {
      entered = nil
    }
    if let panel = shelf, hoverOpened, !edge, !panel.frame.contains(point), !panel.isKeyWindow {
      outside = outside ?? now
      if now.timeIntervalSince(outside ?? now) >= defaults.double(forKey: "autoCollapseDelay") {
        panel.orderOut(nil)
        hoverOpened = false
      }
    } else {
      outside = nil
    }
    let delay = defaults.double(forKey: "basketAutoHideDelay")
    if delay > 0, let panel = basket, panel.isVisible, !panel.frame.contains(point),
      !panel.isKeyWindow
    {
      basketOutside = basketOutside ?? now
      if now.timeIntervalSince(basketOutside ?? now) >= delay { panel.orderOut(nil) }
    } else {
      basketOutside = nil
    }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    shortcut = Shortcut { [weak self] in self?.launcher() }
    UserDefaults.standard.register(defaults: [
      "shelfEnabled": true, "showOnHover": true, "showOnHoverDelay": 0.3, "autoCollapseDelay": 0.8,
      "protectOriginals": true, "clipboardHistoryLimit": 50, "clipboardRejectDuplicates": true,
    ])
    hoverTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
      Task { @MainActor in self?.hoverTick() }
    }
    if UserDefaults.standard.bool(forKey: "shelfEnabled") { show() }
    monitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] _ in
      let point = NSEvent.mouseLocation
      guard let self, NSPasteboard(name: .drag).types?.contains(.fileURL) == true else { return }
      if self.shake.sample(x: point.x, time: ProcessInfo.processInfo.systemUptime) {
        self.show(basket: true, activate: false)
        self.basket?.setFrameTopLeftPoint(NSPoint(x: point.x - 180, y: point.y + 100))
      }
      guard UserDefaults.standard.bool(forKey: "shelfEnabled"),
        let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }),
        abs(point.x - screen.frame.midX) < 140, point.y >= screen.frame.maxY - 10
      else { return }
      self.show(activate: false)
    }
  }

  func show(basket floating: Bool = false, activate: Bool = true) {
    if !floating { hoverOpened = false }
    let panel =
      (floating ? basket : shelf)
      ?? Panel(
        contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
        backing: .buffered, defer: false)
    if panel.contentViewController == nil {
      panel.titleVisibility = .hidden
      panel.titlebarAppearsTransparent = true
      panel.isMovableByWindowBackground = true
      panel.isReleasedWhenClosed = false
      panel.hidesOnDeactivate = false
      panel.level = .floating
      panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
      panel.contentViewController = NSHostingController(
        rootView: Surface(model: model, floating: floating))
      if floating {
        basket = panel
        panel.center()
      } else {
        shelf = panel
      }
    }
    if !floating,
      let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
        ?? NSScreen.main
    {
      panel.setFrameTopLeftPoint(
        NSPoint(
          x: screen.visibleFrame.midX - panel.frame.width / 2,
          y: screen.visibleFrame.maxY))
    }
    if activate {
      NSApp.activate(ignoringOtherApps: true)
      panel.makeKeyAndOrderFront(nil)
    } else {
      model.page = 0
      panel.orderFrontRegardless()
    }
  }
}

@MainActor final class Model: ObservableObject {
  @Published var running: [String: NSRunningApplication] = [:]
  @Published var page = 0
  @Published var error: String?
  @Published var history = History()
  @Published var end: Date?
  @Published var awake: NSObjectProtocol?
  @Published var board = Board() {
    didSet {
      guard writable else { return }
      do { try board.save(to: location) } catch { self.error = error.localizedDescription }
    }
  }
  let location = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("OpenShelf/board.json")
  var writable = true
  var change = NSPasteboard.general.changeCount
  var timer: Timer?

  init() {
    if FileManager.default.fileExists(atPath: location.path) {
      do { board = try Board.load(from: location) } catch {
        writable = false
        self.error = "Could not load board. Changes are temporary."
      }
    }
    timer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] _ in
      Task { @MainActor in self?.tick() }
    }
  }

  func tick() {
    for (id, app) in running where app.isTerminated { running.removeValue(forKey: id) }
    if let end, end <= Date() {
      self.end = nil
      NSSound.beep()
    }
    let pb = NSPasteboard.general
    guard pb.changeCount != change else { return }
    change = pb.changeCount
    let defaults = UserDefaults.standard
    guard defaults.bool(forKey: "clipboardEnabled"),
      !(pb.types ?? []).contains(where: {
        [
          "org.nspasteboard.ConcealedType",
          "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType",
        ].contains($0.rawValue)
      }),
      let text = pb.string(forType: .string)
    else { return }
    history.record(
      text, limit: defaults.object(forKey: "clipboardHistoryLimit") as? Int ?? 50,
      unique: defaults.object(forKey: "clipboardRejectDuplicates") as? Bool ?? true)
  }

  func collect(_ urls: [URL]) {
    for item in urls {
      if item.pathExtension == "droplet" || item.lastPathComponent == "droplet.json" {
        do {
          let manifest = try Droplet.read(item)
          board.droplets.removeAll { $0.id == manifest.id }
          board.droplets.append(manifest)
          page = 4
        } catch { self.error = error.localizedDescription }
      } else {
        board.collect([item])
      }
    }
  }
}
