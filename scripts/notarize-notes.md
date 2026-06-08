# Perch — Code Signing & Notarization

This project ships an unsigned DMG by default (see `build-dmg.sh`). For real
distribution you need an Apple Developer account and must sign + notarize.

## One-time setup

1. Enroll in the [Apple Developer Program](https://developer.apple.com/programs/) (~$99/year).
2. In Xcode → Settings → Accounts, add your Apple ID with the team.
3. Create a **Developer ID Application** certificate for the team.
4. Create an **App-Specific Password** at [appleid.apple.com](https://appleid.apple.com) (used by `notarytool`).
5. Store the credentials in keychain:
   ```bash
   xcrun notarytool store-credentials perch-notary \
     --apple-id "you@example.com" \
     --team-id  "ABC123DEF4" \
     --password "xxxx-xxxx-xxxx-xxxx"
   ```

## Release build (signed)

Use the release DMG script with signing enabled:

```bash
SIGN_RELEASE=1 \
DEVELOPMENT_TEAM=ABC123DEF4 \
CODE_SIGN_IDENTITY="Developer ID Application: Your Name (ABC123DEF4)" \
scripts/build-dmg.sh
```

Or invoke `xcodebuild` directly:

```bash
xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Release \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Developer ID Application: Your Name (ABC123DEF4)" \
  DEVELOPMENT_TEAM=ABC123DEF4 \
  build
```

## Notarize the DMG

```bash
# 1. Sign the DMG (the .app inside is already signed by Xcode)
codesign --force --sign "Developer ID Application: Your Name (ABC123DEF4)" \
  --options runtime --timestamp build/Perch.dmg

# 2. Submit to Apple
xcrun notarytool submit build/Perch.dmg --keychain-profile perch-notary --wait

# 3. Staple the ticket so it works offline
xcrun stapler staple build/Perch.dmg
```

## Hardened runtime

`Perch` already enables `ENABLE_HARDENED_RUNTIME = YES`. Make sure the
entitlements file (`Perch/Perch.entitlements`) grants only what Perch needs:
- `com.apple.security.automation.apple-events` — menubar AX control
- `com.apple.security.temporary-exception.apple-events` (if scripting)

Avoid adding broad entitlements; notarization tightens over time.

## Gotchas

- Sparkle updates require an `SUFeedURL` in Info.plist and signed appcast; we
  disabled it with `SUEnableAutomaticChecks=false` while Perch is pre-release.
- If notarytool rejects the submission, open the `.log` URL it returns; 9/10
  failures are hardened-runtime entitlement mismatches.
- The `.app` inside the DMG must be signed **before** creating the DMG;
  resigning after won't work.
- `scripts/build-dmg.sh` intentionally fails fast now. If Release build fails,
  no DMG will be produced.
