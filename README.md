# Perch

Perch is a macOS menu bar utility for keeping status items tidy and assigning quick app shortcuts.

Perch focuses on a small workflow:

- A draggable menu bar boundary inspired by Hidden Bar.
- A compact Popover for hiding or revealing managed menu bar items.
- Global shortcuts for opening apps and summoning the Perch panel.
- App search, pinning, and shortcut assignment without resource monitoring noise.
- A Perch-native main window for settings, scenes, diagnostics, and backup/restore.
- Local diagnostics export for support.
- JSON settings backup and restore.

Perch intentionally does not include CPU, memory, foreground-time, network, or battery attribution dashboards.

## Requirements

- macOS 14 or later
- Xcode 16 or later

## Build

Build the debug app locally:

```sh
xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Debug -destination 'platform=macOS' build
```

Build an unsigned local DMG:

```sh
scripts/build-dmg.sh
```

The DMG produced by the script is for local testing only. Signed and notarized distribution requires a Developer ID certificate and notarization setup.

## Permissions

Perch may ask for:

- Accessibility permission, used for menu bar item inspection and hidden-area behavior.
- Screen Recording permission, used by macOS window APIs for menu bar item snapshots. Perch does not save or upload screenshots.
- Login item permission, only if launch at login is enabled.

See [PRIVACY.md](PRIVACY.md) for details.

## Documentation

- [Privacy notes](PRIVACY.md)
- [Release checklist](RELEASE_CHECKLIST.md)
- [Support playbook](SUPPORT.md)
- [Contributing guide](CONTRIBUTING.md)
- [Notices](NOTICE.md)

## Upstream

Perch is a modified work based on [Ice](https://github.com/jordanbaird/Ice). See [NOTICE.md](NOTICE.md) for attribution.

## License

Perch is distributed under the GNU General Public License version 3. See [LICENSE](LICENSE).
