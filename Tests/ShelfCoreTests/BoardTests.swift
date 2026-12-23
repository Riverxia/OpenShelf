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
