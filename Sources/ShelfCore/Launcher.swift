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

  public func destination(
    _ input: String, ask: (String, String, [String]) -> String? = { _, _, _ in nil }
  ) -> URL? {
    guard link != nil, text == nil, let rendered = expand(input, ask: ask) else { return nil }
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

extension LauncherEntry {
  public func expand(_ input: String, ask: (String, String, [String]) -> String?) -> String? {
    guard var output = text ?? link,
      let pattern = try? NSRegularExpression(
        pattern: #"\{(argument|query|uuid|date|time|datetime|day)([^{}]*)\}"#,
        options: .caseInsensitive),
      let fields = try? NSRegularExpression(pattern: #"([a-zA-Z]+)\s*=\s*"([^"]*)""#)
    else { return nil }
    let original = output as NSString
    var values = [String: String]()
    var changes = [(NSRange, String)]()
    for match in pattern.matches(in: output, range: NSRange(location: 0, length: original.length)) {
      let token = original.substring(with: match.range(at: 1)).lowercased()
      var options = [String: String]()
      for field in fields.matches(in: output, range: match.range(at: 2)) {
        options[original.substring(with: field.range(at: 1))] = original.substring(
          with: field.range(at: 2))
      }
      let value: String
      switch token {
      case "argument", "query":
        let key = options["name"] ?? ""
        let choices = (options["options"] ?? "").split(separator: ",").map {
          $0.trimmingCharacters(in: .whitespaces)
        }
        if let saved = values[key] {
          value = saved
        } else if key.isEmpty && !input.isEmpty {
          value = input
        } else {
          guard let result = ask(key, options["default"] ?? "", choices) else { return nil }
          values[key] = result
          value = result
        }
      case "uuid": value = UUID().uuidString
      default:
        let formatter = DateFormatter()
        if let locale = options["locale"] { formatter.locale = Locale(identifier: locale) }
        formatter.dateFormat =
          options["format"]
          ?? [
            "day": "EEEE", "time": "HH:mm", "date": "yyyy-MM-dd", "datetime": "yyyy-MM-dd HH:mm",
          ][token]
        value = formatter.string(from: Date())
      }
      changes.append(
        (
          match.range,
          text != nil
            ? value : (value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")
        ))
    }
    for (range, value) in changes.reversed() {
      output = (output as NSString).replacingCharacters(in: range, with: value)
    }
    return output
  }
}
