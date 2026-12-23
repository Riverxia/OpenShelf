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

Import a .droplet folder or droplet.json from the Droplets tab. The library stores the local path and metadata. Importing never starts an executable. Bundles without a native companion appear as manifest only. OpenShelf cannot independently load unmodified DroppyKit binaries.

For independent native execution, run `./Examples/Clock/build.sh` on macOS and import `.build/Clock.droplet`. Choose Run to launch the interactive world clock. Show and Quit manage the separate process.

An OpenShelf-compatible bundle contains `Contents/Resources/droplet.json` (string id, name and version) and `Contents/Applications/OpenShelf.app` with a matching bundle identifier. A developer can ship this companion alongside another plug-in. OpenShelf requests approval on every launch and uses macOS Launch Services. Only run trusted software. Separate processes do not sandbox companion apps or enforce manifest permissions.

The current scope excludes accounts. Major gaps include media and system HUDs, lock screen widgets, cloud and local transfer services, advanced clipboard formats and many third-party integrations. No Droppy binaries or assets are included.

## Manual checks on macOS

Use disposable files to check Finder drag and drop on both architectures. Verify that a canceled drag keeps the selection with auto-remove enabled, a successful copy leaves the originals intact, and duplicate paths appear once. Relaunch to check persistence. Check window placement on a second display and a Mac without a notch.

## License

Apache-2.0. See [LICENSE](LICENSE).

## Fransearch

Press Shift–Option–Command–Space, select Fransearch in the menu bar or use the shelf tab. Fransearch runs inside OpenShelf. No Droppy installation, account or SDK is required.

- Search applications, shelf files, tasks, notes, enabled clipboard history, extensions and commands. Type at least three characters to search Spotlight-indexed files in your home directory. File results reveal the item in Finder.
- Try `(4+5)*3`, `5 mi to km` or `22 c to f`. Press Return on the result to copy it.
- Use Library to create, edit and delete local snippets and HTTP(S) quicklinks. For a search link, use a keyword such as `docs` and a URL such as `https://example.org/?q={argument}`. Then search for `docs Swift`. Named arguments can have defaults and option lists. Date, time and UUID tokens are supported.
- Optionally use the ellipsis menu to import a folder containing Thunderstorm-format snippets.json and quicklinks.json. Enabled entries are copied into the local board in plain text. Imported data can be used after removing the original files. Avoid storing secrets. Global snippet expansion, Raycast extensions and advanced templates are still missing.

Fransearch is independently implemented. The [Thunderstorm snapshot](https://gitlab.com/droppyformac1/thunderstorm) informed file compatibility. No upstream source is bundled.

## Control

Control shows free disk space and a clock, with system volume, emoji, capture and focus actions. Connect to a running Music or Spotify player to request playback control through macOS Automation.
