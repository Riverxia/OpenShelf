import SwiftUI

@MainActor final class FileMatches: ObservableObject {
  @Published var files: [URL] = []
  private var search: NSMetadataQuery?
  private var token: NSObjectProtocol?
  private var delay: Timer?

  func stop() {
    delay?.invalidate()
    search?.stop()
    search = nil
    if let token { NotificationCenter.default.removeObserver(token) }
    token = nil
    files = []
  }

  func update(_ terms: String) {
    stop()
    guard terms.count >= 3, terms.count < 100 else { return }
    delay = Timer.scheduledTimer(withTimeInterval: 0.24, repeats: false) { [weak self] _ in
      Task { @MainActor in self?.find(terms) }
    }
  }

  private func find(_ terms: String) {
    let request = NSMetadataQuery()
    search = request
    request.searchScopes = [NSMetadataQueryUserHomeScope]
    request.predicate = NSPredicate(format: "%K CONTAINS[cd] %@", NSMetadataItemFSNameKey, terms)
    token = NotificationCenter.default.addObserver(
      forName: .NSMetadataQueryDidFinishGathering, object: request, queue: .main
    ) { [weak self, weak request] _ in
      Task { @MainActor in
        guard let self, let request, self.search === request else { return }
        request.disableUpdates()
        self.files = (0..<min(request.resultCount, 30)).compactMap { index -> URL? in
          guard let item = request.result(at: index) as? NSMetadataItem,
            let url = item.value(forAttribute: NSMetadataItemURLKey) as? URL
          else { return nil }
          return url
        }
        request.stop()
      }
    }
    request.start()
  }
}
