# Perch Release Checklist

## Product

- First-run permission onboarding is clear.
- Hidden boundary behavior survives restart.
- Global shortcuts work after relaunch.
- App shortcuts open existing apps and launch closed apps.
- Settings backup and import restore expected state.
- Diagnostics report contains useful support context.
- Privacy notes are visible from the app.

## Compatibility

- Test current macOS stable.
- Test latest macOS beta before claiming compatibility.
- Test with notch display.
- Test external display and display disconnect/reconnect.
- Test menu bar with many icons.
- Test after Accessibility permission is revoked.
- Test after Screen Recording permission is revoked.

## Performance

- Idle CPU should stay near zero.
- Refresh loop should not run expensive work more often than needed.
- Memory should not grow after repeatedly opening and closing the panel.

## Distribution

- Release build uses Developer ID signing.
- Hardened runtime is enabled.
- DMG is signed and notarized.
- Sparkle appcast is signed.
- Update feed URL is configured.
- Version and build number are bumped.

## Commercial

- License flow is tested offline and online.
- Trial expiration copy is clear.
- Refund policy is published.
- Support channel is published.
- Crash reporting and analytics, if added, are disclosed and disableable.
