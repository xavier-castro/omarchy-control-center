# Control Center

![1795953093052](image/README/1795953093052.png)

![1795953156560](image/README/1795953156560.png)

![Control Center](assets/control-center.png)

An Omarchy bar widget that opens a right-edge control drawer on the monitor
where it was clicked. The grouped layout puts per-display brightness and volume
sliders above quick settings, with selectable Wi-Fi networks and Bluetooth
devices, battery status, phone actions and mirroring, VPN profiles, and recent
notifications. “View all” keeps notification history inside the drawer canvas,
inspired by Windows Notification Center while following Omarchy's theme.
Colors, spacing, typography, and corner rounding follow the active Omarchy theme
and shell style tokens.

Controls use the installed Omarchy shell APIs and local commands; the plugin
does not start a second shell process. VPN profiles are read from
NetworkManager, and phone status/actions use KDE Connect when it is installed.

## Contributor guidance

See [.agents/skills/omarchy-plugin-dev/SKILL.md](./.agents/skills/omarchy-plugin-dev/SKILL.md)
for the project-specific plugin workflow and references.

## Install

Install and enable the widget with one command:

```sh
omarchy plugin add https://github.com/xavier-castro/omarchy-control-center.git --enable --yes
```

This clones and validates the plugin, then adds it to the right side of the
bar. Plugins run unsandboxed; review the repository before installing. The
command requires Omarchy's plugin management commands and refuses to replace
an existing installation.

The shell watches plugin files and reloads them automatically. To remove the
widget, run:

```sh
omarchy plugin remove xavier-castro.control-center
```

The command asks for confirmation and removes a Git-managed installation
directory, including local changes. If its entry remains in the bar layout,
remove only that entry from `shell.json`. Notification-clear state is kept in
`$XDG_STATE_HOME/omarchy/notifications/control-center-cleared.json` (or
`~/.local/state/omarchy/notifications/control-center-cleared.json` when
`XDG_STATE_HOME` is unset); remove that file separately if no longer needed.

## Requirements

The plugin requires Omarchy's Quattro shell, Quickshell, and Hyprland. Its
system controls use Omarchy's installed helpers and services such as
NetworkManager, BlueZ, PipeWire, and UPower.

Optional integrations:

- KDE Connect (`kdeconnect-cli` and `kdeconnect-sms`) for phone actions.
- Android Debug Bridge (`adb`) and `scrcpy` for Android mirroring; `adb` can
  also provide the phone-lock fallback described below.
- `nmcli` and the relevant NetworkManager VPN plugins for VPN profiles;
  `tailscale` for the Tailscale tile.
- `pactl` for audio stream controls and `sensors` from lm_sensors for CPU
  temperature.
- `hyprmoncfgd`, if used, for display-layout session overrides.

Missing optional integrations leave their associated features unavailable.

## Controls

- The drawer header shows the local date in the Bikram Sambat calendar
  (for example, `२०८३ मंसिर १३`). Month lengths cover BS 2080-2086; BS 2084-2086 are
  provisional and may change when official calendars are published. Dates
  outside this range are reported as unavailable. Data follows
  [nepali-miti&#39;s published calendar comparison](https://github.com/alexblaze/nepali-miti/blob/main/docs/DATA.md).
- Wi-Fi and Bluetooth show their live radio state.
- Wi-Fi networks and Bluetooth devices can be selected from popups inside the
  drawer without leaving the main controls. Available Wi-Fi networks are sorted
  by signal strength, strongest first, and show a percentage when reported.
  Secured personal Wi-Fi networks prompt for a passphrase; enterprise networks
  remain managed by Omarchy's Network panel.
- Each detected display gets its own brightness slider. Unsupported displays
  report that brightness is unavailable.
- Five display buttons arrange one HDMI monitor to the right, left, or above the
  laptop, or show only the HDMI monitor or the laptop (the latter disables HDMI).
  Other outputs are untouched; multiple HDMI outputs are not selected
  automatically. Monitor-dependent buttons are disabled when no HDMI monitor
  is connected. When hyprmoncfgd is running, layouts are applied through its
  session override without changing saved profiles. Otherwise changes are
  runtime-only and may be replaced by a configuration reload.
- Audio controls adjust volume, mute state, and the selected output device.
- Media controls show up to two players side by side, with artwork and playback
  controls when available. Each browser has one card, preferring currently
  playing media. When more than two cards are available, playing media takes
  priority.
  Audio streams are also shown using `pactl`, with a mute button when a stream
  can be identified. Stream-only cards use a
  placeholder and disable playback controls because audio streams do not
  expose artwork or playback actions; videos without an audio stream cannot
  be discovered this way.
- VPN and WireGuard profiles discovered by NetworkManager can be connected or
  disconnected from a popup; the VPN tile shows the first connected profile's
  name. Available types depend on installed NetworkManager plugins. The adjacent
  Tailscale tile connects or disconnects Tailscale without
  changing its settings; login or operator authorization may be required.
- KDE Connect devices are discovered when the phone page opens; pair a new
  device in KDE Connect, and use Ping, Ring, Lock, Send file, Clipboard, and
  Messages when connected. The phone card shows its battery, cellular signal,
  and reachable IP address when KDE Connect provides them. Unpaired devices
  are not listed in the drawer.
- Phone Lock uses KDE Connect when the phone exposes its lock capability.
  Otherwise it requires an authorized USB or wireless ADB connection, matched
  to the phone's KDE Connect IPv4 address. ADB turns off the screen and checks
  whether Android reports the lock screen; phone security settings still apply.
- Android screen mirroring uses `scrcpy` over Wi‑Fi: the phone is located through KDE Connect's
  connections and reached with `adb connect` (Wireless debugging paired once from the phone page with a code, or `adb tcpip 5555` via the
  "Set up Wi‑Fi" button after one USB connection). Already authorized USB devices work too.
  The Mirror button is highlighted while a mirroring session started here is running.
- Laptop battery status is shown at the bottom through UPower. While
  discharging, the panel displays UPower's remaining-time estimate when
  available; it does not invent an estimate when the service has none. When
  charging is held at a threshold it shows “Holding”. The clickable battery
  icon has a circular charge indicator, green when plugged in, and expands
  available Omarchy power profiles for the current power source.
- The footer shows CPU and RAM usage, CPU package temperature, and free-space
  percentages for `/` and `/home`. Temperature uses `sensors` (lm_sensors); unavailable
  readings are shown as a dash.
- Recent notifications are read from Omarchy's local notification history and
  rendered as plain text; “View all” opens the full history in the drawer.
  “Clear all” hides existing history from this drawer across restarts; Omarchy's
  own notification history and active notifications are not deleted.
- Failed commands, invalid notification history, and unavailable services are
  reported in the panel.

English strings are in `i18n/en.json`; Omarchy's translation loader falls back
to English for languages without a plugin catalog yet.

## License

The plugin is licensed under the [MIT License](LICENSE). See
[THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES) for the calendar data attribution.

## Tests

Run the focused QML model tests with:

```sh
QT_QPA_PLATFORM=offscreen QML_IMPORT_PATH="$PWD/tests/imports" \
  /usr/lib/qt6/bin/qmltestrunner -input tests
```
