# Perch Privacy Notes

Perch is designed as a local-first macOS utility.

## Data Perch Uses

- Menu bar item metadata: app name, bundle identifier, icon snapshot, and process identifier.
- Running app metadata: app name, bundle identifier, and icon.
- User settings: shortcuts, active scene, pinned apps, theme color, background color, launch-at-login preference, and hidden-area state.

## Data Perch Does Not Upload

- Perch does not send menu bar contents to a server.
- Perch does not upload screenshots.
- Perch does not collect keystrokes globally beyond registered shortcut combinations.
- Perch does not sell analytics or usage data.

## Permissions

- Accessibility permission may be required for menu bar inspection and interaction boundaries.
- Screen Recording permission may be required by macOS APIs used to detect menu bar item windows. Perch uses this for metadata, not for storing screen images.
- Login item permission is used only when the user enables launch at login.

## Diagnostics

The diagnostic report is generated locally. It includes app version, macOS version, permission status, shortcut summaries, and hidden-area status. Users choose when to copy or export it.

## Future Commercial Build

If licensing, update checks, crash reporting, or purchase activation are added, they must be documented here before release. Crash reporting and analytics should be opt-in or clearly disableable.
