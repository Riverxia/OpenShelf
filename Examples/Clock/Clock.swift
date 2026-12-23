import SwiftUI

@main
struct Clock: App {
  var body: some Scene {
    Window("World Clock", id: "clock") {
      ClockView()
    }.windowResizability(.contentSize)
  }
}

struct ClockView: View {
  @AppStorage("zone") var zone = TimeZone.current.identifier
  var body: some View {
    VStack {
      TimelineView(.periodic(from: .now, by: 1)) { context in
        Text(context.date, format: .dateTime.hour().minute().second())
          .font(.system(size: 36, weight: .medium, design: .rounded)).monospacedDigit()
          .environment(\.timeZone, TimeZone(identifier: zone) ?? .current)
      }
      Picker("City", selection: $zone) {
        ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0).tag($0) }
      }
    }.padding(24).frame(width: 340)
  }
}
