import Foundation

public enum FransearchEngine {
  public static func score(_ name: String, _ query: String) -> Int {
    let text = name.lowercased()
    let q = query.lowercased()
    if q.isEmpty { return 1 }
    if text == q { return 1000 }
    if text.hasPrefix(q) { return 800 }
    if text.contains(q) { return 600 }
    var rest = text[...]
    for c in q {
      guard let i = rest.firstIndex(of: c) else { return 0 }
      rest = rest[rest.index(after: i)...]
    }
    return 100
  }

  public static func answer(_ input: String) -> String? {
    guard input.utf8.count <= 256 else { return nil }
    let parts = input.lowercased().split(separator: " ").map(String.init)
    if parts.count == 4, ["to", "in"].contains(parts[2]), let n = Double(parts[0]), n.isFinite {
      let groups = [
        [
          "mm": 0.001, "cm": 0.01, "m": 1, "km": 1000, "mi": 1609.344, "ft": 0.3048, "in": 0.0254,
          "yd": 0.9144,
        ],
        ["g": 1, "kg": 1000, "lb": 453.59237, "oz": 28.349523125],
        ["s": 1, "min": 60, "h": 3600, "day": 86400],
        ["b": 1, "kb": 1000, "mb": 1e6, "gb": 1e9, "tb": 1e12, "kib": 1024, "mib": 1_048_576],
      ]
      for units in groups {
        if let a = units[parts[1]], let b = units[parts[3]], (n * a / b).isFinite {
          return String(format: "%.10g", n * a / b) + " " + parts[3]
        }
      }
      if parts[1] == "c" && parts[3] == "f" { return String(format: "%.10g °F", n * 1.8 + 32) }
      if parts[1] == "f" && parts[3] == "c" { return String(format: "%.10g °C", (n - 32) / 1.8) }
    }
    guard input.contains(where: { "+-*/()".contains($0) }) else { return nil }
    var parser = Arithmetic(chars: Array(input))
    guard let n = parser.expression(), parser.peek() == nil, n.isFinite else { return nil }
    return String(format: "%.12g", n)
  }
}

private struct Arithmetic {
  let chars: [Character]
  var index = 0
  mutating func peek() -> Character? {
    while index < chars.count && chars[index].isWhitespace { index += 1 }
    return index < chars.count ? chars[index] : nil
  }
  mutating func expression(_ minimum: Int = 0) -> Double? {
    guard let first = peek() else { return nil }
    var lhs: Double
    if first == "(" {
      index += 1
      guard let nested = expression(), peek() == ")" else { return nil }
      lhs = nested
      index += 1
    } else if first == "-" {
      index += 1
      guard let value = expression(3) else { return nil }
      lhs = -value
    } else {
      let start = index
      while index < chars.count && (chars[index].isNumber || chars[index] == ".") { index += 1 }
      guard let number = Double(String(chars[start..<index])) else { return nil }
      lhs = number
    }
    while let op = peek(), "+-*/".contains(op) {
      let power = "+-".contains(op) ? 1 : 2
      if power < minimum { break }
      index += 1
      guard let rhs = expression(power + 1) else { return nil }
      switch op {
      case "+": lhs += rhs
      case "-": lhs -= rhs
      case "*": lhs *= rhs
      default:
        guard rhs != 0 else { return nil }
        lhs /= rhs
      }
    }
    return lhs
  }
}
