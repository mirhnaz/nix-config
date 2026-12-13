import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "mir.protonvpn"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool signedIn: false
  property string accountName: ""
  property bool connected: false
  property bool busy: false
  property string busyLabel: ""
  property string serverName: ""
  property string countryName: ""
  property string countryCode: ""
  property string ipAddress: ""
  property string lastError: ""
  property bool popupOpen: false
  property bool pollingEnabled: true

  property string _statusOut: ""
  property string _infoOut: ""
  property string _actionOut: ""
  property string _actionErr: ""

  readonly property var countries: [
    { code: "US", name: "United States" },
    { code: "MY", name: "Malaysia" },
    { code: "JP", name: "Japan" },
    { code: "HK", name: "Hong Kong" },
    { code: "IN", name: "India" },
    { code: "SG", name: "Singapore" }
  ]

  function close() {
    popupOpen = false
  }

  function sanitizeText(value) {
    var s = String(value || "").replace(/[\r\n\t]+/g, " ").replace(/[<>]/g, "").trim()
    return s.length > 140 ? s.slice(0, 140) : s
  }

  function inferCountryCode(countryStr, serverStr) {
    var lower = String(countryStr || "").toLowerCase()
    for (var i = 0; i < countries.length; i++) {
      if (lower.indexOf(countries[i].name.toLowerCase()) !== -1)
        return countries[i].code
    }
    var m = /^([A-Za-z]{2})[-#]/.exec(String(serverStr || "").trim())
    return m ? m[1].toUpperCase() : ""
  }

  function parseInfo(output, exitCode) {
    var text = String(output || "")
    var m = /account\s*:\s*'?([^'\r\n]+)'?/i.exec(text)
    if (exitCode === 0 && m && m[1].trim() !== "") {
      root.signedIn = true
      root.accountName = sanitizeText(m[1])
    } else {
      root.signedIn = false
      root.accountName = ""
    }
  }

  function parseStatus(output) {
    var parts = String(output || "").split("@@NM@@")
    var text = parts[0]
    var isConn = /\bstatus\s*:\s*connected\b/i.test(text) && !/\bdisconnected\b/i.test(text)
    if (!isConn) {
      // The CLI only reports its own state; a tunnel it lost track of (e.g. after
      // a sign-out while connected) stays up in NetworkManager. Trust NM too.
      var nm = /^ProtonVPN ([^:\r\n]+):/m.exec(parts.length > 1 ? parts[1] : "")
      if (nm) {
        var nmSrv = sanitizeText(nm[1])
        root.connected = true
        root.serverName = nmSrv
        root.countryCode = inferCountryCode("", nmSrv)
        root.countryName = ""
        for (var c = 0; c < countries.length; c++)
          if (countries[c].code === root.countryCode) root.countryName = countries[c].name
        root.ipAddress = ""
        return
      }
      root.connected = false
      root.serverName = ""
      root.countryName = ""
      root.countryCode = ""
      root.ipAddress = ""
      return
    }

    var srv = ""
    var ctry = ""
    var ip = ""
    var lines = text.split(/\r?\n/)
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim()
      var m
      if ((m = /^server\s*:\s*(.+)$/i.exec(line))) srv = sanitizeText(m[1])
      else if ((m = /^country\s*:\s*(.+)$/i.exec(line))) ctry = sanitizeText(m[1])
      else if ((m = /^(?:server\s+)?ip(?:\s+address)?\s*:\s*(.+)$/i.exec(line))) ip = sanitizeText(m[1])
    }

    root.connected = true
    root.signedIn = true
    root.serverName = srv
    root.countryName = ctry
    root.countryCode = inferCountryCode(ctry, srv)
    root.ipAddress = ip
    root.lastError = ""
  }

  function refreshStatus() {
    if (!statusProc.running) {
      root._statusOut = ""
      statusProc.running = true
    }
    if (!infoProc.running) {
      root._infoOut = ""
      infoProc.running = true
    }
  }

  function runAction(args, label) {
    if (actionProc.running) return
    root.busy = true
    root.busyLabel = label
    root.lastError = ""
    root._actionOut = ""
    root._actionErr = ""
    actionProc.command = args
    actionProc.running = true
  }

  function connectFastest() {
    runAction(["protonvpn", "connect"], strings.t("status.connecting"))
  }

  function connectCountry(code) {
    var clean = String(code || "").toUpperCase()
    if (!/^[A-Z]{2}$/.test(clean)) return
    runAction(["protonvpn", "connect", "--country", clean], strings.t("status.connecting"))
  }

  function disconnectVpn() {
    // Also drop any Proton tunnel NetworkManager still holds that the CLI forgot.
    runAction(["sh", "-c",
      "protonvpn disconnect; nmcli -t -f UUID,NAME connection show --active | awk -F: '$2 ~ /^ProtonVPN /{print $1}' | while read -r u; do nmcli connection down uuid \"$u\" || exit 1; done"],
      strings.t("status.disconnecting"))
  }

  function openSignIn() {
    root.popupOpen = false
    if (!signInProc.running) signInProc.running = true
  }

  function statusSummary() {
    if (root.countryName !== "" && root.serverName !== "")
      return root.countryName + " (" + root.serverName + ")"
    if (root.serverName !== "") return root.serverName
    if (root.countryName !== "") return root.countryName
    return strings.t("status.connected")
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  Process {
    id: infoProc
    running: false
    command: ["protonvpn", "info"]
    stdout: StdioCollector {
      id: infoStdout
      waitForEnd: true
      onStreamFinished: root._infoOut = text
    }
    onExited: function(exitCode) {
      var out = String(infoStdout.text || root._infoOut || "")
      root.parseInfo(out, exitCode)
    }
  }

  Process {
    id: statusProc
    running: false
    command: ["sh", "-c", "protonvpn status; echo @@NM@@; nmcli -t -f NAME,TYPE connection show --active"]
    stdout: StdioCollector {
      id: statusStdout
      waitForEnd: true
      onStreamFinished: root._statusOut = text
    }
    onExited: function(exitCode) {
      var out = String(statusStdout.text || root._statusOut || "")
      root.parseStatus(out)
    }
  }

  Process {
    id: signInProc
    running: false
    command: ["omarchy-launch-floating-terminal-with-presentation", "/home/mir/.config/omarchy/plugins/mir.protonvpn/signin.sh"]
    onExited: {
      root.lastError = ""
      root.refreshStatus()
    }
  }

  Process {
    id: actionProc
    running: false
    command: []
    stdout: StdioCollector {
      id: actionStdout
      waitForEnd: true
      onStreamFinished: root._actionOut = text
    }
    stderr: StdioCollector {
      id: actionStderr
      waitForEnd: true
      onStreamFinished: root._actionErr = text
    }
    onExited: function(exitCode) {
      root.busy = false
      root.busyLabel = ""
      if (exitCode !== 0) {
        var msg = sanitizeText(actionStderr.text || root._actionErr || actionStdout.text || root._actionOut || "Command failed")
        root.lastError = msg
      } else {
        root.lastError = ""
      }
      root.refreshStatus()
    }
  }

  Timer {
    interval: 15000
    repeat: true
    running: root.pollingEnabled
    triggeredOnStart: root.pollingEnabled
    onTriggered: root.refreshStatus()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    slotSize: Style.bar.statusSlot
    text: root.busy ? "󱆢" : (root.connected ? "󰦝" : "󰒙")
    labelText: root.connected && root.countryCode !== "" ? root.countryCode : ""
    active: root.connected
    useActiveColor: true
    activeColor: Commons.Color.accent
    tooltipText: root.busy
      ? strings.t("tooltip.busy").arg(root.busyLabel || strings.t("status.connecting"))
      : (root.connected
          ? strings.t("tooltip.connected").arg(root.statusSummary())
          : strings.t("tooltip.disconnected"))
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        if (root.connected) root.disconnectVpn()
        else root.connectFastest()
      } else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) root.refreshStatus()
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(260))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Row {
        width: parent.width
        spacing: Style.space(8)

        Text {
          textFormat: Text.PlainText
          text: strings.t("title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Item { width: Style.space(4); height: 1 }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: root.busy
            ? (root.busyLabel || strings.t("status.connecting"))
            : (root.connected ? strings.t("status.connected") : strings.t("status.disconnected"))
          color: root.connected ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.35)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          font.bold: root.connected
        }
      }

      Text {
        visible: root.connected && (root.serverName !== "" || root.countryName !== "" || root.ipAddress !== "")
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.statusSummary() + (root.ipAddress !== "" ? " · " + root.ipAddress : "")
        color: Qt.darker(Commons.Color.popups.text, 1.25)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Text {
        visible: root.lastError !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: root.lastError
        color: Commons.Color.urgent
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      PopupMenuRow {
        text: root.connected ? strings.t("action.disconnect") : strings.t("action.connectFastest")
        enabled: !root.busy
        onTriggered: {
          if (root.connected) root.disconnectVpn()
          else root.connectFastest()
        }
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      PanelSectionHeader {
        text: strings.t("section.countries")
        foreground: Commons.Color.popups.text
      }

      Repeater {
        model: root.countries
        PopupMenuRow {
          required property var modelData
          text: modelData.name + " (" + modelData.code + ")"
          checked: root.connected && root.countryCode === modelData.code
          enabled: !root.busy
          onTriggered: root.connectCountry(modelData.code)
        }
      }

      PanelSeparator {
        visible: !root.signedIn
        foreground: Commons.Color.popups.text
      }

      PopupMenuRow {
        visible: !root.signedIn
        text: strings.t("action.signIn")
        onTriggered: root.openSignIn()
      }
    }
  }
}
