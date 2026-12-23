# OpenShelf

OpenShelf is an independent SwiftUI and AppKit menu bar utility for macOS 13 and later. It aims to support workflows and data from Droppy. This early build has partial compatibility.

## Build on a Mac

Install Xcode 16 or newer, select its command line tools, then run

```sh
./build.sh
open .build/OpenShelf.app
```

The script creates a local ad hoc signed app and checks for both Apple Silicon and Intel slices. Run `swift test` to exercise the shared Swift core on macOS or Linux. The graphical app requires macOS.

## Using the app

- Open the shelf from the menu bar or drag files to the top center of a display. Shake a file horizontally during a drag to summon a movable basket. Both windows share one collection.
- Drag one item or use **Drag all**. Right-click for Finder, Quick Look, ZIP, text recognition and image conversion. Clear removes references from the shelf. Copy-only dragging is enabled by default.
- Use the camera button for an interactive screenshot saved to Pictures. macOS may ask for screen recording access.
- Clipboard history is opt-in and held in memory. It skips common concealed and transient markers. Unmarked secrets may still be captured. Click an entry to copy it again.
- Notes, tasks, file paths and imported manifest metadata persist in plain JSON under `~/Library/Application Support/OpenShelf/board.json`. Focus timers and stay-awake sessions end when the app quits.

## Compatibility

Settings can read the installed `iordv.Droppy` preferences domain or a JSON or plist file. The importer recognizes autoRemove, protectOriginals, clipboardHistoryLimit (1–500), clipboardRejectDuplicates and clipboardEnabled. Import can disable clipboard monitoring. Turning it on requires manual opt-in. Settings migration is one-way and has only been tested with synthetic data.

Droplets accepts a .droplet bundle, a folder containing droplet.json or a standalone manifest. It catalogs identity, version, summary and capabilities. It does not execute native DroppyKit code. Real-world manifest variants, Droppy settings exports and native plug-in support still need work.

The current scope excludes accounts. Major gaps include media and system HUDs, lock screen widgets, cloud and local transfer services, advanced clipboard formats and many third-party integrations. No Droppy binaries or assets are included.

## Manual checks on macOS

Use disposable files to check Finder drag and drop on both architectures. Verify that a canceled drag keeps the selection with auto-remove enabled, a successful copy leaves the originals intact, and duplicate paths appear once. Relaunch to check persistence. Check window placement on a second display and a Mac without a notch.

## License

Apache-2.0. See [LICENSE](LICENSE).
