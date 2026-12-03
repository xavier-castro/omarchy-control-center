import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "ControlCenterModel.js" as Model

Ui.Panel {
  id: root
  moduleName: "io.github.aadityapageni.control-center"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property string page: "home"
  property bool drawerEntered: false
  // Horizontal centre of the bar button, in overlay coordinates; the drawer
  // drops down from here. -1 until measured.
  property real anchorCenterX: -1

  function updateAnchorCenter() {
    var anchorWindow = root.anchorItem ? root.anchorItem.QsWindow.window : null
    if (!anchorWindow || !anchorWindow.contentItem) return
    var p = root.anchorItem.mapToItem(anchorWindow.contentItem, root.anchorItem.width / 2, 0)
    root.anchorCenterX = p.x
  }
  property bool focusPrimed: false
  property string errorKey: ""
  property string wifiMessageKey: ""
  property string bluetoothMessageKey: ""
  property string vpnMessage: ""
  property string vpnStatusError: ""
  property string phoneActionMessage: ""
  property string phoneMirrorMessage: ""
  property string pendingPhoneAction: ""
  property string phoneShareDeviceId: ""
  property var vpnProfiles: []
  property bool vpnKnown: false
  property string tailscaleState: ""
  property string tailscaleMessage: ""
  property string tailscaleStatusError: ""
  property var pairedPhones: []
  property var availablePhones: []
  property var phoneDevices: []
  property var phoneMirrorDevices: []
  property bool phoneChecked: false
  property bool phoneToolAvailable: true
  property bool phoneMirrorDevicesChecked: false
  property bool wifiMirrorBusy: false
  property var wifiMirrorPeers: []
  property var wifiMirrorTargets: []
  property int wifiMirrorIndex: 0
  property string pendingWifiSetupSerial: ""
  property bool pairingFormOpen: false
  property string pairingEndpoint: ""
  property string pairingCode: ""
  property string pairingMessage: ""
  property bool pairingBusy: false
  property string bluetoothBusyAddress: ""
  property string pendingBluetoothAction: ""
  readonly property bool notificationHistoryAvailable: notificationHistory.historyAvailable
  readonly property var notificationRows: notificationHistory.rows
  property var activeAudioStreams: []
  property bool audioStreamsUnavailable: false
  property string audioStreamActionError: ""
  property bool audioOutputMenuOpen: false
  property bool sliderDragging: false
  property var selectedWifiNetwork: null
  property string wifiPassphrase: ""
  property var wifiScannerDevice: null
  property bool ownsWifiScanning: false
  property bool ownsBluetoothDiscovery: false
  property bool powerProfilesExpanded: false
  property var availablePowerProfiles: []
  property string activePowerProfile: ""
  property string expectedPowerProfile: ""
  property string powerProfileErrorKey: ""
  property string nepaliDate: Qt.formatDate(new Date(), "dddd, MMMM d")
  readonly property var monitorService: root.bar && root.bar.shell
    ? root.bar.shell.serviceFor(root.moduleName) : null
  readonly property var monitorLayouts: monitorService || monitorFallback.item

  readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
  readonly property var bluetoothDevices: bluetoothAdapter && bluetoothAdapter.devices
    ? bluetoothAdapter.devices.values : []
  readonly property var audioSink: Pipewire.defaultAudioSink
  readonly property var systemBattery: UPower.displayDevice
  readonly property var monitors: Hyprland.monitors ? Hyprland.monitors.values : []
  readonly property var wifiDevice: {
    var devices = Networking.devices ? Networking.devices.values : []
    for (var i = 0; i < devices.length; i++) {
      if (devices[i] && devices[i].type === DeviceType.Wifi) return devices[i]
    }
    return null
  }
  readonly property bool wifiAvailable: Networking.backend === NetworkBackendType.NetworkManager && !!wifiDevice
  readonly property var wifiNetworks: wifiDevice && wifiDevice.networks ? wifiDevice.networks.values : []
  readonly property string wifiQuickStatus: {
    if (!wifiAvailable) return strings.t("state.unavailable")
    if (!Networking.wifiEnabled) return strings.t("state.off")
    for (var i = 0; i < wifiNetworks.length; i++) {
      var network = wifiNetworks[i]
      if (network && network.connected)
        return String(network.name || strings.t("wifi.connected"))
    }
    return strings.t("state.on")
  }
  readonly property string bluetoothQuickStatus: {
    if (bluetoothProcess.running) return strings.t("state.checking")
    if (!bluetoothAdapter) return strings.t("state.off")
    if (!bluetoothAdapter.enabled) return strings.t("state.off")
    for (var i = 0; i < bluetoothDevices.length; i++) {
      var device = bluetoothDevices[i]
      if (device && device.connected)
        return String(device.name || device.deviceName || device.address || strings.t("state.connected"))
    }
    return strings.t("state.on")
  }
  readonly property bool audioAvailable: !!(audioSink && audioSink.audio)
  readonly property real audioVolume: audioAvailable ? audioSink.audio.volume : 0
  readonly property bool audioMuted: audioAvailable ? audioSink.audio.muted : true
  readonly property color cardFill: Style.normalFillFor(
    Commons.Color.foreground, Commons.Color.accent, Commons.Color.urgent)
  readonly property color cardBorder: "transparent"
  readonly property int cardBorderWidth: 0
  readonly property bool systemBatteryAvailable: !!(systemBattery && systemBattery.isPresent
    && isFinite(Number(systemBattery.percentage))
    && Number(systemBattery.percentage) >= 0 && Number(systemBattery.percentage) <= 1)
  readonly property int systemBatteryPercent: systemBatteryAvailable
    ? Math.round(Number(systemBattery.percentage) * 100) : -1
  readonly property bool systemBatteryHolding: Model.batteryIsHolding(systemBattery, UPower.onBattery,
    UPowerDeviceState.Charging, UPowerDeviceState.PendingCharge, UPowerDeviceState.FullyCharged)
  readonly property bool systemBatteryCharging: !!(systemBattery
    && systemBattery.state === UPowerDeviceState.Charging && !systemBatteryHolding)
  readonly property bool systemBatteryDischarging: !!(systemBattery
    && systemBattery.state === UPowerDeviceState.Discharging)
  readonly property var systemBatteryTimeRemaining: systemBattery && !systemBatteryCharging
    && systemBattery.state === UPowerDeviceState.Discharging
    ? Model.remainingBatteryTime(systemBattery.timeToEmpty) : null
  readonly property var audioSinkOptions: {
    var result = []
    var nodes = Pipewire.nodes ? Pipewire.nodes.values : []
    for (var i = 0; i < nodes.length; i++) {
      var node = nodes[i]
      if (!node || !node.isSink || node.isStream) continue
      var label = String(node.description || node.name || "")
      result.push({ label: label, node: node })
    }
    return result
  }
  readonly property int audioSinkIndex: {
    for (var i = 0; i < audioSinkOptions.length; i++) {
      var option = audioSinkOptions[i]
      if (option.node === audioSink
          || (option.node && audioSink && option.node.id === audioSink.id)) return i
    }
    return -1
  }
  readonly property var availablePhone: {
    for (var i = 0; i < phoneDevices.length; i++) {
      if (phoneDevices[i].paired && phoneDevices[i].available) return phoneDevices[i]
    }
    return null
  }
  readonly property var pairedPhoneDevices: phoneDevices.filter(function(device) { return device.paired })
  readonly property var displayPageTitle: {
    if (page === "phone") return strings.t("page.phone")
    if (page === "notifications") return strings.t("page.notifications")
    return nepaliDate !== "" ? nepaliDate : strings.t("panel.nepaliDateUnavailable")
  }

  function open() {
    if (!opened) page = "home"
    controller.show()
  }

  function close() {
    controller.hide()
  }

  function toggle() {
    if (opened) close()
    else open()
  }

  function switchPanel(direction) {
    if (bar && typeof bar.switchPanelFrom === "function")
      return bar.switchPanelFrom(hostWidget || root, direction)
    return false
  }

  function toggleWifi() {
    if (wifiAvailable) Networking.wifiEnabled = !Networking.wifiEnabled
  }

  function toggleBluetooth() {
    if (bluetoothProcess.running) return
    errorKey = ""
    // The adapter disappears while Bluetooth is soft-blocked, so a missing one means "off".
    bluetoothProcess.command = [
      "omarchy-bluetooth-power",
      bluetoothAdapter && bluetoothAdapter.enabled ? "off" : "on"
    ]
    bluetoothProcess.running = true
  }

  function setAudioVolume(value) {
    if (!audioAvailable) return
    var volume = Model.volumeFromPercent(value)
    if (volume !== null) audioSink.audio.volume = volume
  }

  function wifiNetworkName(network) {
    return network ? String(network.name || "") : ""
  }

  function selectWifiNetwork(network) {
    var action = Model.wifiAction(network, WifiSecurityType.Open, WifiSecurityType.Owe)
    wifiMessageKey = ""
    if (action === "disconnect") {
      network.disconnect()
      selectedWifiNetwork = null
      wifiPassphrase = ""
    } else if (action === "connect") {
      network.connect()
      selectedWifiNetwork = null
      wifiPassphrase = ""
    } else if (action === "credentials") {
      if (Model.isEnterpriseWifi(network, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap)) {
        wifiMessageKey = "wifi.enterpriseUnsupported"
        return
      }
      selectedWifiNetwork = network
      wifiPassphrase = ""
    }
  }

  function submitWifiPassphrase() {
    if (!selectedWifiNetwork || wifiPassphrase === "") return
    selectedWifiNetwork.connectWithPsk(wifiPassphrase)
    selectedWifiNetwork = null
    wifiPassphrase = ""
    wifiMessageKey = ""
  }

  function startWifiScan() {
    if (!wifiAvailable || !wifiDevice) {
      wifiMessageKey = "wifi.unavailable"
      return
    }
    if (!Networking.wifiEnabled) {
      wifiMessageKey = ""
      return
    }
    stopWifiScan()
    wifiScannerDevice = wifiDevice
    ownsWifiScanning = !wifiScannerDevice.scannerEnabled
    wifiScannerDevice.scannerEnabled = true
    wifiScanTimer.restart()
  }

  function stopWifiScan() {
    wifiScanTimer.stop()
    if (wifiScannerDevice && ownsWifiScanning)
      wifiScannerDevice.scannerEnabled = false
    wifiScannerDevice = null
    ownsWifiScanning = false
  }

  function startBluetoothScan() {
    if (!bluetoothAdapter || !bluetoothAdapter.enabled) {
      bluetoothMessageKey = "bluetooth.turnOnToScan"
      return
    }
    bluetoothMessageKey = ""
    if (!bluetoothAdapter.discovering) {
      ownsBluetoothDiscovery = true
      bluetoothAdapter.discovering = true
    }
    if (ownsBluetoothDiscovery) bluetoothScanTimer.restart()
  }

  function stopBluetoothScan() {
    bluetoothScanTimer.stop()
    if (ownsBluetoothDiscovery && bluetoothAdapter && bluetoothAdapter.discovering)
      bluetoothAdapter.discovering = false
    ownsBluetoothDiscovery = false
  }

  function selectBluetoothDevice(device) {
    if (!device || bluetoothDeviceProcess.running || !device.address) return
    var action = Model.bluetoothAction(device)
    if (action === "unavailable") return
    bluetoothMessageKey = ""
    bluetoothBusyAddress = String(device.address)
    pendingBluetoothAction = action
    bluetoothDeviceProcess.command = [
      "omarchy-bluetooth-device",
      action,
      String(device.address)
    ]
    bluetoothDeviceProcess.running = true
  }

  function finishBluetoothAction(messageKey) {
    bluetoothBusyAddress = ""
    pendingBluetoothAction = ""
    bluetoothMessageKey = messageKey
  }

  function setDefaultSink(node) {
    if (!node || audioDeviceProcess.running) return
    if (node.id === undefined || !node.name) {
      errorKey = "error.audioOutput"
      return
    }
    errorKey = ""
    Pipewire.preferredDefaultAudioSink = node
    audioDeviceProcess.command = [
      "omarchy-audio-output-set-default",
      String(node.id),
      String(node.name)
    ]
    audioDeviceProcess.running = true
  }

  function parseKdeConnectDevices(raw) {
    return Model.parseKdeConnectDevices(raw)
  }

  function refreshPhones() {
    if (phoneListProcess.running || phoneAvailableProcess.running) return
    phoneChecked = false
    phoneToolAvailable = true
    phoneListProcess.running = true
  }

  function phoneStatusKey() {
    if (!phoneChecked) return "state.checking"
    if (!phoneToolAvailable) return "phone.unavailable"
    if (availablePhone) return "phone.connected"
    return pairedPhones.length > 0 ? "phone.offline" : "phone.notPaired"
  }

  function phoneBatteryLabel(battery) {
    if (!battery || !battery.available) return strings.t("battery.unavailable")
    var charge = Commons.I18n.formatNumber(battery.charge) + "%"
    return battery.charging ? charge + " · " + strings.t("battery.charging") : charge
  }

  function mergePhoneLists() {
    phoneDevices = Model.mergePhoneDevices(pairedPhones, availablePhones)
    phoneChecked = true
    phoneToolAvailable = true
  }

  function runPhoneAction(deviceId, action) {
    if (phoneActionProcess.running || !/^[A-Za-z0-9_-]{1,128}$/.test(deviceId)) return
    if (action === "lock") {
      phoneActionMessage = ""
      phoneMirrorMessage = ""
      phoneLock.start(deviceId)
      return
    }
    var flag = ""
    if (action === "pair") flag = "--pair"
    else if (action === "ping") flag = "--ping"
    else if (action === "ring") flag = "--ring"
    else if (action === "clipboard") flag = "--send-clipboard"
    if (flag === "") return
    phoneActionMessage = ""
    pendingPhoneAction = action
    phoneActionProcess.command = ["kdeconnect-cli", "--device", deviceId, flag]
    phoneActionProcess.running = true
  }

  function sendPhoneFile(deviceId) {
    if (phoneFilePicker.running || phoneActionProcess.running
        || !/^[A-Za-z0-9_-]{1,128}$/.test(deviceId)) return
    phoneShareDeviceId = deviceId
    phoneActionMessage = ""
    phoneFilePicker.command = ["omarchy", "file", "select", "--title", strings.t("phone.sendFile")]
    phoneFilePicker.running = true
    close()
  }

  function openPhoneMessages(deviceId) {
    if (phoneMessagesProcess.running || !/^[A-Za-z0-9_-]{1,128}$/.test(deviceId)) return
    phoneActionMessage = ""
    phoneMessagesProcess.command = ["kdeconnect-sms", "--device", deviceId]
    phoneMessagesProcess.running = true
  }

  function phoneNetworkLabel(details) {
    if (!details || !details.networkType || details.networkType === "Unknown") return ""
    var label = details.networkType
    if (details.networkStrength >= 0 && details.networkStrength <= 4)
      label += " · " + strings.t("phone.signal").arg(Commons.I18n.formatNumber(details.networkStrength))
    return label
  }

  function discoverPhones() {
    if (phoneRefreshProcess.running) return
    phoneActionMessage = ""
    phoneRefreshProcess.running = true
  }

  function openKdeConnect() {
    if (kdeconnectAppProcess.running) return
    phoneActionMessage = ""
    kdeconnectAppProcess.command = ["kdeconnect-app"]
    kdeconnectAppProcess.running = true
  }

  function refreshPhoneMirrors() {
    if (phoneMirrorListProcess.running) return
    phoneMirrorDevicesChecked = false
    phoneMirrorMessage = ""
    phoneMirrorListProcess.running = true
  }

  function mirrorPhone(serial) {
    if (phoneMirrorProcess.running || !/^[A-Za-z0-9._:-]{1,128}$/.test(serial)) return
    phoneMirrorMessage = ""
    phoneMirrorProcess.command = ["scrcpy", "--serial", serial]
    phoneMirrorProcess.running = true
  }

  // Seamless entry point: reuse an already authorized device, otherwise
  // find the phone on the network through KDE Connect and connect ADB to it.
  function mirrorPhoneAuto() {
    if (wifiMirrorBusy || phoneMirrorProcess.running) return
    if (phoneMirrorDevices.length > 0) {
      mirrorPhone(phoneMirrorDevices[0].serial)
      return
    }
    startWifiMirror()
  }

  function startWifiMirror() {
    if (wifiMirrorBusy) return
    wifiMirrorBusy = true
    phoneMirrorMessage = strings.t("phone.mirrorConnecting")
    wifiMirrorPeers = []
    wifiMirrorTargets = []
    wifiMirrorIndex = 0
    wifiPeersProcess.running = true
  }

  function finishWifiMirror(messageKey) {
    wifiMirrorBusy = false
    phoneMirrorMessage = messageKey === "" ? "" : strings.t(messageKey)
  }

  function connectNextWifiTarget() {
    if (wifiMirrorIndex >= wifiMirrorTargets.length) {
      finishWifiMirror("phone.mirrorWifiFailed")
      return
    }
    wifiConnectProcess.command = ["timeout", "5", "adb", "connect", wifiMirrorTargets[wifiMirrorIndex]]
    wifiConnectProcess.running = true
  }

  function openPairingForm() {
    pairingFormOpen = !pairingFormOpen
    pairingMessage = ""
    if (pairingFormOpen && !pairingMdnsProcess.running) pairingMdnsProcess.running = true
  }

  function submitPairing() {
    if (pairingBusy || !Model.isAdbEndpoint(pairingEndpoint) || !/^\d{6}$/.test(pairingCode)) {
      pairingMessage = strings.t("phone.pairInvalid")
      return
    }
    pairingBusy = true
    pairingMessage = ""
    pairingProcess.command = ["adb", "pair", pairingEndpoint, pairingCode]
    pairingProcess.running = true
  }

  function setupWifiMirror(serial) {
    if (wifiMirrorBusy || !/^[A-Za-z0-9._:-]{1,128}$/.test(serial)) return
    wifiMirrorBusy = true
    pendingWifiSetupSerial = serial
    phoneMirrorMessage = strings.t("phone.mirrorConnecting")
    wifiTcpipProcess.command = ["adb", "-s", serial, "tcpip", "5555"]
    wifiTcpipProcess.running = true
  }

  function phoneSummary() {
    if (!availablePhone) return strings.t(phoneStatusKey())
    var battery = availablePhoneBatteryLoader.item
    var label = battery && battery.available ? phoneBatteryLabel(battery) : ""
    return label === "" ? strings.t("phone.connected") : strings.t("phone.connected") + " · " + label
  }

  function batteryRemainingLabel() {
    if (!systemBatteryDischarging) return ""
    if (!systemBatteryTimeRemaining) return strings.t("battery.remainingUnknown")
    if (systemBatteryTimeRemaining.hours > 0) {
      return strings.t("battery.remainingHours")
        .arg(Commons.I18n.formatNumber(systemBatteryTimeRemaining.hours))
        .arg(Commons.I18n.formatNumber(systemBatteryTimeRemaining.minutes))
    }
    return strings.t("battery.remainingMinutes")
      .arg(Commons.I18n.formatNumber(systemBatteryTimeRemaining.minutes))
  }

  function batteryStatusLabel() {
    if (!systemBatteryAvailable) return strings.t("battery.unavailable")
    if (systemBatteryHolding) return strings.t("battery.holding")
    if (systemBatteryCharging) return strings.t("battery.charging")
    if (systemBatteryDischarging) return batteryRemainingLabel()
    if (systemBattery.state === UPowerDeviceState.FullyCharged)
      return strings.t("battery.fullyCharged")
    if (systemBattery.state === UPowerDeviceState.Empty)
      return strings.t("battery.empty")
    if (systemBattery.state === UPowerDeviceState.PendingDischarge)
      return strings.t("battery.remainingUnknown")
    return strings.t("battery.statusUnknown")
  }

  function refreshPowerProfiles() {
    if (!powerProfileListProcess.running && !powerProfileSetProcess.running)
      powerProfileListProcess.running = true
  }

  function setPowerProfile(profile) {
    if (powerProfileListProcess.running || powerProfileSetProcess.running
        || availablePowerProfiles.indexOf(profile) < 0 || profile === activePowerProfile) return
    expectedPowerProfile = profile
    powerProfileErrorKey = ""
    powerProfileSetProcess.command = ["timeout", "15", "omarchy", "powerprofiles", "set", "autodetect", profile]
    powerProfileSetProcess.running = true
  }

  function splitNmcliFields(line) {
    var fields = []
    var field = ""
    var escaped = false
    for (var i = 0; i < line.length; i++) {
      var character = line.charAt(i)
      if (escaped) {
        field += character === "n" ? "\n" : character
        escaped = false
      } else if (character === "\\") {
        escaped = true
      } else if (character === ":") {
        fields.push(field)
        field = ""
      } else {
        field += character
      }
    }
    if (escaped) field += "\\"
    fields.push(field)
    return fields
  }

  function parseVpnProfiles(raw) {
    var text = String(raw || "")
    if (text.length > 262144) return null
    var profiles = []
    var lines = text.split("\n")
    for (var i = 0; i < lines.length && profiles.length < 64; i++) {
      if (lines[i] === "") continue
      var fields = splitNmcliFields(lines[i])
      if (fields.length < 3 || fields[0] === "") continue
      var type = fields[1].toLowerCase()
      if (type !== "vpn" && type !== "wireguard") continue
      profiles.push({
        name: fields[0].slice(0, 160),
        type: type,
        connected: fields[2] !== "" && fields[2] !== "--"
      })
    }
    return profiles
  }

  function refreshVpn(background) {
    if (vpnListProcess.running || vpnActionProcess.running) return
    if (!background) {
      vpnKnown = false
      vpnMessage = ""
    }
    vpnListProcess.running = true
  }

  function toggleVpn(profile) {
    if (!profile || vpnActionProcess.running) return
    vpnMessage = ""
    var action = profile.connected ? "down" : "up"
    vpnActionProcess.command = [
      "nmcli",
      "--wait",
      "15",
      "connection",
      action,
      "id",
      profile.name
    ]
    vpnActionProcess.running = true
  }

  readonly property bool vpnConnected: {
    for (var i = 0; i < vpnProfiles.length; i++) {
      if (vpnProfiles[i].connected) return true
    }
    return false
  }

  function vpnStatusText() {
    if (!vpnKnown) return strings.t("state.checking")
    if (vpnStatusError !== "") return strings.t("state.unavailable")
    if (!vpnProfiles.length) return strings.t("vpn.none")
    return vpnConnected ? Model.connectedVpnName(vpnProfiles) : strings.t("state.disconnected")
  }

  function refreshTailscale() {
    if (!tailscaleStatusProcess.running && !tailscaleActionProcess.running)
      tailscaleStatusProcess.running = true
  }

  function setStreamMuted(id, muted) {
    var command = Model.streamMuteCommand(id, muted)
    if (command === null || audioStreamMuteProcess.running) return
    audioStreamActionError = ""
    audioStreamMuteProcess.command = command
    audioStreamMuteProcess.running = true
  }

  function toggleTailscale() {
    var command = Model.tailscaleCommand(tailscaleState)
    if (tailscaleActionProcess.running || command === null) return
    tailscaleMessage = ""
    tailscaleActionProcess.command = command
    tailscaleActionProcess.running = true
  }

  function tailscaleStatusText() {
    if (tailscaleActionProcess.running) return strings.t("state.checking")
    if (tailscaleStatusError !== "" || tailscaleState === "Unavailable") return strings.t("state.unavailable")
    if (tailscaleState === "") return strings.t("state.checking")
    if (tailscaleState === "Running") return strings.t("state.connected")
    if (tailscaleState === "Stopped") return strings.t("state.disconnected")
    if (tailscaleState === "NeedsLogin") return strings.t("tailscale.needsLogin")
    return strings.t("state.checking")
  }

  onOpenedChanged: {
    if (opened) {
      page = "home"
      drawerEntered = false
      audioOutputMenuOpen = false
      focusPrimed = false
      focusPrimeTimer.stop()
      closeTimer.stop()
      if (bar) bar.requestPopout(hostWidget || root)
      updateAnchorCenter()
      Qt.callLater(function() {
        if (!root.opened) return
        root.updateAnchorCenter()
        if (surface.contentReady) root.drawerEntered = true
        keyCatcher.forceActiveFocus()
        if (surface.backingWindowVisible) focusPrimeTimer.restart()
        root.refreshVpn()
        root.refreshPhones()
        root.refreshPhoneMirrors()
        for (var i = 0; i < displayRepeater.count; i++) {
          var row = displayRepeater.itemAt(i)
          if (row) row.refresh()
        }
      })
    } else {
      sliderDragging = false
      powerProfilesExpanded = false
      stopWifiScan()
      stopBluetoothScan()
      if (bar && bar.activePopout === (hostWidget || root))
        bar.releasePopout(hostWidget || root)
      drawerEntered = false
      focusPrimed = false
      focusPrimeTimer.stop()
      closeTimer.interval = popoutSwitchClosing ? 0 : 190
      closeTimer.restart()
    }
  }

  onPageChanged: {
    if (page !== "wifi") stopWifiScan()
    if (page !== "bluetooth") stopBluetoothScan()
    if (page === "wifi") wifiMessageKey = ""
    if (page === "bluetooth") bluetoothMessageKey = ""
    if (page === "wifi" || page === "bluetooth" || page === "vpn") connectivityPopup.open()
    else connectivityPopup.close()
    if (page === "phone" && opened) {
      Qt.callLater(function() {
        if (root.opened && root.page === "phone") {
          root.discoverPhones()
          root.refreshPhoneMirrors()
        }
      })
    }
  }

  Component.onDestruction: {
    stopWifiScan()
    stopBluetoothScan()
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  Loader {
    id: monitorFallback
    active: !root.monitorService
    sourceComponent: MonitorLayoutController {}
  }

  PhoneLockController {
    id: phoneLock
    onFinished: function(messageKey) { root.phoneActionMessage = strings.t(messageKey) }
  }

  NotificationHistory {
    id: notificationHistory
    property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
      + "/omarchy/notifications"
    historyPath: stateDir + "/history.json"
    clearedPath: stateDir + "/control-center-cleared.json"
  }

  Process {
    id: bluetoothProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorKey = "error.bluetooth"
    }
  }

  // omarchy-bluetooth-device always exits 0, so the outcome is read back from BlueZ.
  Process {
    id: bluetoothDeviceProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.finishBluetoothAction("bluetooth.actionFailed")
        return
      }
      bluetoothVerifyProcess.command = ["bluetoothctl", "info", root.bluetoothBusyAddress]
      bluetoothVerifyProcess.running = true
    }
    function onErrorOccurred(error) { root.finishBluetoothAction("bluetooth.actionFailed") }
  }

  Process {
    id: bluetoothVerifyProcess
    stdout: StdioCollector { id: bluetoothVerifyOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var connected = /Connected:\s*yes/.test(bluetoothVerifyOutput.text)
      var wanted = root.pendingBluetoothAction !== "disconnect"
      var ok = root.pendingBluetoothAction === "forget" || connected === wanted
      root.finishBluetoothAction(ok ? "" : root.pendingBluetoothAction === "disconnect"
        ? "bluetooth.actionFailed" : "bluetooth.connectFailed")
    }
    function onErrorOccurred(error) { root.finishBluetoothAction("bluetooth.actionFailed") }
  }

  Timer {
    id: wifiScanTimer
    interval: 12000
    repeat: false
    onTriggered: root.stopWifiScan()
  }

  Timer {
    id: bluetoothScanTimer
    interval: 12000
    repeat: false
    onTriggered: root.stopBluetoothScan()
  }

  Process {
    id: audioDeviceProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorKey = "error.audioOutput"
    }
  }

  Process {
    id: powerProfileListProcess
    command: ["timeout", "8", "omarchy", "powerprofiles", "list", "--active-state"]
    stdout: StdioCollector { id: powerProfileListOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = exitCode === 0 ? Model.powerProfiles(powerProfileListOutput.text) : null
      if (!result) {
        root.availablePowerProfiles = []
        root.powerProfileErrorKey = "battery.profilesUnavailable"
      } else {
        root.availablePowerProfiles = result.profiles
        root.activePowerProfile = result.active
        if (root.expectedPowerProfile !== "") {
          root.powerProfileErrorKey = result.active === root.expectedPowerProfile ? "" : "battery.profileFailed"
          root.expectedPowerProfile = ""
        } else if (root.powerProfileErrorKey === "battery.profilesUnavailable") {
          root.powerProfileErrorKey = ""
        }
      }
    }
    function onErrorOccurred(error) {
      root.availablePowerProfiles = []
      root.powerProfileErrorKey = "battery.profilesUnavailable"
    }
  }

  Process {
    id: powerProfileSetProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.expectedPowerProfile = ""
        root.powerProfileErrorKey = "battery.profileFailed"
      }
      Qt.callLater(root.refreshPowerProfiles)
    }
    function onErrorOccurred(error) {
      root.expectedPowerProfile = ""
      root.powerProfileErrorKey = "battery.profileFailed"
      Qt.callLater(root.refreshPowerProfiles)
    }
  }

  Timer {
    interval: 5000
    running: root.opened && root.page === "home" && root.powerProfilesExpanded
    repeat: true
    onTriggered: root.refreshPowerProfiles()
  }

  Timer {
    interval: 60000
    repeat: true
    triggeredOnStart: true
    running: root.opened
    onTriggered: root.nepaliDate = Qt.formatDate(new Date(), "dddd, MMMM d")
  }

  Timer {
    interval: 3000
    repeat: true
    triggeredOnStart: true
    running: root.opened && root.page === "home"
    onTriggered: if (!audioStreamsProcess.running) audioStreamsProcess.running = true
  }

  Process {
    id: audioStreamsProcess
    command: ["timeout", "3", "pactl", "-f", "json", "list", "sink-inputs"]
    stdout: StdioCollector { id: audioStreamsOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var rows = exitCode === 0 ? Model.audioStreams(audioStreamsOutput.text) : null
      root.audioStreamsUnavailable = rows === null
      var next = rows === null ? [] : rows
      if (JSON.stringify(root.activeAudioStreams) !== JSON.stringify(next))
        root.activeAudioStreams = next
    }
    function onErrorOccurred(error) {
      root.audioStreamsUnavailable = true
      root.activeAudioStreams = []
    }
  }

  Process {
    id: audioStreamMuteProcess
    stderr: StdioCollector { id: audioStreamMuteError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0)
        root.audioStreamActionError = String(audioStreamMuteError.text || "").trim().slice(0, 220)
          || strings.t("media.muteFailed")
      if (!audioStreamsProcess.running) audioStreamsProcess.running = true
    }
    function onErrorOccurred(error) {
      root.audioStreamActionError = strings.t("media.muteFailed")
    }
  }

  Process {
    id: phoneListProcess
    command: ["timeout", "4", "busctl", "--user", "--json=short", "call",
      "org.kde.kdeconnect", "/modules/kdeconnect", "org.kde.kdeconnect.daemon",
      "deviceNames", "bb", "false", "true"]
    stdout: StdioCollector { id: pairedPhoneOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = Model.parseKdeConnectDeviceNames(pairedPhoneOutput.text)
      if (exitCode !== 0 || result === null) {
        root.phoneToolAvailable = false
        root.phoneChecked = true
        root.pairedPhones = []
        root.availablePhones = []
        root.phoneDevices = []
        return
      }
      root.pairedPhones = result
      phoneAvailableProcess.running = true
    }
    function onErrorOccurred(error) {
      root.phoneToolAvailable = false
      root.phoneChecked = true
      root.phoneDevices = []
    }
  }

  Process {
    id: phoneAvailableProcess
    command: ["timeout", "4", "busctl", "--user", "--json=short", "call",
      "org.kde.kdeconnect", "/modules/kdeconnect", "org.kde.kdeconnect.daemon",
      "deviceNames", "bb", "true", "true"]
    stdout: StdioCollector { id: availablePhoneOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = Model.parseKdeConnectDeviceNames(availablePhoneOutput.text)
      if (exitCode !== 0 || result === null) {
        root.availablePhones = []
        root.phoneDevices = []
        root.phoneToolAvailable = false
        root.phoneChecked = true
        return
      }
      root.availablePhones = result
      root.mergePhoneLists()
    }
    function onErrorOccurred(error) {
      root.availablePhones = []
      root.phoneDevices = []
      root.phoneToolAvailable = false
      root.phoneChecked = true
    }
  }

  Process {
    id: phoneActionProcess
    onExited: function(exitCode) {
      root.phoneActionMessage = strings.t(exitCode === 0 ? "phone.actionSent" : "phone.actionFailed")
      if (exitCode === 0 && root.pendingPhoneAction === "pair")
        Qt.callLater(function() { root.refreshPhones() })
      root.pendingPhoneAction = ""
    }
    function onErrorOccurred(error) {
      root.phoneActionMessage = strings.t("phone.actionFailed")
      root.pendingPhoneAction = ""
    }
  }

  Process {
    id: phoneFilePicker
    stdout: StdioCollector { id: phoneFileOutput; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 1) return
      var path = String(phoneFileOutput.text || "").replace(/\n$/, "")
      var reachable = root.phoneDevices.some(function(phone) {
        return phone.id === root.phoneShareDeviceId && phone.paired && phone.available
      })
      if (exitCode !== 0 || path.length === 0 || path.length > 4096 || path.charAt(0) !== "/"
          || path.indexOf("\u0000") >= 0 || !reachable || phoneActionProcess.running) {
        root.phoneActionMessage = strings.t("phone.shareFailed")
        return
      }
      root.pendingPhoneAction = "share"
      phoneActionProcess.command = ["kdeconnect-cli", "--device", root.phoneShareDeviceId, "--share", path]
      phoneActionProcess.running = true
    }
    function onErrorOccurred(error) { root.phoneActionMessage = strings.t("phone.shareFailed") }
  }

  Process {
    id: phoneMessagesProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.phoneActionMessage = strings.t("phone.messagesFailed")
    }
    function onErrorOccurred(error) { root.phoneActionMessage = strings.t("phone.messagesFailed") }
  }

  Process {
    id: phoneRefreshProcess
    command: ["kdeconnect-cli", "--refresh"]
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.phoneActionMessage = strings.t("phone.discoveryFailed")
        return
      }
      root.refreshPhones()
    }
    function onErrorOccurred(error) {
      root.phoneActionMessage = strings.t("phone.discoveryFailed")
    }
  }

  Process {
    id: kdeconnectAppProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.phoneActionMessage = strings.t("phone.pairingAppFailed")
    }
    function onErrorOccurred(error) {
      root.phoneActionMessage = strings.t("phone.pairingAppFailed")
    }
  }

  Process {
    id: phoneMirrorListProcess
    command: ["adb", "devices", "-l"]
    stdout: StdioCollector { id: adbDevicesOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = Model.parseAdbDevices(adbDevicesOutput.text)
      root.phoneMirrorDevicesChecked = true
      if (exitCode !== 0 || result === null) {
        root.phoneMirrorDevices = []
        root.phoneMirrorMessage = strings.t("phone.mirrorUnavailable")
        return
      }
      root.phoneMirrorDevices = result
      root.phoneMirrorMessage = ""
    }
    function onErrorOccurred(error) {
      root.phoneMirrorDevicesChecked = true
      root.phoneMirrorDevices = []
      root.phoneMirrorMessage = strings.t("phone.mirrorUnavailable")
    }
  }

  Process {
    id: wifiPeersProcess
    command: ["ss", "-tnpH"]
    stdout: StdioCollector { id: wifiPeersOutput; waitForEnd: true }
    onExited: function(exitCode) {
      root.wifiMirrorPeers = Model.parseKdeConnectPeers(wifiPeersOutput.text)
      wifiMdnsProcess.running = true
    }
    function onErrorOccurred(error) { root.finishWifiMirror("phone.mirrorWifiFailed") }
  }

  Process {
    id: wifiMdnsProcess
    command: ["timeout", "5", "adb", "mdns", "services"]
    stdout: StdioCollector { id: wifiMdnsOutput; waitForEnd: true }
    onExited: function(exitCode) {
      root.wifiMirrorTargets = Model.wirelessAdbTargets(
        root.wifiMirrorPeers, Model.parseAdbMdns(wifiMdnsOutput.text))
      root.wifiMirrorIndex = 0
      root.connectNextWifiTarget()
    }
    function onErrorOccurred(error) { root.finishWifiMirror("phone.mirrorUnavailable") }
  }

  Process {
    id: wifiConnectProcess
    stdout: StdioCollector { id: wifiConnectOutput; waitForEnd: true }
    onExited: function(exitCode) {
      if (Model.adbConnectSucceeded(wifiConnectOutput.text)) {
        wifiVerifyProcess.running = true
        return
      }
      if (Model.adbNeedsApproval(wifiConnectOutput.text)) {
        root.finishWifiMirror("phone.mirrorApprove")
        return
      }
      root.wifiMirrorIndex += 1
      root.connectNextWifiTarget()
    }
    function onErrorOccurred(error) { root.finishWifiMirror("phone.mirrorUnavailable") }
  }

  // `adb connect` also reports success for a device still waiting for approval.
  Process {
    id: wifiVerifyProcess
    command: ["adb", "devices"]
    stdout: StdioCollector { id: wifiVerifyOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var target = root.wifiMirrorTargets[root.wifiMirrorIndex]
      var state = Model.adbDeviceState(wifiVerifyOutput.text, target)
      if (state === "device") {
        root.finishWifiMirror("")
        root.mirrorPhone(target)
        root.refreshPhoneMirrors()
      } else if (state === "unauthorized") {
        root.finishWifiMirror("phone.mirrorApprove")
      } else {
        root.wifiMirrorIndex += 1
        root.connectNextWifiTarget()
      }
    }
    function onErrorOccurred(error) { root.finishWifiMirror("phone.mirrorUnavailable") }
  }

  Process {
    id: pairingMdnsProcess
    command: ["timeout", "5", "adb", "mdns", "services"]
    stdout: StdioCollector { id: pairingMdnsOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var endpoint = Model.parseAdbPairing(pairingMdnsOutput.text)
      if (endpoint && root.pairingEndpoint === "") root.pairingEndpoint = endpoint
    }
  }

  Process {
    id: pairingProcess
    stdout: StdioCollector { id: pairingOutput; waitForEnd: true }
    stderr: StdioCollector { id: pairingError; waitForEnd: true }
    onExited: function(exitCode) {
      root.pairingBusy = false
      if (Model.adbPairSucceeded(pairingOutput.text)) {
        root.pairingFormOpen = false
        root.pairingCode = ""
        root.pairingMessage = ""
        root.startWifiMirror()
      } else {
        root.pairingMessage = strings.t("phone.pairFailed")
      }
    }
    function onErrorOccurred(error) {
      root.pairingBusy = false
      root.pairingMessage = strings.t("phone.pairFailed")
    }
  }

  Process {
    id: wifiTcpipProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.finishWifiMirror("phone.mirrorSetupFailed")
        return
      }
      wifiSetupDelay.restart()
    }
    function onErrorOccurred(error) { root.finishWifiMirror("phone.mirrorUnavailable") }
  }

  // adbd restarts in TCP mode after `adb tcpip`, so give it a moment.
  Timer {
    id: wifiSetupDelay
    interval: 1500
    onTriggered: {
      root.wifiMirrorBusy = false
      root.startWifiMirror()
    }
  }

  Process {
    id: phoneMirrorProcess
    stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector { id: phoneMirrorError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        var detail = String(phoneMirrorError.text || "").trim().slice(0, 180)
        root.phoneMirrorMessage = detail === ""
          ? strings.t("phone.mirrorFailed")
          : strings.t("phone.mirrorFailedWithDetail").arg(detail)
      }
    }
    function onErrorOccurred(error) {
      root.phoneMirrorMessage = strings.t("phone.mirrorFailed")
    }
  }

  Process {
    id: vpnListProcess
    command: ["nmcli", "-t", "--escape", "yes", "-f", "NAME,TYPE,DEVICE", "connection", "show"]
    stdout: StdioCollector { id: vpnListOutput; waitForEnd: true }
    stderr: StdioCollector { id: vpnListError; waitForEnd: true }
    onExited: function(exitCode) {
      var result = root.parseVpnProfiles(vpnListOutput.text)
      root.vpnKnown = true
      if (exitCode !== 0 || result === null) {
        root.vpnProfiles = []
        root.vpnStatusError = String(vpnListError.text || "").trim().slice(0, 220)
        if (root.vpnStatusError === "") root.vpnStatusError = strings.t("error.vpnStatus")
        return
      }
      root.vpnStatusError = ""
      root.vpnProfiles = result
    }
  }

  Timer {
    interval: 5000
    repeat: true
    triggeredOnStart: true
    running: root.opened
    onTriggered: {
      root.refreshTailscale()
      root.refreshVpn(true)
    }
  }

  Process {
    id: tailscaleStatusProcess
    command: ["timeout", "5", "tailscale", "status", "--json", "--peers=false"]
    stdout: StdioCollector { id: tailscaleStatusOutput; waitForEnd: true }
    stderr: StdioCollector { id: tailscaleStatusOutputError; waitForEnd: true }
    onExited: function(exitCode) {
      var state = Model.tailscaleState(tailscaleStatusOutput.text, exitCode)
      root.tailscaleState = state === null ? "" : state
      if (state === null)
        root.tailscaleStatusError = String(tailscaleStatusOutputError.text || "").trim().slice(0, 220)
          || strings.t("tailscale.statusFailed")
      else root.tailscaleStatusError = ""
    }
    function onErrorOccurred(error) {
      root.tailscaleState = ""
      root.tailscaleStatusError = strings.t("tailscale.statusFailed")
    }
  }

  Process {
    id: tailscaleActionProcess
    stdout: StdioCollector { id: tailscaleActionOutput; waitForEnd: true }
    stderr: StdioCollector { id: tailscaleActionError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0)
        root.tailscaleMessage = String(tailscaleActionError.text || tailscaleActionOutput.text || "")
          .trim().slice(0, 220) || strings.t("tailscale.actionFailed")
      Qt.callLater(root.refreshTailscale)
    }
    function onErrorOccurred(error) {
      root.tailscaleMessage = strings.t("tailscale.actionFailed")
    }
  }

  Process {
    id: vpnActionProcess
    stdout: StdioCollector { id: vpnActionOutput; waitForEnd: true }
    stderr: StdioCollector { id: vpnActionError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.vpnMessage = String(vpnActionError.text || vpnActionOutput.text || "")
          .trim().slice(0, 220)
        if (root.vpnMessage === "") root.vpnMessage = strings.t("error.vpnAction")
        return
      }
      root.vpnMessage = strings.t("vpn.actionSucceeded")
      Qt.callLater(function() { root.refreshVpn() })
    }
  }

  Timer {
    id: closeTimer
    interval: 190
    repeat: false
  }

  Timer {
    id: focusPrimeTimer
    interval: 75
    repeat: false
    onTriggered: if (root.opened) root.focusPrimed = true
  }

  Ui.OverlayWindow {
    id: surface
    shown: root.opened || closeTimer.running
    shownKeyboardFocus: root.opened
      ? (root.focusPrimed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)
      : WlrKeyboardFocus.None
    mask: Region { item: root.opened ? overlayContent : null }

    Shortcut {
      sequence: "Escape"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: {
        if (root.page === "wifi" || root.page === "bluetooth" || root.page === "vpn") root.page = "home"
        else root.close()
      }
    }

    Shortcut {
      sequence: "Tab"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: root.switchPanel(1)
    }

    Shortcut {
      sequence: "Shift+Tab"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: root.switchPanel(-1)
    }

    onShownChanged: {
      if (!shown) return
      Qt.callLater(function() {
        var anchorWindow = root.anchorItem ? root.anchorItem.QsWindow.window : null
        if (anchorWindow && anchorWindow.screen) surface.targetScreen = anchorWindow.screen
      })
    }

    Connections {
      target: surface
      function onContentReadyChanged() {
        if (!surface.contentReady || !root.opened) return
        Qt.callLater(function() {
          if (root.opened && surface.contentReady) {
            root.drawerEntered = true
            focusPrimeTimer.restart()
          }
        })
      }

      function onBackingWindowVisibleChanged() {
        if (root.opened && surface.backingWindowVisible) focusPrimeTimer.restart()
      }
    }

    Ui.PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: true

      Item {
        id: overlayContent
        anchors.fill: parent

        MouseArea {
          id: dismissArea
          anchors.fill: parent
          enabled: root.opened
          acceptedButtons: Qt.AllButtons

          function inBarRegion(px, py) {
            if (!root.bar) return false
            var strip = root.bar.barSize
            if (root.bar.position === "bottom") return py >= surface.height - strip
            if (root.bar.position === "left") return px <= strip
            if (root.bar.position === "right") return px >= surface.width - strip
            return py <= strip
          }

          function barPoint(px, py) {
            if (!root.bar) return Qt.point(px, py)
            if (root.bar.position === "bottom")
              return Qt.point(px, py - (surface.height - root.bar.barSize))
            if (root.bar.position === "right")
              return Qt.point(px - (surface.width - root.bar.barSize), py)
            return Qt.point(px, py)
          }

          function clickBarTarget(px, py, button) {
            var anchorWindow = root.anchorItem ? root.anchorItem.QsWindow.window : null
            if (!anchorWindow || !anchorWindow.contentItem || !root.bar || !root.bar.clickTargets)
              return false
            var point = barPoint(px, py)
            var targets = root.bar.clickTargets
            for (var i = targets.length - 1; i >= 0; i--) {
              var target = targets[i]
              if (!target || !target.triggerPress || target.visible === false
                  || target.opacity === 0 || !target.mapToItem) continue
              if (root.bar.targetBelongsToWindow
                  && !root.bar.targetBelongsToWindow(target, anchorWindow)) continue
              var bounds = target.mapToItem(anchorWindow.contentItem, 0, 0)
              if (point.x >= bounds.x && point.x <= bounds.x + target.width
                  && point.y >= bounds.y && point.y <= bounds.y + target.height) {
                target.triggerPress(button)
                return true
              }
            }
            return false
          }

          onClicked: function(mouse) {
            if (inBarRegion(mouse.x, mouse.y)
                && clickBarTarget(mouse.x, mouse.y, mouse.button)) return
            root.close()
          }
        }

        Rectangle {
          id: drawer
          // Matches Hyprland's gaps_out so the drawer lines up with tiled windows.
          property real edgeMargin: Style.gapsOut * 2
          readonly property real targetWidth: Math.min(
            Style.space(440), Math.max(1, surface.width - edgeMargin * 2))

          // Sit under the button that opened it, kept on screen.
          x: {
            var cx = root.anchorCenterX >= 0 ? root.anchorCenterX : surface.width - width / 2 - edgeMargin
            return Math.max(edgeMargin, Math.min(surface.width - width - edgeMargin, cx - width / 2))
          }
          // Float down from the bar: drop in from above while fading and
          // growing from the top edge nearest the button.
          opacity: root.drawerEntered ? 1 : 0
          scale: root.drawerEntered ? 1 : 0.94
          transformOrigin: Item.Top
          transform: Translate {
            y: root.drawerEntered ? 0 : -Style.space(28)
            Behavior on y {
              NumberAnimation {
                duration: Style.duration(220)
                easing.type: Easing.OutCubic
              }
            }
          }
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          anchors.topMargin: (root.bar && root.bar.position === "top" ? root.bar.barSize : 0) + edgeMargin
          anchors.bottomMargin: (root.bar && root.bar.position === "bottom" ? root.bar.barSize : 0) + edgeMargin
          width: targetWidth
          radius: Style.cornerRadius
          color: Commons.Color.popups.background
          border.width: Style.normalBorderWidth
          border.color: Commons.Color.popups.border
          clip: true

          Behavior on opacity {
            NumberAnimation {
              duration: Style.duration(180)
              easing.type: Easing.OutCubic
            }
          }

          Behavior on scale {
            NumberAnimation {
              duration: Style.duration(220)
              easing.type: Easing.OutCubic
            }
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
          }

          ColumnLayout {
            anchors.fill: parent
            anchors.margins: Style.space(18)
            spacing: Style.space(12)

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(8)

              IconButton {
                visible: root.page !== "home" && root.page !== "wifi"
                  && root.page !== "bluetooth" && root.page !== "vpn"
                glyph: Commons.I18n.rightToLeft ? "\uf105" : "\uf104"
                onClicked: root.page = "home"
              }

              Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: root.displayPageTitle
                color: Commons.Color.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.title
                font.bold: true
                elide: Text.ElideRight
              }

              IconButton {
                glyph: "\uf00d"
                onClicked: root.close()
              }
            }

            StackLayout {
              Layout.fillWidth: true
              Layout.fillHeight: true
              currentIndex: root.page === "phone" ? 1
                : root.page === "notifications" ? 2 : 0

              ColumnLayout {
                id: homePage
                spacing: Style.space(14)

                Rectangle {
                  Layout.fillWidth: true
                  implicitHeight: slidersContent.implicitHeight + Style.space(32)
                  radius: Math.max(Style.cornerRadius, Style.space(14))
                  color: root.cardFill

                  ColumnLayout {
                    id: slidersContent
                    anchors.fill: parent
                    anchors.margins: Style.space(16)
                    spacing: Style.space(14)

                    Repeater {
                      id: displayRepeater
                      model: root.monitors
                      MonitorBrightnessRow {
                        required property var modelData
                        Layout.fillWidth: true
                        bar: root.bar
                        monitorName: String(modelData.name || "")
                        focused: !!modelData.focused
                        showName: root.monitors.length > 1
                        onDraggingChanged: root.sliderDragging = dragging
                        Component.onCompleted: if (root.opened) refresh()
                      }
                    }

                    RowLayout {
                      Layout.fillWidth: true
                      spacing: Style.space(12)

                      Button {
                        id: muteButton
                        Layout.preferredWidth: Style.space(24)
                        Layout.preferredHeight: Style.space(24)
                        padding: 0
                        enabled: root.audioAvailable
                        background: null
                        contentItem: Text {
                          textFormat: Text.PlainText
                          text: root.audioMuted ? "\uf026" : "\uf028"
                          color: Commons.Color.foreground
                          opacity: !root.audioAvailable ? 0.4 : root.audioMuted ? 0.55 : 0.9
                          font.family: "CaskaydiaMono Nerd Font"
                          font.pixelSize: Style.space(18)
                          horizontalAlignment: Text.AlignHCenter
                          verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: if (root.audioAvailable)
                          root.audioSink.audio.muted = !root.audioMuted
                      }

                      Ui.PanelSlider {
                        id: volumeSlider
                        bar: root.bar
                        Layout.fillWidth: true
                        minimum: 0
                        maximum: 100
                        step: 1
                        integer: true
                        value: root.audioAvailable ? root.audioVolume * 100 : 0
                        enabled: root.audioAvailable
                        onDraggingChanged: root.sliderDragging = dragging
                        onMoved: function(value) { root.setAudioVolume(value) }
                      }

                      Text {
                        Layout.preferredWidth: Style.space(40)
                        horizontalAlignment: Text.AlignRight
                        textFormat: Text.PlainText
                        text: root.audioAvailable
                          ? Commons.I18n.formatNumber(Math.round(Math.min(1, root.audioVolume) * 100)) + "%"
                          : "–"
                        color: Commons.Color.foreground
                        opacity: 0.85
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                      }
                    }

                    Button {
                      Layout.fillWidth: true
                      Layout.preferredHeight: Style.space(26)
                      padding: 0
                      hoverEnabled: true
                      enabled: root.audioSinkOptions.length > 0 && !audioDeviceProcess.running
                      background: null
                      contentItem: RowLayout {
                        spacing: Style.space(6)

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.audioSinkIndex >= 0
                            ? root.audioSinkOptions[root.audioSinkIndex].label
                            : strings.t("audio.noOutputs")
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                        }

                        Text {
                          textFormat: Text.PlainText
                          text: root.audioOutputMenuOpen ? "\uf106" : "\uf107"
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: "CaskaydiaMono Nerd Font"
                          font.pixelSize: Style.space(14)
                        }
                      }
                      onClicked: root.audioOutputMenuOpen = !root.audioOutputMenuOpen
                    }

                    ColumnLayout {
                      Layout.fillWidth: true
                      visible: root.audioOutputMenuOpen
                      spacing: Style.space(3)

                      Repeater {
                        model: root.audioSinkOptions
                        Ui.Button {
                          required property var modelData
                          required property int index
                          Layout.fillWidth: true
                          text: modelData.label
                          fontSize: Style.font.bodySmall
                          leftAlign: true
                          active: index === root.audioSinkIndex
                          enabled: !audioDeviceProcess.running
                          onClicked: {
                            root.setDefaultSink(modelData.node)
                            root.audioOutputMenuOpen = false
                          }
                        }
                      }
                    }

                    Text {
                      Layout.fillWidth: true
                      visible: root.monitors.length === 0
                      textFormat: Text.PlainText
                      text: strings.t("display.none")
                      color: Commons.Color.foreground
                      opacity: 0.85
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                    }
                  }
                }

                GridLayout {
                  Layout.fillWidth: true
                  columns: 2
                  rowSpacing: Style.space(8)
                  columnSpacing: Style.space(8)
                  uniformCellWidths: true

                  QuickTile {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    showArrow: true
                    toggleEnabled: root.wifiAvailable
                    arrowEnabled: root.wifiAvailable
                    title: strings.t("control.wifi")
                    symbol: "\uf1eb"
                    active: root.wifiAvailable && Networking.wifiEnabled
                    status: root.wifiQuickStatus
                    onClicked: root.toggleWifi()
                    onArrowClicked: {
                      root.page = "wifi"
                      root.startWifiScan()
                    }
                  }

                  QuickTile {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    showArrow: true
                    toggleEnabled: !bluetoothProcess.running
                    arrowEnabled: !!root.bluetoothAdapter
                    title: strings.t("control.bluetooth")
                    symbol: "\uf293"
                    active: !!root.bluetoothAdapter && root.bluetoothAdapter.enabled
                    status: root.bluetoothQuickStatus
                    onClicked: root.toggleBluetooth()
                    onArrowClicked: {
                      root.page = "bluetooth"
                      root.startBluetoothScan()
                    }
                  }

                  QuickTile {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    showArrow: true
                    title: strings.t("control.vpn")
                    symbol: "\uf132"
                    active: root.vpnConnected
                    status: root.vpnStatusText()
                    onClicked: {
                      root.page = "vpn"
                      root.refreshVpn()
                    }
                    onArrowClicked: {
                      root.page = "vpn"
                      root.refreshVpn()
                    }
                  }

                  QuickTile {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    title: strings.t("control.tailscale")
                    symbol: "\uf0ac"
                    active: root.tailscaleState === "Running"
                    status: root.tailscaleStatusText()
                    toggleEnabled: Model.tailscaleCommand(root.tailscaleState) !== null
                      && !tailscaleActionProcess.running
                    onClicked: root.toggleTailscale()
                  }
                }

                Text {
                  Layout.fillWidth: true
                  visible: root.tailscaleMessage !== "" || root.tailscaleStatusError !== ""
                  textFormat: Text.PlainText
                  text: root.tailscaleMessage !== "" ? root.tailscaleMessage : root.tailscaleStatusError
                  color: Commons.Color.urgent
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.WordWrap
                }

                MonitorLayoutPicker {
                  Layout.fillWidth: true
                  strings: strings
                  currentLayout: root.monitorLayouts ? root.monitorLayouts.currentLayout : ""
                  laptopAvailable: !!root.monitorLayouts && root.monitorLayouts.laptopAvailable
                  hdmiAvailable: !!root.monitorLayouts && root.monitorLayouts.hdmiAvailable
                  busy: !!root.monitorLayouts && root.monitorLayouts.busy
                  onSelected: function(layout) { if (root.monitorLayouts) root.monitorLayouts.applyLayout(layout) }
                }

                Text {
                  Layout.fillWidth: true
                  visible: !!root.monitorLayouts && root.monitorLayouts.errorKey !== ""
                  textFormat: Text.PlainText
                  text: root.monitorLayouts && root.monitorLayouts.errorKey !== ""
                    ? strings.t(root.monitorLayouts.errorKey) : ""
                  color: Commons.Color.urgent
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.WordWrap
                }

                Rectangle {
                  Layout.fillWidth: true
                  implicitHeight: phoneCardContent.implicitHeight + Style.space(28)
                  radius: Math.max(Style.cornerRadius, Style.space(14))
                  color: root.cardFill

                  ColumnLayout {
                    id: phoneCardContent
                    anchors.fill: parent
                    anchors.margins: Style.space(14)
                    spacing: Style.space(10)

                    RowLayout {
                      Layout.fillWidth: true
                      spacing: Style.space(10)

                      Rectangle {
                        Layout.preferredWidth: Style.space(36)
                        Layout.preferredHeight: Style.space(36)
                        radius: width / 2
                        color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                                       Commons.Color.foreground.b, 0.1)

                        Text {
                          anchors.centerIn: parent
                          textFormat: Text.PlainText
                          text: "\uf10b"
                          color: root.availablePhone ? Commons.Color.accent : Commons.Color.foreground
                          opacity: root.availablePhone ? 1 : 0.5
                          font.family: "CaskaydiaMono Nerd Font"
                          font.pixelSize: Style.space(18)
                        }
                      }

                      ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Style.space(2)

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.availablePhone ? root.availablePhone.name : strings.t("panel.phone")
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                          elide: Text.ElideRight
                        }

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.phoneSummary()
                          color: Commons.Color.foreground
                          opacity: 0.7
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                        }

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.phoneNetworkLabel(availablePhoneBatteryLoader.item)
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                          visible: !!root.availablePhone && text !== ""
                        }

                        Text {
                          Layout.fillWidth: true
                          visible: !!root.availablePhone
                          textFormat: Text.PlainText
                          text: strings.t("phone.address").arg(availablePhoneBatteryLoader.item
                            && availablePhoneBatteryLoader.item.address !== ""
                              ? availablePhoneBatteryLoader.item.address : strings.t("state.unavailable"))
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                        }
                      }

                      IconButton {
                        glyph: Commons.I18n.rightToLeft ? "\uf104" : "\uf105"
                        onClicked: {
                          root.page = "phone"
                          root.refreshPhoneMirrors()
                        }
                      }
                    }

                    RowLayout {
                      Layout.fillWidth: true
                      spacing: Style.space(8)

                      ActionChip {
                        objectName: "phoneMirrorAction"
                        primary: phoneMirrorProcess.running
                        glyph: "\uf108"
                        text: strings.t("phone.mirror")
                        enabled: !root.wifiMirrorBusy && !phoneMirrorProcess.running
                        onClicked: root.mirrorPhoneAuto()
                      }

                      ActionChip {
                        glyph: "\uf0f3"
                        text: strings.t("phone.ring")
                        enabled: !!root.availablePhone && !phoneActionProcess.running
                        onClicked: root.runPhoneAction(root.availablePhone.id, "ring")
                      }

                      ActionChip {
                        glyph: "\uf1d8"
                        text: strings.t("phone.ping")
                        enabled: !!root.availablePhone && !phoneActionProcess.running
                        onClicked: root.runPhoneAction(root.availablePhone.id, "ping")
                      }

                      ActionChip {
                        glyph: "\uf023"
                        text: strings.t("phone.lock")
                        enabled: !!root.availablePhone && !phoneActionProcess.running && !phoneLock.busy
                        onClicked: root.runPhoneAction(root.availablePhone.id, "lock")
                      }
                    }

                    RowLayout {
                      Layout.fillWidth: true
                      visible: !!root.availablePhone
                      spacing: Style.space(6)

                      Ui.Button {
                        Layout.fillWidth: true
                        text: strings.t("phone.sendFile")
                        enabled: !phoneFilePicker.running && !phoneActionProcess.running
                        onClicked: root.sendPhoneFile(root.availablePhone.id)
                      }
                      Ui.Button {
                        Layout.fillWidth: true
                        text: strings.t("phone.sendClipboard")
                        enabled: !phoneActionProcess.running
                        onClicked: root.runPhoneAction(root.availablePhone.id, "clipboard")
                      }
                      Ui.Button {
                        Layout.fillWidth: true
                        text: strings.t("phone.messages")
                        enabled: !phoneMessagesProcess.running
                        onClicked: root.openPhoneMessages(root.availablePhone.id)
                      }
                    }

                    Text {
                      Layout.fillWidth: true
                      visible: text !== ""
                      textFormat: Text.PlainText
                      text: root.phoneMirrorMessage !== "" ? root.phoneMirrorMessage : root.phoneActionMessage
                      color: Commons.Color.foreground
                      opacity: 0.85
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      wrapMode: Text.WordWrap
                    }

                    Loader {
                      id: availablePhoneBatteryLoader
                      active: root.opened && !!root.availablePhone
                      source: active ? Qt.resolvedUrl("PhoneBattery.qml") : ""
                      visible: false
                    }

                    Binding {
                      target: availablePhoneBatteryLoader.item
                      property: "deviceId"
                      value: root.availablePhone ? root.availablePhone.id : ""
                      when: !!availablePhoneBatteryLoader.item
                    }
                  }
                }

                MediaPlayers {
                  Layout.fillWidth: true
                  Layout.preferredHeight: implicitHeight
                  players: Model.uniqueMediaPlayers(Mpris.players ? Mpris.players.values : [])
                  streams: root.activeAudioStreams
                  strings: strings
                  streamsUnavailable: root.audioStreamsUnavailable
                  streamActionError: root.audioStreamActionError
                  streamMuteBusy: audioStreamMuteProcess.running
                  onStreamMuteRequested: function(id, muted) { root.setStreamMuted(id, muted) }
                  cardFill: root.cardFill
                }

                RowLayout {
                  Layout.fillWidth: true
                  Layout.topMargin: Style.space(4)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("page.notifications")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.body
                    font.bold: true
                  }

                  Button {
                    padding: Style.space(4)
                    hoverEnabled: true
                    enabled: notificationHistory.clearStateReady && notificationHistory.historyAvailable
                      && !notificationHistory.clearBusy && root.notificationRows.length > 0
                    Accessible.name: strings.t("notifications.clearDrawer")
                    ToolTip.visible: hovered
                    ToolTip.delay: 800
                    ToolTip.text: strings.t("notifications.clearDrawer")
                    background: null
                    contentItem: Text {
                      textFormat: Text.PlainText
                      text: strings.t("notifications.clearAll")
                      color: Commons.Color.accent
                      opacity: parent.enabled ? 1 : 0.5
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      font.bold: true
                    }
                    onClicked: notificationHistory.clearAll()
                  }

                  Button {
                    padding: Style.space(4)
                    hoverEnabled: true
                    background: null
                    contentItem: Text {
                      textFormat: Text.PlainText
                      text: strings.t("panel.viewAll")
                      color: Commons.Color.accent
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      font.bold: true
                    }
                    onClicked: root.page = "notifications"
                  }
                }

                Text {
                  Layout.fillWidth: true
                  visible: notificationHistory.clearError
                  textFormat: Text.PlainText
                  text: strings.t("notifications.clearFailed")
                  color: Commons.Color.urgent
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.Wrap
                }

                ListView {
                  id: homeNotifications
                  Layout.fillWidth: true
                  Layout.fillHeight: true
                  clip: true
                  spacing: Style.space(8)
                  boundsBehavior: Flickable.StopAtBounds
                  model: root.notificationRows.slice(0, 12)
                  ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                  delegate: NotificationCard {
                    required property var modelData
                    width: ListView.view.width
                    row: modelData
                    fill: root.cardFill
                    maxLines: 2
                  }

                  Text {
                    anchors.centerIn: parent
                    width: parent.width - Style.space(24)
                    visible: root.notificationRows.length === 0
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                    text: strings.t(root.notificationHistoryAvailable
                      ? "notifications.empty" : "error.notificationHistory")
                    color: root.notificationHistoryAvailable
                      ? Commons.Color.foreground : Commons.Color.urgent
                    opacity: root.notificationHistoryAvailable ? 0.85 : 1
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }

                Rectangle {
                  Layout.fillWidth: true
                  implicitHeight: batteryContent.implicitHeight + Style.space(24)
                  radius: Style.cornerRadius
                  color: root.cardFill
                  border.width: root.cardBorderWidth
                  border.color: root.cardBorder

                  ColumnLayout {
                    id: batteryContent
                    anchors.fill: parent
                    anchors.margins: Style.space(12)
                    spacing: 0

                    RowLayout {
                      Layout.fillWidth: true
                      spacing: Style.space(10)

                      BatteryGauge {
                        Layout.preferredWidth: Style.space(36)
                        Layout.preferredHeight: Style.space(36)
                        batteryAvailable: root.systemBatteryAvailable
                        percent: root.systemBatteryPercent
                        pluggedIn: !UPower.onBattery
                        expanded: root.powerProfilesExpanded
                        accessibleLabel: strings.t("battery.profiles")
                        onClicked: {
                          root.powerProfilesExpanded = !root.powerProfilesExpanded
                          if (root.powerProfilesExpanded) root.refreshPowerProfiles()
                        }
                      }

                      ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Style.space(2)

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: strings.t("battery.laptop")
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                        }

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.batteryStatusLabel()
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.WordWrap
                        }
                      }

                      Text {
                        textFormat: Text.PlainText
                        text: root.systemBatteryAvailable
                          ? Commons.I18n.formatNumber(root.systemBatteryPercent) + "%"
                          : strings.t("battery.unavailable")
                        color: root.systemBatteryAvailable
                          ? root.systemBatteryPercent <= 15 ? Commons.Color.urgent : Commons.Color.foreground
                          : Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.subtitle
                        font.bold: true
                      }

                    }

                    ExpandableSection {
                      Layout.fillWidth: true
                      expanded: root.powerProfilesExpanded
                      expandedHeight: profileOptions.implicitHeight + Style.space(10)

                      ColumnLayout {
                        id: profileOptions
                        width: parent.width
                        y: Style.space(10)
                        spacing: Style.space(4)

                        RowLayout {
                          Layout.fillWidth: true
                          visible: root.availablePowerProfiles.length > 0
                          spacing: Style.space(4)

                          Repeater {
                            model: root.availablePowerProfiles
                            Button {
                              required property string modelData
                              Layout.fillWidth: true
                              padding: Style.space(6)
                              enabled: !powerProfileListProcess.running && !powerProfileSetProcess.running
                                && modelData !== root.activePowerProfile
                              background: Rectangle {
                                radius: Style.cornerRadius
                                color: modelData === root.activePowerProfile
                                  ? Commons.Color.accent : Qt.rgba(Commons.Color.foreground.r,
                                    Commons.Color.foreground.g, Commons.Color.foreground.b, 0.1)
                              }
                              contentItem: Text {
                                textFormat: Text.PlainText
                                text: strings.t("battery.profile." + modelData)
                                color: modelData === root.activePowerProfile
                                  ? Commons.Color.background : Commons.Color.foreground
                                font.family: Style.font.family
                                font.pixelSize: Style.font.bodySmall
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                              }
                              onClicked: root.setPowerProfile(modelData)
                            }
                          }
                        }

                        Text {
                          Layout.fillWidth: true
                          visible: root.powerProfileErrorKey !== "" || root.availablePowerProfiles.length === 0
                          textFormat: Text.PlainText
                          text: strings.t(root.powerProfileErrorKey !== ""
                            ? root.powerProfileErrorKey : "state.checking")
                          color: root.powerProfileErrorKey !== "" ? Commons.Color.urgent : Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.Wrap
                        }
                      }
                    }

                    SystemMetrics {
                      Layout.fillWidth: true
                      Layout.topMargin: Style.space(10)
                      active: root.opened && root.page === "home"
                      strings: strings
                    }
                  }
                }

                Text {
                  Layout.fillWidth: true
                  visible: root.errorKey !== ""
                  textFormat: Text.PlainText
                  text: root.errorKey === "" ? "" : strings.t(root.errorKey)
                  color: Commons.Color.urgent
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.WordWrap
                }
              }

              ScrollView {
                id: phoneScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: phoneScroll.availableWidth
                  spacing: Style.space(10)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("phone.description")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: mirrorContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: mirrorContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(7)

                      RowLayout {
                        Layout.fillWidth: true

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: strings.t("phone.mirror")
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                        }

                        Ui.Button {
                          text: strings.t("panel.refresh")
                          enabled: !phoneMirrorListProcess.running
                          onClicked: root.refreshPhoneMirrors()
                        }
                      }

                      Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: strings.t("phone.mirrorHelp")
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                        wrapMode: Text.WordWrap
                      }

                      Ui.Button {
                        Layout.fillWidth: true
                        text: strings.t("phone.mirrorWifi")
                        enabled: !root.wifiMirrorBusy && !phoneMirrorProcess.running
                        onClicked: root.startWifiMirror()
                      }

                      Ui.Button {
                        Layout.fillWidth: true
                        text: strings.t("phone.pairWithCode")
                        onClicked: root.openPairingForm()
                      }

                      ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.pairingFormOpen
                        spacing: Style.space(6)

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: strings.t("phone.pairHelp")
                          color: Commons.Color.foreground
                          opacity: 0.85
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.WordWrap
                        }

                        Ui.TextField {
                          Layout.fillWidth: true
                          placeholderText: strings.t("phone.pairEndpoint")
                          text: root.pairingEndpoint
                          onTextEdited: root.pairingEndpoint = text
                        }

                        Ui.TextField {
                          Layout.fillWidth: true
                          placeholderText: strings.t("phone.pairCode")
                          inputMethodHints: Qt.ImhDigitsOnly
                          maximumLength: 6
                          text: root.pairingCode
                          onTextEdited: root.pairingCode = text
                          onAccepted: root.submitPairing()
                        }

                        Ui.Button {
                          Layout.fillWidth: true
                          text: strings.t(root.pairingBusy ? "bluetooth.working" : "phone.pair")
                          enabled: !root.pairingBusy
                          onClicked: root.submitPairing()
                        }

                        Text {
                          Layout.fillWidth: true
                          visible: root.pairingMessage !== ""
                          textFormat: Text.PlainText
                          text: root.pairingMessage
                          color: Commons.Color.urgent
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.WordWrap
                        }
                      }

                      Repeater {
                        model: root.phoneMirrorDevices
                        delegate: RowLayout {
                          required property var modelData
                          Layout.fillWidth: true

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: modelData.name
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            elide: Text.ElideRight
                          }

                          Ui.Button {
                            visible: modelData.serial.indexOf(":") < 0
                            text: strings.t("phone.mirrorSetupWifi")
                            enabled: !root.wifiMirrorBusy && !phoneMirrorProcess.running
                            onClicked: root.setupWifiMirror(modelData.serial)
                          }

                          Ui.Button {
                            text: strings.t("phone.mirror")
                            enabled: !phoneMirrorProcess.running
                            onClicked: root.mirrorPhone(modelData.serial)
                          }
                        }
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: !root.phoneMirrorDevicesChecked
                        textFormat: Text.PlainText
                        text: strings.t("state.checking")
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: root.phoneMirrorDevicesChecked && root.phoneMirrorDevices.length === 0
                        textFormat: Text.PlainText
                        text: strings.t("phone.mirrorNoDevices")
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                        wrapMode: Text.WordWrap
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: root.phoneMirrorMessage !== ""
                        textFormat: Text.PlainText
                        text: root.phoneMirrorMessage
                        color: Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                        wrapMode: Text.WordWrap
                      }
                    }
                  }

                  RowLayout {
                    Layout.fillWidth: true

                    Text {
                      Layout.fillWidth: true
                      textFormat: Text.PlainText
                      text: strings.t("phone.devices")
                      color: Commons.Color.foreground
                      font.family: Style.font.family
                      font.pixelSize: Style.font.body
                      font.bold: true
                    }

                    Ui.Button {
                      text: strings.t("phone.find")
                      enabled: !phoneRefreshProcess.running
                      onClicked: root.discoverPhones()
                    }

                    Ui.Button {
                      text: strings.t("phone.pairingSettings")
                      enabled: !kdeconnectAppProcess.running
                      onClicked: root.openKdeConnect()
                    }
                  }

                  Repeater {
                    model: root.pairedPhoneDevices
                    Rectangle {
                      required property var modelData
                      Layout.fillWidth: true
                      implicitHeight: phoneRow.implicitHeight + Style.space(24)
                      radius: Style.cornerRadius
                      color: root.cardFill
                      border.width: root.cardBorderWidth
                      border.color: root.cardBorder

                      ColumnLayout {
                        id: phoneRow
                        anchors.fill: parent
                        anchors.margins: Style.space(12)
                        spacing: Style.space(8)

                        RowLayout {
                          Layout.fillWidth: true

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: modelData.name
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            font.bold: true
                            elide: Text.ElideRight
                          }

                          Text {
                            textFormat: Text.PlainText
                            text: strings.t(modelData.available ? "phone.connected" : "phone.offline")
                            color: Commons.Color.foreground
                            opacity: 0.85
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }
                        }

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: root.phoneNetworkLabel(phoneBatteryLoader.item)
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          visible: modelData.available && text !== ""
                        }

                        Text {
                          Layout.fillWidth: true
                          visible: modelData.available
                          textFormat: Text.PlainText
                          text: strings.t("phone.address").arg(phoneBatteryLoader.item
                            && phoneBatteryLoader.item.address !== ""
                              ? phoneBatteryLoader.item.address : strings.t("state.unavailable"))
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                        }

                        RowLayout {
                          Layout.fillWidth: true
                          visible: modelData.paired
                          spacing: Style.space(6)

                          Text {
                            textFormat: Text.PlainText
                            text: strings.t("battery.phone")
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }

                          Item { Layout.fillWidth: true }

                          Loader {
                            id: phoneBatteryLoader
                            active: root.opened && root.page === "phone" && modelData.available
                            source: active ? Qt.resolvedUrl("PhoneBattery.qml") : ""
                            visible: false
                          }

                          Binding {
                            target: phoneBatteryLoader.item
                            property: "deviceId"
                            value: modelData.id
                            when: !!phoneBatteryLoader.item
                          }

                          Text {
                            textFormat: Text.PlainText
                            text: root.phoneBatteryLabel(phoneBatteryLoader.item)
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }
                        }

                        RowLayout {
                          Layout.fillWidth: true

                          Ui.Button {
                            Layout.fillWidth: true
                            visible: modelData.paired
                            text: strings.t("phone.ping")
                            enabled: modelData.available && !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "ping")
                          }

                          Ui.Button {
                            Layout.fillWidth: true
                            visible: modelData.paired
                            text: strings.t("phone.ring")
                            enabled: modelData.available && !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "ring")
                          }

                          Ui.Button {
                            Layout.fillWidth: true
                            visible: modelData.paired
                            text: strings.t("phone.lock")
                            enabled: modelData.available && !phoneActionProcess.running && !phoneLock.busy
                            onClicked: root.runPhoneAction(modelData.id, "lock")
                          }
                        }

                        RowLayout {
                          Layout.fillWidth: true
                          visible: modelData.available
                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.sendFile")
                            enabled: !phoneFilePicker.running && !phoneActionProcess.running
                            onClicked: root.sendPhoneFile(modelData.id)
                          }
                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.sendClipboard")
                            enabled: !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "clipboard")
                          }
                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.messages")
                            enabled: !phoneMessagesProcess.running
                            onClicked: root.openPhoneMessages(modelData.id)
                          }
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.phoneChecked
                    textFormat: Text.PlainText
                    text: strings.t("state.checking")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.phoneChecked && (!root.phoneToolAvailable || root.pairedPhoneDevices.length === 0)
                    textFormat: Text.PlainText
                    text: strings.t(root.phoneToolAvailable ? "phone.notPaired" : "phone.unavailable")
                    color: root.phoneToolAvailable ? Commons.Color.foreground : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.phoneActionMessage !== ""
                    textFormat: Text.PlainText
                    text: root.phoneActionMessage
                    color: [strings.t("phone.actionSent"), strings.t("phone.lockRequested"),
                      strings.t("phone.lockVerified")].indexOf(root.phoneActionMessage) >= 0
                      ? Commons.Color.accent : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                }
              }

              ScrollView {
                id: notificationsScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: notificationsScroll.availableWidth
                  spacing: Style.space(10)

                  RowLayout {
                    Layout.fillWidth: true
                    Text {
                      Layout.fillWidth: true
                      textFormat: Text.PlainText
                      text: strings.t("notifications.subtitle")
                      color: Commons.Color.foreground
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      wrapMode: Text.WordWrap
                    }
                    Ui.Button {
                      text: strings.t("notifications.clearAll")
                      Accessible.name: strings.t("notifications.clearDrawer")
                      ToolTip.visible: hovered
                      ToolTip.delay: 800
                      ToolTip.text: strings.t("notifications.clearDrawer")
                      enabled: notificationHistory.clearStateReady && notificationHistory.historyAvailable
                        && !notificationHistory.clearBusy && root.notificationRows.length > 0
                      onClicked: notificationHistory.clearAll()
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: notificationHistory.clearError
                    textFormat: Text.PlainText
                    text: strings.t("notifications.clearFailed")
                    color: Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.Wrap
                  }

                  Repeater {
                    model: root.notificationRows
                    delegate: NotificationCard {
                      required property var modelData
                      Layout.fillWidth: true
                      row: modelData
                      fill: root.cardFill
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.notificationRows.length === 0
                    textFormat: Text.PlainText
                    text: strings.t(root.notificationHistoryAvailable
                      ? "notifications.empty" : "error.notificationHistory")
                    color: root.notificationHistoryAvailable
                      ? Commons.Color.foreground : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }


            }
          }

          ConnectivityPopup {
            id: connectivityPopup
            parent: drawer
            title: strings.t(root.page === "bluetooth" ? "page.bluetooth"
              : root.page === "vpn" ? "page.vpn" : "page.wifi")
            currentIndex: root.page === "bluetooth" ? 1 : root.page === "vpn" ? 2 : 0
            onClosed: {
              if (root.page === "wifi" || root.page === "bluetooth" || root.page === "vpn")
                root.page = "home"
            }
              ScrollView {
                id: wifiScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: wifiScroll.availableWidth
                  spacing: Style.space(10)

                  RowLayout {
                    Layout.fillWidth: true

                    Text {
                      Layout.fillWidth: true
                      textFormat: Text.PlainText
                      text: strings.t("wifi.description")
                      color: Commons.Color.foreground
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      wrapMode: Text.WordWrap
                    }

                    Ui.Button {
                      text: strings.t("panel.refresh")
                      enabled: root.wifiAvailable && Networking.wifiEnabled
                      onClicked: root.startWifiScan()
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.wifiAvailable
                    textFormat: Text.PlainText
                    text: strings.t("wifi.unavailable")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.wifiAvailable && !Networking.wifiEnabled
                    textFormat: Text.PlainText
                    text: strings.t("wifi.turnOn")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.wifiAvailable && Networking.wifiEnabled
                      ? Model.sortedWifiNetworks(root.wifiNetworks) : []
                    delegate: Rectangle {
                      required property var modelData
                      Layout.fillWidth: true
                      implicitHeight: wifiRow.implicitHeight + Style.space(20)
                      radius: Style.cornerRadius
                      color: root.cardFill
                      border.width: root.cardBorderWidth
                      border.color: root.cardBorder

                      Connections {
                        target: modelData
                        function onConnectionFailed(reason) {
                          root.wifiMessageKey = "wifi.connectionFailed"
                        }
                      }

                      RowLayout {
                        id: wifiRow
                        anchors.fill: parent
                        anchors.margins: Style.space(10)
                        spacing: Style.space(8)

                        Text {
                          textFormat: Text.PlainText
                          text: "⌁"
                          color: modelData.connected ? Commons.Color.accent : Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.space(24)
                        }

                        ColumnLayout {
                          Layout.fillWidth: true
                          spacing: Style.space(2)

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: String(modelData.name || "")
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            font.bold: true
                            elide: Text.ElideRight
                          }

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: strings.t(modelData.connected ? "wifi.connected"
                              : (modelData.known ? "wifi.saved" : "wifi.available"))
                              + " · " + strings.t("wifi.signal").arg(
                                Model.wifiSignalPercent(modelData.signalStrength) === null
                                  ? "—" : Commons.I18n.formatNumber(
                                    Model.wifiSignalPercent(modelData.signalStrength)) + "%")
                            color: Commons.Color.foreground
                            opacity: 0.85
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                            elide: Text.ElideRight
                          }
                        }

                        Ui.Button {
                          text: strings.t(modelData.connected ? "wifi.disconnect" : "wifi.connect")
                          enabled: !modelData.stateChanging
                          onClicked: root.selectWifiNetwork(modelData)
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.wifiAvailable && Networking.wifiEnabled && root.wifiNetworks.length === 0
                      && root.wifiScannerDevice !== null
                    textFormat: Text.PlainText
                    text: strings.t("wifi.scanning")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.wifiAvailable && Networking.wifiEnabled
                      && root.wifiNetworks.length === 0 && root.wifiScannerDevice === null
                    textFormat: Text.PlainText
                    text: strings.t("wifi.noNetworks")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    visible: !!root.selectedWifiNetwork
                    implicitHeight: passwordContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: passwordContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(7)

                      Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: strings.t("wifi.passwordFor").arg(root.wifiNetworkName(root.selectedWifiNetwork))
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        font.bold: true
                        elide: Text.ElideRight
                      }

                      Ui.TextField {
                        Layout.fillWidth: true
                        placeholderText: strings.t("wifi.password")
                        password: true
                        text: root.wifiPassphrase
                        onTextEdited: root.wifiPassphrase = text
                        onAccepted: root.submitWifiPassphrase()
                      }

                      RowLayout {
                        Layout.fillWidth: true

                        Ui.Button {
                          Layout.fillWidth: true
                          text: strings.t("panel.back")
                          onClicked: {
                            root.selectedWifiNetwork = null
                            root.wifiPassphrase = ""
                          }
                        }

                        Ui.Button {
                          Layout.fillWidth: true
                          text: strings.t("wifi.connect")
                          enabled: root.wifiPassphrase !== ""
                          onClicked: root.submitWifiPassphrase()
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.wifiMessageKey !== ""
                    textFormat: Text.PlainText
                    text: root.wifiMessageKey === "" ? "" : strings.t(root.wifiMessageKey)
                    color: Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }

              ScrollView {
                id: bluetoothScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: bluetoothScroll.availableWidth
                  spacing: Style.space(10)

                  RowLayout {
                    Layout.fillWidth: true

                    Text {
                      Layout.fillWidth: true
                      textFormat: Text.PlainText
                      text: strings.t("bluetooth.description")
                      color: Commons.Color.foreground
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                      wrapMode: Text.WordWrap
                    }

                    Ui.Button {
                      text: strings.t(root.bluetoothAdapter && root.bluetoothAdapter.discovering
                        ? "bluetooth.scanning" : "bluetooth.scan")
                      enabled: !!root.bluetoothAdapter && root.bluetoothAdapter.enabled
                      onClicked: root.startBluetoothScan()
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.bluetoothAdapter || !root.bluetoothAdapter.enabled
                    textFormat: Text.PlainText
                    text: strings.t("bluetooth.turnOnToScan")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.bluetoothDevices
                    delegate: Rectangle {
                      required property var modelData
                      Layout.fillWidth: true
                      implicitHeight: bluetoothRow.implicitHeight + Style.space(20)
                      radius: Style.cornerRadius
                      color: root.cardFill
                      border.width: root.cardBorderWidth
                      border.color: root.cardBorder

                      RowLayout {
                        id: bluetoothRow
                        anchors.fill: parent
                        anchors.margins: Style.space(10)
                        spacing: Style.space(8)

                        Text {
                          textFormat: Text.PlainText
                          text: "ᛒ"
                          color: modelData.connected ? Commons.Color.accent : Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.space(24)
                        }

                        ColumnLayout {
                          Layout.fillWidth: true
                          spacing: Style.space(2)

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: String(modelData.name || modelData.deviceName || modelData.address || "")
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            font.bold: true
                            elide: Text.ElideRight
                          }

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: strings.t(modelData.pairing ? "bluetooth.pairing"
                              : (modelData.connected ? "bluetooth.connected"
                                : (modelData.paired || modelData.bonded || modelData.trusted
                                  ? "bluetooth.paired" : "bluetooth.available")))
                            color: Commons.Color.foreground
                            opacity: 0.85
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                            elide: Text.ElideRight
                          }
                        }

                        Ui.Button {
                          text: root.bluetoothBusyAddress === String(modelData.address)
                            ? strings.t("bluetooth.working")
                            : strings.t(Model.bluetoothAction(modelData) === "pair"
                              ? "bluetooth.pair"
                              : (modelData.connected ? "bluetooth.disconnect" : "bluetooth.connect"))
                          enabled: !!root.bluetoothAdapter && root.bluetoothAdapter.enabled
                            && root.bluetoothBusyAddress === "" && !modelData.pairing
                          onClicked: root.selectBluetoothDevice(modelData)
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.bluetoothAdapter && root.bluetoothAdapter.enabled
                      && root.bluetoothDevices.length === 0
                    textFormat: Text.PlainText
                    text: strings.t(root.bluetoothAdapter && root.bluetoothAdapter.discovering
                      ? "bluetooth.noDevicesScanning" : "bluetooth.noDevices")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.bluetoothMessageKey !== ""
                    textFormat: Text.PlainText
                    text: root.bluetoothMessageKey === "" ? "" : strings.t(root.bluetoothMessageKey)
                    color: Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }

              ScrollView {
                id: vpnScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: vpnScroll.availableWidth
                  spacing: Style.space(10)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("vpn.description")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.vpnProfiles
                    QuickTile {
                      required property var modelData
                      Layout.fillWidth: true
                      title: modelData.name
                      symbol: "\uf132"
                      active: !!modelData.connected
                      status: strings.t(modelData.connected ? "state.connected" : "state.disconnected")
                      enabled: !vpnActionProcess.running
                      onClicked: root.toggleVpn(modelData)
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.vpnKnown && root.vpnProfiles.length === 0
                      && root.vpnMessage === "" && root.vpnStatusError === ""
                    textFormat: Text.PlainText
                    text: strings.t("vpn.none")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.vpnKnown
                    textFormat: Text.PlainText
                    text: strings.t("state.checking")
                    color: Commons.Color.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.vpnStatusError !== "" || root.vpnMessage !== ""
                    textFormat: Text.PlainText
                    text: root.vpnStatusError !== "" ? root.vpnStatusError : root.vpnMessage
                    color: root.vpnStatusError === "" && root.vpnMessage === strings.t("vpn.actionSucceeded")
                      ? Commons.Color.accent : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }

          }
        }
      }
    }
  }

  Variants {
    model: root.opened && surface.targetScreen ? Quickshell.screens : []

    delegate: Component {
      PanelWindow {
        required property var modelData
        screen: modelData
        visible: root.opened && !!surface.targetScreen
          && modelData.name !== surface.targetScreen.name
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "omarchy-control-center-dismiss"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onPressed: root.close()
        }
      }
    }
  }
}
