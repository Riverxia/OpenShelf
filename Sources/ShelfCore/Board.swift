import Foundation

public struct Todo: Identifiable, Codable {
  public let id: UUID
  public var title: String
  public var done = false
  public init(_ title: String) {
    self.id = UUID()
    self.title = title
  }
}

public struct Board: Codable {
  public var files: [URL] = []
  public var library: [LauncherEntry]?
  public var droplets: [Droplet] = []
  public var notes = ""
  public var tasks: [Todo] = []
  public init() {}

  public mutating func collect(_ urls: [URL]) {
    var known = Set(files.map { $0.path })
    for url in urls where url.isFileURL {
      let item = url.standardizedFileURL
      if known.insert(item.path).inserted { files.append(item) }
    }
  }

  public func save(to url: URL) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true)
    try JSONEncoder().encode(self).write(to: url, options: .atomic)
  }

  public static func load(from url: URL) throws -> Self {
    try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
  }
}

public struct History {
  public private(set) var items: [String] = []
  public init() {}
  public mutating func record(_ text: String, limit: Int = 50, unique: Bool = true) {
    guard !text.isEmpty, text.utf8.count <= 100_000 else { return }
    if unique { items.removeAll { $0 == text } }
    items.insert(text, at: 0)
    items = Array(items.prefix(max(1, min(limit, 500))))
  }
}
