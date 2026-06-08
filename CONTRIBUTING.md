# Contributing

Thanks for your interest in Perch.

## Development

Requirements:

- macOS 14 or later
- Xcode 16 or later

Build locally:

```sh
xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Debug -destination 'platform=macOS' build
```

Please keep changes focused. Perch is intentionally scoped around menu bar visibility, app shortcuts, scenes, diagnostics, and local-first settings.

## Pull Requests

- Describe the user-facing behavior changed.
- Include the build or test command you ran.
- Avoid committing build products, local design drafts, or generated archives.
- Keep GPL-3.0 licensing and upstream Ice attribution intact.

## Code of Conduct

Participation is covered by the project [Code of Conduct](CODE_OF_CONDUCT.md).
