import Foundation

public struct Droplet: Codable, Identifiable {
  public let id: String
  public let name: String
  public let version: String
  public let summary: String?
  public let capabilities: [String]?

  public static func read(_ folder: URL) throws -> Self {
    for suffix in ["Contents/Resources/droplet.json", "droplet.json", ""] {
      let file = suffix.isEmpty ? folder : folder.appendingPathComponent(suffix)
      if FileManager.default.fileExists(atPath: file.path) {
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
      }
    }
    throw CocoaError(.fileNoSuchFile)
  }
}

public struct Preferences: Codable {
  public var autoRemove: Bool?
  public var clipboardHistoryLimit: Int?
  public var clipboardRejectDuplicates: Bool?
  public var clipboardEnabled: Bool?
  public var protectOriginals: Bool?

  public static func read(_ data: Data) throws -> Self {
    let root: Any
    if let json = try? JSONSerialization.jsonObject(with: data) {
      root = json
    } else {
      root = try PropertyListSerialization.propertyList(from: data, format: nil)
    }
    var values = [String: Any]()
    let keys = [
      "autoRemove", "clipboardHistoryLimit", "clipboardRejectDuplicates",
      "clipboardEnabled", "protectOriginals",
    ]
    func visit(_ object: Any, depth: Int) {
      guard depth < 8 else { return }
      if let dict = object as? [String: Any] {
        for key in keys {
          if let raw = dict[key] {
            values[key] = (raw as? [String: Any])?["value"] ?? raw
          } else if dict["key"] as? String == key {
            values[key] = dict["value"]
          }
        }
        for key in [
          "preferences", "settings", "defaults", "values", "payload", "iordv.Droppy", "entries",
          "data",
        ] {
          if let nested = dict[key] { visit(nested, depth: depth + 1) }
        }
      } else if let array = object as? [Any] {
        for item in array { visit(item, depth: depth + 1) }
      }
    }
    visit(root, depth: 0)
    guard !values.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
    return try JSONDecoder().decode(Self.self, from: JSONSerialization.data(withJSONObject: values))
  }
}
