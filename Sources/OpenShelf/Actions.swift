import ShelfCore
import SwiftUI
import UniformTypeIdentifiers
import Vision

extension Model {
  func apply(_ prefs: Preferences) {
    let defaults = UserDefaults.standard
    if let data = try? JSONEncoder().encode(prefs),
      let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    {
      for (key, value) in dict where key != "clipboardEnabled" { defaults.set(value, forKey: key) }
    }
    if prefs.clipboardEnabled == false {
      defaults.set(false, forKey: "clipboardEnabled")
      history = History()
    }
    error = "Imported supported values. Clipboard capture requires manual opt-in."
  }

  func exportSettings() {
    let panel = NSSavePanel()
    panel.nameFieldStringValue = "OpenShelf.json"
    panel.allowedContentTypes = [.json]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      let values = UserDefaults.standard.dictionaryRepresentation().filter {
        Preferences.keys.contains($0.key)
      }
      try JSONSerialization.data(withJSONObject: values, options: [.prettyPrinted, .sortedKeys])
        .write(to: url, options: .atomic)
    } catch { self.error = error.localizedDescription }
  }

  func readInstalledSettings() {
    do {
      let domain = UserDefaults.standard.persistentDomain(forName: "iordv.Droppy") ?? [:]
      let data = try PropertyListSerialization.data(
        fromPropertyList: domain, format: .binary, options: 0)
      apply(try Preferences.read(data))
    } catch { self.error = "No compatible preferences found. Try importing a plist." }
  }

  func recognize(_ url: URL) {
    Task {
      do {
        let text = try await Task.detached(priority: .userInitiated) {
          let request = VNRecognizeTextRequest()
          request.recognitionLevel = .accurate
          try VNImageRequestHandler(url: url, options: [:]).perform([request])
          return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
        }.value
        guard !text.isEmpty else {
          error = "No text found."
          return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        error = "Copied recognized text."
      } catch { self.error = error.localizedDescription }
    }
  }

  func convert(_ url: URL, jpeg: Bool) {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [jpeg ? .jpeg : .png]
    panel.nameFieldStringValue =
      url.deletingPathExtension().lastPathComponent + (jpeg ? ".jpg" : ".png")
    guard panel.runModal() == .OK, let output = panel.url else { return }
    guard output.standardizedFileURL != url.standardizedFileURL,
      let image = NSImage(contentsOf: url), let raw = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: raw),
      let data = bitmap.representation(using: jpeg ? .jpeg : .png, properties: [:])
    else {
      error = "Choose an image and a different output path."
      return
    }
    do {
      try data.write(to: output, options: .atomic)
      board.collect([output])
    } catch { self.error = error.localizedDescription }
  }
}

extension Model {
  func runTool(_ path: String, arguments: [String], output: URL? = nil) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = arguments
    process.terminationHandler = { [weak self] finished in
      Task { @MainActor in
        if finished.terminationStatus == 0, let output,
          FileManager.default.fileExists(atPath: output.path)
        {
          self?.board.collect([output])
        } else if finished.terminationStatus != 0 {
          self?.error = "Operation canceled or failed."
        }
      }
    }
    do { try process.run() } catch { self.error = error.localizedDescription }
  }

  func captureArea() {
    let output = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Capture-\(UUID().uuidString.prefix(8)).png")
    runTool("/usr/sbin/screencapture", arguments: ["-i", output.path], output: output)
  }

  func archive(_ url: URL) {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.zip]
    panel.nameFieldStringValue = url.lastPathComponent + ".zip"
    guard panel.runModal() == .OK, let output = panel.url else { return }
    guard !output.path.hasPrefix(url.path + "/"), output.path != url.path else {
      error = "Choose a destination outside the source."
      return
    }
    runTool(
      "/usr/bin/ditto", arguments: ["-c", "-k", "--keepParent", url.path, output.path],
      output: output)
  }
}
