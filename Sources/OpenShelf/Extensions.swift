import ShelfCore
import SwiftUI

extension Model {
  func openDroppy(_ item: Droplet) {
    guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "iordv.Droppy"),
      item.id.range(of: "^[A-Za-z0-9._-]+$", options: .regularExpression) != nil,
      let link = URL(string: "droppy://droplet/" + item.id)
    else {
      error = "Install Droppy and check the Droplet identifier."
      return
    }
    NSWorkspace.shared.open([link], withApplicationAt: app, configuration: .init()) { _, failure in
      if let failure { Task { @MainActor in self.error = failure.localizedDescription } }
    }
  }

  func launch(_ item: Droplet) {
    do {
      guard let folder = item.source, let app = item.companion,
        try Droplet.read(folder).id == item.id,
        Bundle(url: app)?.bundleIdentifier == item.id
      else {
        error = "Extension changed or missing. Import its bundle again."
        return
      }
      let alert = NSAlert()
      alert.messageText = "Run \(item.name) as a separate Mac app?"
      alert.informativeText =
        "Only run apps you trust. This code runs with your user permissions. OpenShelf does not enforce manifest permissions.\n\n"
        + app.path
      alert.addButton(withTitle: "Cancel")
      alert.addButton(withTitle: "Run")
      guard alert.runModal() == .alertSecondButtonReturn else { return }
      NSWorkspace.shared.openApplication(at: app, configuration: .init()) { app, failure in
        Task { @MainActor in
          if let failure { self.error = failure.localizedDescription }
          if let app { self.running[item.id] = app }
        }
      }
    } catch { self.error = error.localizedDescription }
  }
}

struct ExtensionLibrary: View {
  @ObservedObject var model: Model
  let choose: () -> Void
  @State private var query = ""
  var body: some View {
    VStack {
      HStack {
        TextField("Find a Droplet", text: $query)
        Button("Import…", action: choose)
      }
      if model.board.droplets.isEmpty {
        Spacer()
        Image(systemName: "puzzlepiece.extension").font(.largeTitle)
        Text("Add a .droplet or droplet.json").font(.headline)
        Text("Import reads metadata only. You choose when to run an app.").foregroundStyle(
          .secondary)
        Spacer()
      } else {
        List(
          model.board.droplets.filter {
            query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
          }
        ) { item in
          HStack {
            VStack(alignment: .leading) {
              Text(item.name + "  " + item.version).bold()
              Text(item.summary ?? item.id).lineLimit(2)
              Text(item.capabilities?.joined(separator: " · ") ?? "").font(.caption)
            }
            Spacer()
            if let app = model.running[item.id], !app.isTerminated {
              Button("Show") { app.activate(options: []) }
              Button("Quit") { _ = app.terminate() }
            } else if item.companion != nil {
              Button("Run") { model.launch(item) }.buttonStyle(.borderedProminent)
            } else {
              Button("Open in Droppy") { model.openDroppy(item) }
            }
            Menu {
              if let url = item.source {
                Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
              }
              Button("Remove from library") { model.board.droplets.removeAll { $0.id == item.id } }
            } label: {
              Image(systemName: "ellipsis.circle")
            }.fixedSize()
          }.padding(.vertical, 5)
        }
      }
    }
  }
}
