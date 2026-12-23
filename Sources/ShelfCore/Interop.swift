import Foundation

public struct Droplet: Codable, Identifiable {
  public private(set) var source: URL?
  public var companion: URL? {
    guard let source, source.pathExtension == "droplet", source.isFileURL else { return nil }
    let root = source.resolvingSymlinksInPath()
    let candidate = root.appendingPathComponent("Contents/Applications/OpenShelf.app")
    guard FileManager.default.fileExists(atPath: candidate.path),
      candidate.resolvingSymlinksInPath().path == candidate.path
    else { return nil }
    return candidate
  }
  public let id: String
  public let name: String
  public let version: String
  public let summary: String?
  public let capabilities: [String]?

  public static func read(_ folder: URL) throws -> Self {
    for suffix in ["Contents/Resources/droplet.json", "droplet.json", ""] {
      let file = suffix.isEmpty ? folder : folder.appendingPathComponent(suffix)
      if FileManager.default.fileExists(atPath: file.path) {
        var json = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
        json?.removeValue(forKey: "source")
        guard let json else { throw CocoaError(.fileReadCorruptFile) }
        var result = try JSONDecoder().decode(
          Self.self, from: JSONSerialization.data(withJSONObject: json))
        result.source = folder.standardizedFileURL
        return result
      }
    }
    throw CocoaError(.fileNoSuchFile)
  }
}

public struct Preferences: Codable {
  public var showOnHover: Bool?
  public var showOnHoverDelay: Double?
  public var autoCollapseDelay: Double?
  public var enableHoverHaptic: Bool?
  public var shelfEnabled: Bool?
  public var basketAutoHideDelay: Double?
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
    let keys = Self.keys
    func convert(_ raw: Any, key: String) -> Any? {
      if let dict = raw as? [String: Any] {
        for field in ["value", "bool", "double", "integer", "int", "_0"] {
          if let child = dict[field] { return convert(child, key: key) }
        }
        return nil
      }
      if key.hasSuffix("Delay") || key == "clipboardHistoryLimit" {
        guard let number = Double(String(describing: raw)), number.isFinite else { return nil }
        return key == "clipboardHistoryLimit"
          ? NSNumber(value: Int(max(1, min(500, number))))
          : NSNumber(value: max(0, min(120, number)))
      }
      switch String(describing: raw).lowercased() {
      case "true", "yes", "1": return true
      case "false", "no", "0": return false
      default: return nil
      }
    }
    func visit(_ object: Any, depth: Int) {
      guard depth < 8 else { return }
      if let dict = object as? [String: Any] {
        if let id = dict["bundleIdentifier"] as? String,
          id != "iordv.Droppy" && id != "org.openshelf.desktop"
        {
          return
        }
        for key in keys {
          if let raw = dict[key] ?? (dict["key"] as? String == key ? dict["value"] : nil),
            let converted = convert(raw, key: key)
          {
            values[key] = converted
          }
        }
        for key in [
          "preferences", "settings", "defaults", "values", "payload", "iordv.Droppy", "entries",
          "data", "userDefaults", "settingsPayload",
        ] {
          if let nested = dict[key] { visit(nested, depth: depth + 1) }
        }
      } else if let array = object as? [Any] {
        for item in array { visit(item, depth: depth + 1) }
      } else if let bytes = (object as? Data)
        ?? (object as? String).flatMap({ Data(base64Encoded: $0) }),
        depth < 3
      {
        if let inner = try? PropertyListSerialization.propertyList(from: bytes, format: nil) {
          visit(inner, depth: depth + 1)
        } else if let inner = try? JSONSerialization.jsonObject(with: bytes) {
          visit(inner, depth: depth + 1)
        }
      }
    }
    visit(root, depth: 0)
    guard !values.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
    return try JSONDecoder().decode(Self.self, from: JSONSerialization.data(withJSONObject: values))
  }

  public static let keys = [
    "showOnHover", "showOnHoverDelay", "autoCollapseDelay", "enableHoverHaptic", "shelfEnabled",
    "basketAutoHideDelay",
    "autoRemove", "clipboardHistoryLimit", "clipboardRejectDuplicates",
    "clipboardEnabled", "protectOriginals",
  ]
}
