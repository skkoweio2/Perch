# Perch Support Playbook

## Ask Users For

- Perch version and macOS version.
- Whether the issue happens after restarting Perch.
- Whether Accessibility and Screen Recording permissions are enabled.
- Diagnostic report from Settings → Diagnostics.
- Whether they use external displays or a notch MacBook.

## Common Issues

### Hidden Area Does Not Move

1. Ask the user to hold Command and drag menu bar icons relative to the Perch boundary.
2. Ask them to use Settings → Reset menu bar position.
3. Ask them to restart Perch.
4. Check Accessibility permission.

### Shortcut Does Not Trigger

1. Check shortcut conflicts in Perch.
2. Ask whether another app owns the same shortcut.
3. Rebind using Shift, Control, Option, or Command plus a normal key.
4. Restart Perch if the global hotkey registration was stale.

### Performance Problems

1. Export diagnostics.
2. Check whether menu bar snapshot refresh loops are triggered repeatedly.
3. Temporarily disable automation rules and retest.
4. Restart Perch and confirm whether the issue returns.

### Permission Problems

Ask the user to remove Perch from System Settings permissions, restart Perch, then grant permission again. macOS sometimes keeps stale permission records after app rebuilds or bundle path changes.
