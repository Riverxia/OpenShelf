import ShelfCore
import SwiftUI
import UniformTypeIdentifiers

struct Surface: View {
  @ObservedObject var model: Model
  let floating: Bool
  @State private var hovering = false
  @State private var query = ""
  @State private var task = ""
  @AppStorage("clipboardEnabled") var capture = false
  @AppStorage("clipboardHistoryLimit") var limit = 50
  @AppStorage("clipboardRejectDuplicates") var unique = true
  @AppStorage("autoRemove") var remove = false
  @AppStorage("protectOriginals") var protect = true

  @AppStorage("shelfEnabled") var enabled = true
  @AppStorage("showOnHover") var hover = true
  @AppStorage("showOnHoverDelay") var hoverDelay = 0.3
  @AppStorage("autoCollapseDelay") var collapse = 0.8
  @AppStorage("basketAutoHideDelay") var hideBasket = 0.0
  @AppStorage("enableHoverHaptic") var haptic = false

  var body: some View {
    VStack(spacing: 12) {
      if floating {
        Text("Basket").font(.headline)
      } else {
        Picker("", selection: $model.page) {
          ForEach(
            Array(
              [
                "Shelf", "Clipboard", "Notes", "Focus", "Droplets", "Settings", "Control",
                "Fransearch",
              ]
              .enumerated()),
            id: \.offset
          ) {
            Text($0.element).tag($0.offset)
          }
        }.labelsHidden().pickerStyle(.segmented)
      }
      Group {
        switch floating ? 0 : model.page {
        case 0: files
        case 1: clips
        case 2: TextEditor(text: $model.board.notes).font(.body).padding(6)
        case 3: focus
        case 4: ExtensionLibrary(model: model) { choose(manifest: true) }
        case 6: Dashboard(model: model)
        case 7: Fransearch(model: model)
        default: settings
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
      if let message = model.error {
        HStack {
          Text(message)
          Button("Dismiss") { model.error = nil }
        }
      }
    }
    .padding(16).padding(.top, 18)
    .frame(width: floating ? 360 : 700, height: floating ? 275 : 410)
    .background(.ultraThickMaterial)
    .overlay(
      RoundedRectangle(cornerRadius: 12).stroke(hovering ? Color.accentColor : .clear, lineWidth: 4)
    )
    .onDrop(of: [UTType.fileURL], isTargeted: $hovering) { providers in
      for provider in providers {
        provider.loadDataRepresentation(forTypeIdentifier: UTType.fileURL.identifier) { data, _ in
          guard let data, let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
          DispatchQueue.main.async { model.collect([url]) }
        }
      }
      return true
    }
  }

  var files: some View {
    VStack {
      if model.board.files.isEmpty {
        Spacer()
        Image(systemName: "tray.and.arrow.down").font(.largeTitle).foregroundStyle(.secondary)
        Text("Drop files or folders here").font(.headline)
        Text("Drag them out together or one at a time.").foregroundStyle(.secondary)
        Spacer()
      } else {
        ScrollView {
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 94))]) {
            ForEach(model.board.files, id: \.self) { file in
              VStack {
                Image(nsImage: NSWorkspace.shared.icon(forFile: file.path))
                  .resizable().frame(width: 44, height: 44)
                Text(file.lastPathComponent).lineLimit(1).truncationMode(.middle)
              }.padding(6).frame(maxWidth: .infinity)
                .overlay(DragArea(model: model, urls: [file], protect: protect, remove: remove))
                .help(file.path)
                .contextMenu {
                  Button("Open") { NSWorkspace.shared.open(file) }
                  Button("Quick Look") {
                    model.runTool("/usr/bin/qlmanage", arguments: ["-p", file.path])
                  }
                  Button("Compress…") { model.archive(file) }
                  Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([file])
                  }
                  Button("Copy text from image") { model.recognize(file) }
                  Button("Save as PNG…") { model.convert(file, jpeg: false) }
                  Button("Save as JPEG…") { model.convert(file, jpeg: true) }
                  Button("Remove from Shelf") { model.board.files.removeAll { $0 == file } }
                }
            }
          }
        }
      }
      HStack {
        Button("Add…") { choose() }
        Button {
          model.captureArea()
        } label: {
          Image(systemName: "camera.viewfinder")
        }.help("Capture selected area")
        if !model.board.files.isEmpty {
          Label("Drag all (\(model.board.files.count))", systemImage: "hand.draw")
            .padding(5).background(.quaternary, in: Capsule())
            .overlay(
              DragArea(model: model, urls: model.board.files, protect: protect, remove: remove))
          ShareLink(items: model.board.files) { Image(systemName: "square.and.arrow.up") }
          Spacer()
          Button("Clear") { model.board.files.removeAll() }
        }
      }
    }
  }

  func choose(manifest: Bool = false) {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.allowsMultipleSelection = true
    panel.treatsFilePackagesAsDirectories = false
    if panel.runModal() == .OK {
      for url in panel.urls {
        if manifest {
          do {
            let item = try Droplet.read(url)
            model.board.droplets.removeAll { $0.id == item.id }
            model.board.droplets.append(item)
          } catch { model.error = error.localizedDescription }
        } else {
          model.collect([url])
        }
      }
    }
  }

  var clips: some View {
    VStack {
      HStack {
        Toggle("Remember copied text", isOn: $capture)
          .onChange(of: capture) { if !$0 { model.history = History() } }
        Spacer()
        Button("Clear") { model.history = History() }
      }
      TextField("Search this session", text: $query)
      List(Array(model.history.items.enumerated()), id: \.offset) { entry in
        if query.isEmpty || entry.element.localizedCaseInsensitiveContains(query) {
          Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(entry.element, forType: .string)
            model.change = NSPasteboard.general.changeCount
          } label: {
            Label(entry.element, systemImage: "doc.on.doc").lineLimit(2)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }

  var focus: some View {
    VStack {
      HStack {
        if let end = model.end {
          Text(end, style: .timer).monospacedDigit()
          Button("Stop") { model.end = nil }
        } else {
          Button("Focus 25 min") { model.end = Date().addingTimeInterval(1500) }
          Button("Break 5 min") { model.end = Date().addingTimeInterval(300) }
        }
        Spacer()
        Button(model.awake == nil ? "Stay awake" : "Allow sleep") {
          if let token = model.awake {
            ProcessInfo.processInfo.endActivity(token)
            model.awake = nil
          } else {
            model.awake = ProcessInfo.processInfo.beginActivity(
              options: [.idleSystemSleepDisabled], reason: "Focus session")
          }
        }
      }
      TextField("Add task and press Return", text: $task).onSubmit {
        guard !task.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        model.board.tasks.append(Todo(task))
        task = ""
      }
      List($model.board.tasks) { $item in
        HStack {
          Toggle(item.title, isOn: $item.done)
          Spacer()
          Button("Remove") {
            let id = item.id
            model.board.tasks.removeAll { $0.id == id }
          }
        }
      }
    }
  }

  var settings: some View {
    Form {
      Section("Top edge") {
        Toggle("Enable automatic shelf", isOn: $enabled)
        Toggle("Open on hover", isOn: $hover)
        Toggle("Haptic feedback", isOn: $haptic)
        Stepper(
          "Hover · \(hoverDelay, specifier: "%.1f") s", value: $hoverDelay, in: 0...120, step: 0.1)
        Stepper(
          "Collapse · \(collapse, specifier: "%.1f") s", value: $collapse, in: 0...120, step: 0.1)
        Stepper(
          "Basket hide · \(hideBasket, specifier: "%.1f") s (0 keeps open)", value: $hideBasket,
          in: 0...120, step: 0.5)
      }
      Button("Export OpenShelf preferences…") { model.exportSettings() }
      Toggle("Remove after successful drag", isOn: $remove)
      Toggle("Offer copies only", isOn: $protect)
      Toggle("Skip duplicate clips", isOn: $unique)
      Stepper("Clipboard limit · \(limit)", value: $limit, in: 1...500)
      Button("Read installed Droppy preferences") { model.readInstalledSettings() }
      Button("Import Droppy preferences…") {
        let panel = NSOpenPanel()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
          let prefs = try Preferences.read(Data(contentsOf: url))
          model.apply(prefs)
        } catch { model.error = error.localizedDescription }
      }
    }.formStyle(.grouped)
  }
}
