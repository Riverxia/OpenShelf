import Foundation

public struct LauncherEntry: Decodable {
  public let name: String
  public let keyword: String?
  public let link: String?
  public let text: String?
  public let confirmsBeforeInserting: Bool?
  let isActive: Bool?
  let isEnabled: Bool?

  public static func read(_ url: URL) throws -> [Self] {
    let all = try JSONDecoder().decode([Self].self, from: Data(contentsOf: url))
    return all.filter {
      !$0.name.isEmpty && $0.isActive != false && $0.isEnabled != false
        && ($0.link != nil || $0.text != nil)
    }
  }

  public func matches(_ query: String) -> Bool {
    let word = query.split(separator: " ").first.map(String.init) ?? ""
    return query.isEmpty || name.localizedCaseInsensitiveContains(query)
      || (!word.isEmpty && keyword?.lowercased().hasPrefix(word.lowercased()) == true)
  }

  public func destination(_ input: String) -> URL? {
    guard let link, let escaped = input.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    else { return nil }
    let rendered = link.replacingOccurrences(of: "{argument}", with: escaped).replacingOccurrences(
      of: "{query}", with: escaped)
    guard !rendered.contains("{"), let url = URL(string: rendered),
      ["http", "https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil, url.user == nil
    else { return nil }
    return url
  }

  public static func thunderstorm(_ text: String) -> URL? {
    var components = URLComponents()
    components.scheme = "droppy"
    components.host = "thunderstorm"
    if !text.isEmpty {
      components.path = "/search"
      components.queryItems = [URLQueryItem(name: "query", value: text)]
    }
    return components.url
  }
}
