import SwiftUI

struct Dashboard: View {
  @ObservedObject var model: Model
  @AppStorage("mediaSource") private var source = "Music"
  @State private var nowPlaying = "Connect to a player"
  @State private var connected = false
  @State private var volume = 0.0
  @State private var disk = ""
  @State private var muted = false
  private let pulse = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

  enum Command: String {
    case previous = "previous track"
    case next = "next track"
    case play = "playpause"
  }

  var player: String { source == "Spotify" ? "Spotify" : "Music" }

  func script(_ code: String) -> NSAppleEventDescriptor? {
    var failure: NSDictionary?
    let result = NSAppleScript(source: code)?.executeAndReturnError(&failure)
    if let failure {
      model.error = failure[NSAppleScript.errorMessage] as? String ?? "Automation unavailable."
      connected = false
      return nil
    }
    return result
  }

  func refresh() {
    let bundle = player == "Music" ? "com.apple.Music" : "com.spotify.client"
    guard !NSRunningApplication.runningApplications(withBundleIdentifier: bundle).isEmpty else {
      nowPlaying = "Open " + player + " first"
      connected = false
      return
    }
    let code = """
      tell application "\(player)"
        if player state is stopped then return "Stopped"
        return (name of current track) & " · " & (artist of current track)
      end tell
      """
    if let label = script(code)?.stringValue {
      nowPlaying = label
      connected = true
    }
  }

  func send(_ command: Command) {
    _ = script("tell application \"\(player)\" to \(command.rawValue)")
    refresh()
  }

  func systemStats() {
    let url = FileManager.default.homeDirectoryForCurrentUser
    if let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey]),
      let free = values.volumeAvailableCapacity
    {
      disk = ByteCountFormatter.string(fromByteCount: Int64(free), countStyle: .file) + " available"
    }
  }

  var body: some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 12) {
        Picker("Player", selection: $source) {
          Text("Music").tag("Music")
          Text("Spotify").tag("Spotify")
        }.labelsHidden().pickerStyle(.segmented)
          .onChange(of: source) { _ in
            connected = false
            nowPlaying = "Connect to a player"
          }
        Label(nowPlaying, systemImage: "waveform").font(.headline).lineLimit(2)
        HStack {
          if connected {
            Button {
              send(.previous)
            } label: {
              Image(systemName: "backward.fill")
            }
            Button {
              send(.play)
            } label: {
              Image(systemName: "playpause.fill")
            }
            Button {
              send(.next)
            } label: {
              Image(systemName: "forward.fill")
            }
          } else {
            Button("Connect to " + player) { refresh() }.buttonStyle(.borderedProminent)
          }
        }
        Divider()
        HStack {
          Button {
            if script(muted ? "set volume without output muted" : "set volume with output muted")
              != nil
            {
              muted.toggle()
            }
          } label: {
            Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
          }
          Slider(
            value: $volume, in: 0...100,
            onEditingChanged: { editing in
              if !editing { _ = script("set volume output volume \(Int(volume))") }
            }
          ).accessibilityLabel("System volume")
        }
        Label(disk, systemImage: "internaldrive").font(.caption)
      }.padding().frame(maxWidth: .infinity, maxHeight: .infinity).background(
        .background, in: RoundedRectangle(cornerRadius: 16))
      VStack(alignment: .leading, spacing: 12) {
        TimelineView(.periodic(from: .now, by: 1)) { context in
          Text(context.date, format: .dateTime.hour().minute().second()).font(.title)
            .monospacedDigit()
          Text(context.date, format: .dateTime.weekday(.wide).month().day()).foregroundStyle(
            .secondary)
        }
        Divider()
        Button {
          model.captureArea()
        } label: {
          Label("Capture area", systemImage: "viewfinder")
        }
        Button {
          NSApp.orderFrontCharacterPalette(nil)
        } label: {
          Label("Emoji & symbols", systemImage: "face.smiling")
        }
        Button {
          model.page = 3
        } label: {
          if let end = model.end {
            Text(end, style: .timer)
          } else {
            Label("Focus and tasks", systemImage: "timer")
          }
        }
        Button {
          model.page = 0
        } label: {
          Label("\(model.board.files.count) shelf items", systemImage: "tray")
        }
      }.padding().frame(maxWidth: .infinity, maxHeight: .infinity).background(
        .background, in: RoundedRectangle(cornerRadius: 16))
    }
    .onAppear {
      volume = Double(script("output volume of (get volume settings)")?.int32Value ?? 0)
      muted = script("output muted of (get volume settings)")?.booleanValue ?? false
      systemStats()
    }
    .onReceive(pulse) { _ in
      if connected { refresh() }
      systemStats()
    }
  }
}
