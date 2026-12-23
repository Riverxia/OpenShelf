import Carbon.HIToolbox
import ShelfCore
import SwiftUI

@MainActor final class Shortcut {
  var key: EventHotKeyRef?
  var handler: EventHandlerRef?
  let action: () -> Void
  init(_ action: @escaping () -> Void) {
    self.action = action
    var event = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        guard let context, let event else { return OSStatus(eventNotHandledErr) }
        var hot = EventHotKeyID()
        guard
          GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
            MemoryLayout<EventHotKeyID>.size, nil, &hot) == noErr, hot.signature == 0x4F53_484C
        else { return OSStatus(eventNotHandledErr) }
        let shortcut = Unmanaged<Shortcut>.fromOpaque(context).takeUnretainedValue()
        DispatchQueue.main.async { shortcut.action() }
        return noErr
      }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
    RegisterEventHotKey(
      UInt32(kVK_Space), UInt32(cmdKey | optionKey | shiftKey),
      EventHotKeyID(signature: 0x4F53_484C, id: 1), GetApplicationEventTarget(), 0, &key)
  }
}

struct Launcher: View {
  @ObservedObject var model: Model
  @State private var query = ""
  @State private var apps: [URL] = []
  @State private var entries: [LauncherEntry] = []
  @State private var selection = 0
  @FocusState private var focused: Bool

  struct Result {
    var name: String
    var kind: String
    var symbol: String
    var run: () -> Void
  }

  func load(_ folder: URL) {
    entries = []
    for name in ["snippets.json", "quicklinks.json"] {
      let url = folder.appendingPathComponent(name)
      guard FileManager.default.fileExists(atPath: url.path) else { continue }
      do { entries += try LauncherEntry.read(url) } catch { model.error = "Cannot read " + name }
    }
  }

  func forward() {
    guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "iordv.Droppy"),
      let link = LauncherEntry.thunderstorm(query)
    else {
      model.error = "Install Droppy to open the full Thunderstorm launcher."
      return
    }
    NSWorkspace.shared.open([link], withApplicationAt: app, configuration: .init()) { _, failure in
      if let failure { Task { @MainActor in model.error = failure.localizedDescription } }
    }
  }

  func prompt(_ name: String, _ fallback: String, _ choices: [String]) -> String? {
    let alert = NSAlert()
    alert.messageText = name.isEmpty ? "Enter an argument" : String(name.prefix(100))
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 26))
    field.stringValue = fallback
    let menu = NSPopUpButton(frame: field.frame)
    menu.addItems(withTitles: choices)
    menu.selectItem(withTitle: fallback)
    alert.accessoryView = choices.isEmpty ? field : menu
    alert.window.initialFirstResponder = alert.accessoryView
    alert.addButton(withTitle: "Continue")
    alert.addButton(withTitle: "Cancel")
    guard alert.runModal() == .alertFirstButtonReturn else { return nil }
    return choices.isEmpty ? field.stringValue : menu.titleOfSelectedItem
  }

  func open(_ item: LauncherEntry) {
    let argument =
      query.split(separator: " ", maxSplits: 1).dropFirst().first.map(String.init) ?? ""
    if item.text != nil {
      if item.confirmsBeforeInserting == true {
        let alert = NSAlert()
        alert.messageText = "Copy this snippet to the clipboard?"
        alert.informativeText = item.name
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Copy")
        guard alert.runModal() == .alertSecondButtonReturn else { return }
      }
      guard let value = item.expand(argument, ask: prompt) else { return }
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(value, forType: .string)
      model.error = "Copied " + item.name
    } else if let url = item.destination(argument, ask: prompt) {
      let alert = NSAlert()
      alert.messageText = "Open this quicklink?"
      alert.informativeText = url.absoluteString
      alert.addButton(withTitle: "Open")
      alert.addButton(withTitle: "Cancel")
      if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(url) }
    } else {
      model.error = "Open this link in Thunderstorm for advanced placeholders or schemes."
    }
  }

  var results: [Result] {
    var found = [Result]()
    for item in entries where item.matches(query) {
      found.append(
        Result(
          name: item.name, kind: item.text == nil ? "Quicklink" : "Copy snippet",
          symbol: item.text == nil ? "link" : "text.quote"
        ) { open(item) })
    }
    let pages = ["Shelf", "Clipboard", "Notes", "Focus", "Droplets", "Settings", "Control"]
    for (i, name) in pages.enumerated()
    where query.isEmpty || name.localizedCaseInsensitiveContains(query) {
      found.append(
        Result(name: name, kind: "OpenShelf", symbol: "rectangle.grid.2x2") { model.page = i })
    }
    for url in apps + model.board.files {
      let name = url.deletingPathExtension().lastPathComponent
      guard query.isEmpty || name.localizedCaseInsensitiveContains(query) else { continue }
      let isApp = url.pathExtension == "app"
      found.append(
        Result(
          name: name, kind: isApp ? "Application" : "Reveal file", symbol: isApp ? "app" : "doc"
        ) {
          if isApp {
            NSWorkspace.shared.open(url)
          } else {
            NSWorkspace.shared.activateFileViewerSelecting([url])
          }
        })
    }
    found.append(
      Result(name: "Open Thunderstorm", kind: "Droppy", symbol: "bolt.fill") { forward() })
    return found
  }

  var body: some View {
    let rows = results
    VStack {
      HStack {
        Image(systemName: "magnifyingglass")
        TextField("Apps, shelf files, snippets and quicklinks", text: $query).textFieldStyle(.plain)
          .focused($focused).onSubmit {
            if rows.indices.contains(selection) { rows[selection].run() }
          }
          .onChange(of: query) { _ in selection = 0 }
        Button("Thunderstorm") { forward() }
        Menu {
          Button("Choose Thunderstorm folder…") {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            if panel.runModal() == .OK, let url = panel.url {
              load(url)
              selection = 0
            }
          }
        } label: {
          Image(systemName: "ellipsis.circle")
        }.fixedSize()
      }
      Divider()
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack {
            ForEach(rows.indices, id: \.self) { i in
              Button(action: rows[i].run) {
                HStack {
                  Label(rows[i].name, systemImage: rows[i].symbol).lineLimit(1)
                  Spacer()
                  Text(rows[i].kind).foregroundStyle(.secondary)
                }.padding(6).contentShape(Rectangle())
              }.buttonStyle(.plain).background(
                selection == i ? Color.accentColor.opacity(0.2) : .clear,
                in: RoundedRectangle(cornerRadius: 7)
              ).id(i)
            }
          }
        }.onChange(of: selection) { proxy.scrollTo($0) }
      }
      Text("\(entries.count) Thunderstorm entries · ↑ ↓ Select   ↩ Open").font(.caption)
        .foregroundStyle(.secondary)
    }.onMoveCommand { direction in
      if direction == .down { selection = min(rows.count - 1, selection + 1) }
      if direction == .up { selection = max(0, selection - 1) }
    }.onAppear {
      focused = true
      let fm = FileManager.default
      load(
        fm.homeDirectoryForCurrentUser.appendingPathComponent(
          "Library/Application Support/Droppy/Thunderstorm"))
      let roots = [
        "/Applications", "/System/Applications", "/System/Applications/Utilities",
        fm.homeDirectoryForCurrentUser.path + "/Applications",
      ]
      apps = roots.flatMap {
        (try? fm.contentsOfDirectory(at: URL(fileURLWithPath: $0), includingPropertiesForKeys: nil))
          ?? []
      }.filter { $0.pathExtension == "app" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
  }
}
