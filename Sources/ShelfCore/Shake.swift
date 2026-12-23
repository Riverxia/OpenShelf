import Foundation

public struct Shake {
  private var extreme: Double?
  private var direction = 0
  private var lastTurn = 0.0
  private var turns = 0

  public init() {}

  public mutating func sample(x: Double, time: TimeInterval) -> Bool {
    guard let previous = extreme, time - lastTurn < 0.45 else {
      extreme = x
      direction = 0
      lastTurn = time
      turns = 0
      return false
    }
    let delta = x - previous
    let sign = delta > 0 ? 1 : -1
    if direction == sign {
      extreme = x
      return false
    }
    guard abs(delta) >= 42 else { return false }
    if direction != 0 { turns += 1 }
    extreme = x
    direction = sign
    lastTurn = time
    if turns < 3 { return false }
    self = Shake()
    return true
  }
}
