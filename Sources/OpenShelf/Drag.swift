import SwiftUI

struct DragArea: NSViewRepresentable {
  let model: Model
  let urls: [URL]
  let protect: Bool
  let remove: Bool
  func makeNSView(context: Context) -> Handle { Handle() }
  func updateNSView(_ view: Handle, context: Context) { view.config = self }

  final class Handle: NSView, NSDraggingSource {
    var config: DragArea?
    var active: DragArea?
    override func mouseDown(with event: NSEvent) {}
    override func mouseDragged(with event: NSEvent) {
      guard let config, active == nil else { return }
      let items = config.urls.map { url -> NSDraggingItem in
        let item = NSDraggingItem(pasteboardWriter: url as NSURL)
        item.setDraggingFrame(
          NSRect(
            origin: convert(event.locationInWindow, from: nil),
            size: NSSize(width: 40, height: 40)),
          contents: NSWorkspace.shared.icon(forFile: url.path))
        return item
      }
      active = config
      beginDraggingSession(with: items, event: event, source: self)
    }
    func draggingSession(
      _ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
      active?.protect == false ? [.copy, .move] : .copy
    }
    func draggingSession(
      _ session: NSDraggingSession, endedAt point: NSPoint, operation: NSDragOperation
    ) {
      defer { active = nil }
      guard let active, active.remove, !operation.isEmpty else { return }
      active.model.board.files.removeAll { active.urls.contains($0) }
    }
  }
}
