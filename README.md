# OpenShelf

yes this is vibe coded, ft. rea, gg at least i admit to slop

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

Settings can read the installed `iordv.Droppy` preferences domain or a JSON or plist file. The importer recognizes shelfEnabled, showOnHover, showOnHoverDelay, autoCollapseDelay, enableHoverHaptic, basketAutoHideDelay, autoRemove, protectOriginals, clipboardHistoryLimit (1–500), clipboardRejectDuplicates and clipboardEnabled. Import can disable clipboard monitoring. Turning it on requires manual opt-in. OpenShelf exports the supported preferences as JSON. Migration from Droppy is one-way and has only been tested with synthetic data.

## Native extensions

Import a .droplet folder or droplet.json from the Droplets tab. The library stores the local path and metadata. Importing never starts an executable. **Open in Droppy** asks the installed Droppy app to open the corresponding Droplet page using its URL scheme. Install and enable DroppyKit plug-ins in Droppy. OpenShelf cannot independently load unmodified DroppyKit binaries.

For independent native execution, run `./Examples/Clock/build.sh` on macOS and import `.build/Clock.droplet`. Choose Run to launch the interactive world clock. Show and Quit manage the separate process.

An OpenShelf-compatible bundle contains `Contents/Resources/droplet.json` (string id, name and version) and `Contents/Applications/OpenShelf.app` with a matching bundle identifier. A developer can ship this companion alongside another plug-in. OpenShelf requests approval on every launch and uses macOS Launch Services. Only run trusted software. Separate processes do not sandbox companion apps or enforce manifest permissions.

The current scope excludes accounts. Major gaps include media and system HUDs, lock screen widgets, cloud and local transfer services, advanced clipboard formats and many third-party integrations. No Droppy binaries or assets are included.

## Manual checks on macOS

Use disposable files to check Finder drag and drop on both architectures. Verify that a canceled drag keeps the selection with auto-remove enabled, a successful copy leaves the originals intact, and duplicate paths appear once. Relaunch to check persistence. Check window placement on a second display and a Mac without a notch.

## License

Apache-2.0. See [LICENSE](LICENSE).

## Thunderstorm and Control

Open Search with Shift–Option–Command–Space or the menu bar. The local launcher searches installed apps, shelf items and OpenShelf pages. It also reads enabled entries in `~/Library/Application Support/Droppy/Thunderstorm/quicklinks.json` and `snippets.json` without modifying those files. Use the ellipsis menu to select a different folder for this session. Type a keyword followed by an argument. Quicklinks support HTTP(S) and named and unnamed arguments, option lists, defaults, dates, times and UUIDs. Snippets copy plain text. Advanced templates, global snippet expansion and Raycast extensions need the full launcher.

The Thunderstorm button sends the current query to Droppy via its search URL scheme. This requires an installed version with Thunderstorm. No Thunderstorm source is bundled. See the [upstream snapshot](https://gitlab.com/droppyformac1/thunderstorm).

Control shows free disk space and a clock, with system volume, emoji, capture and focus actions. Connect to a running Music or Spotify player to request playback control through macOS Automation.
