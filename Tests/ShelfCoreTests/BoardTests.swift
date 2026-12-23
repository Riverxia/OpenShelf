import ShelfCore
import XCTest

final class BoardTests: XCTestCase {
  func testStorage() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let file = root.appendingPathComponent("a")
    var board = Board()
    board.collect([file, file, URL(string: "https://example.org")!])
    board.tasks.append(Todo("Read"))
    board.notes = "Hello"
    try board.save(to: file)
    let copy = try Board.load(from: file)
    XCTAssertEqual(copy.files, [file])
    XCTAssertEqual(copy.tasks.first?.id, board.tasks.first?.id)
    XCTAssertEqual(copy.notes, board.notes)
    board.files.removeAll()
    XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
  }
  func testHistory() {
    var history = History()
    for i in 0...60 { history.record(String(i)) }
    history.record("45")
    history.record("")
    XCTAssertEqual(history.items.first, "45")
    XCTAssertEqual(Set(history.items).count, 50)
  }
}

extension BoardTests {
  func testInterop() throws {
    let prefs = try Preferences.read(
      Data(#"{"settings":{"autoRemove":true,"clipboardHistoryLimit":25}}"#.utf8))
    XCTAssertEqual(prefs.autoRemove, true)
    XCTAssertEqual(prefs.clipboardHistoryLimit, 25)
    let binary = try PropertyListSerialization.data(
      fromPropertyList: ["clipboardEnabled": false], format: .binary, options: 0)
    XCTAssertEqual(try Preferences.read(binary).clipboardEnabled, false)
    XCTAssertThrowsError(try Preferences.read(Data("{}".utf8)))
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let resources = folder.appendingPathComponent("Contents/Resources")
    try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
    try Data(#"{"id":"org.example.clock","version":"1.0.0","name":"Clock"}"#.utf8)
      .write(to: resources.appendingPathComponent("droplet.json"))
    XCTAssertEqual(try Droplet.read(folder).name, "Clock")
  }
}

extension BoardTests {
  func testShake() {
    var shake = Shake()
    for (index, point) in [0, 60, 95, 99, 101, 80, 55, 105].enumerated() {
      XCTAssertFalse(shake.sample(x: Double(point), time: Double(index) / 20))
    }
    XCTAssertTrue(shake.sample(x: 40, time: 0.41))
    XCTAssertFalse(shake.sample(x: 100, time: 2))
  }

  func testLimits() {
    var clips = History()
    clips.record("old")
    clips.record("new", limit: 2)
    clips.record("new", limit: 2, unique: false)
    clips.record(String(repeating: "a", count: 100001))
    XCTAssertEqual(clips.items, ["new", "new"])
  }
}

extension BoardTests {
  func testWrappedPreferences() throws {
    let inner = try PropertyListSerialization.data(
      fromPropertyList: [
        "showOnHover": true, "showOnHoverDelay": 0.4, "basketAutoHideDelay": -1,
        "clipboardHistoryLimit": 5000, "protectOriginals": "invalid",
      ], format: .binary, options: 0)
    let data = try JSONSerialization.data(withJSONObject: [
      "bundleIdentifier": "iordv.Droppy", "payload": inner.base64EncodedString(),
    ])
    let settings = try Preferences.read(data)
    XCTAssertEqual(settings.showOnHover, true)
    XCTAssertEqual(settings.showOnHoverDelay, 0.4)
    XCTAssertEqual(settings.basketAutoHideDelay, 0)
    XCTAssertNil(settings.protectOriginals)
    XCTAssertEqual(settings.clipboardHistoryLimit, 500)
    XCTAssertThrowsError(
      try Preferences.read(Data(#"{"bundleIdentifier":"other","autoRemove":true}"#.utf8)))
  }

  func testExtensionSource() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString + ".droplet")
    defer { try? FileManager.default.removeItem(at: root) }
    let apps = root.appendingPathComponent("Contents/Applications")
    try FileManager.default.createDirectory(at: apps, withIntermediateDirectories: true)
    try Data(
      #"{"id":"org.example.test","name":"Sample","version":"1.0.0","source":{"url":"https://example.org"}}"#
        .utf8
    ).write(to: root.appendingPathComponent("droplet.json"))
    let item = try Droplet.read(root)
    XCTAssertEqual(item.source?.path, root.path)
    XCTAssertNil(item.companion)
    let app = apps.appendingPathComponent("OpenShelf.app")
    try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
    XCTAssertNotNil(item.companion)
    try FileManager.default.removeItem(at: app)
    try FileManager.default.createSymbolicLink(at: app, withDestinationURL: root)
    XCTAssertNil(item.companion)
  }
}

extension BoardTests {
  func testThunderstormLibrary() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }
    try Data(
      #"[{"name":"Example","link":"https://example.org/search?q={argument}","keyword":"ex"},{"name":"Off","text":"private","isEnabled":false},{"name":"Hi","text":"Hello"},{"name":"App","link":"file:///tmp/a"}]"#
        .utf8
    ).write(to: file)
    let rows = try LauncherEntry.read(file)
    XCTAssertEqual(rows.count, 3)
    XCTAssertTrue(rows[0].matches("ex a b"))
    XCTAssertEqual(rows[0].destination("a&b")?.absoluteString, "https://example.org/search?q=a%26b")
    XCTAssertEqual(rows[1].text, "Hello")
    XCTAssertNil(rows[2].destination(""))
  }
}

extension BoardTests {
  func testNamedArguments() throws {
    let json =
      #"{"name":"Language","text":"{argument name=\"Language\" default=\"en\" options=\"en, fr\"} {argument name=\"Language\"} {query}"}"#
    let item = try JSONDecoder().decode(LauncherEntry.self, from: Data(json.utf8))
    var count = 0
    let value = item.expand("hello") { name, fallback, choices in
      count += 1
      XCTAssertEqual(name, "Language")
      XCTAssertEqual(fallback, "en")
      XCTAssertEqual(choices, ["en", "fr"])
      return "fr"
    }
    XCTAssertEqual(count, 1)
    XCTAssertEqual(value, "fr fr hello")
    XCTAssertNil(item.expand("hi") { _, _, _ in nil })
  }
}

extension BoardTests {
  func testFransearch() throws {
    XCTAssertEqual(FransearchEngine.answer("2*(3+4)-3/2"), "12.5")
    XCTAssertEqual(FransearchEngine.answer("1 mi to km"), "1.609344 km")
    XCTAssertEqual(FransearchEngine.answer("32 f to c"), "0 °C")
    XCTAssertNil(FransearchEngine.answer("5/0"))
    XCTAssertNil(FransearchEngine.answer("1+2abc"))
    XCTAssertGreaterThan(FransearchEngine.score("Safari", "sfr"), 0)
    var board = try JSONDecoder().decode(
      Board.self, from: Data(#"{"files":[],"droplets":[],"notes":"","tasks":[]}"#.utf8))
    XCTAssertNil(board.library)
    board.library = [LauncherEntry(name: "Example", keyword: "ex", content: "hi", isLink: false)]
    XCTAssertEqual(
      try JSONDecoder().decode(Board.self, from: JSONEncoder().encode(board)).library?.first?.text,
      "hi")
  }
}
