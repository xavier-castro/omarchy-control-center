---
name: omarchy-plugin-dev
description: Use when creating, modifying, validating, or publishing this Omarchy Quickshell plugin.
---

# Omarchy Plugin Development

This repository is a third-party Omarchy `bar-widget` plugin. Its entry point
is `BarWidget.qml`, and its popup is implemented in `Panel.qml`.

## Before changing the plugin

- Read the [official Omarchy plugin development guide](https://plugins.omarchy.org/develop.html)
  and the [Omarchy shell reference](https://github.com/omacom/omarchy/blob/quattro/docs/omarchy-shell.md).
- Check the installed Omarchy shell sources under `$OMARCHY_PATH/shell` when
  relying on a particular Quickshell type or host API. Treat packaged sources
  as read-only.
- Keep the manifest ID, QML `moduleName`, IPC target, README install commands,
  and plugin directory aligned with `xavier-castro.control-center`.

## Implementation rules

- Extend Omarchy's `BarWidget` contract and preserve the `open`, `close`,
  `toggle`, `opened`, and popout-switch lifecycle methods.
- Keep the popup inside the existing Omarchy shell. Never start a second
  Quickshell process for plugin UI.
- Plugins run unsandboxed in the long-lived shell. Prefer native Quickshell
  services and watched state files over subprocess polling.
- Pass fixed commands as argument arrays. Never interpolate settings, file
  contents, or command output into shell command strings.
- Validate subprocess and file output before using it. Render dynamic text as
  plain text, and show actionable errors instead of silently ignoring failed
  system actions.
- Respect the shell's capability-scoped plugin APIs. Do not work around their
  target restrictions by shelling out to summon unrelated plugins.
- Follow Omarchy's translation and theme conventions; keep user-visible
  strings in `i18n/` and use `Commons.Color` and `Style`.
- Do not install or enable this plugin in a user's live shell unless asked.

## Validation and publishing

Run `omarchy plugin validate .` after manifest changes and lint changed QML
with the installed shell imports, for example:

```sh
qmllint -I "$OMARCHY_PATH/shell" BarWidget.qml Panel.qml QuickTile.qml MonitorBrightnessRow.qml
```

Update the README when controls or install steps change. Commit plugin changes
on the `main` branch and push them to the configured GitHub origin.

## Further reading

- [Official Omarchy plugin guide](https://plugins.omarchy.org/develop.html)
- [Omarchy shell developer notes](https://github.com/omacom/omarchy/blob/quattro/agents/skills/shell-dev.md)
- [Community Omarchy plugin skill](https://github.com/Macs9319/omarchy-plugin-dev/blob/master/SKILL.md)

The community skill is linked as an external reference, not copied into this
repository.
