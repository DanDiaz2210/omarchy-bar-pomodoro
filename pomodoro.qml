import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property var bar
  property string moduleName
  property var settings

  readonly property color fg: bar ? bar.foreground : Commons.Color.foreground
  readonly property color barFg: bar && bar.barForeground ? bar.barForeground : fg
  readonly property color fgMuted: Qt.rgba(fg.r, fg.g, fg.b, 0.72)
  readonly property color urgentColor: bar ? bar.urgent : Commons.Color.urgent
  readonly property string fontName: bar ? bar.fontFamily : Style.font.family

  property int focusMinutes: 25
  property int breakMinutes: 5
  property bool autoStart: true
  property bool isBreak: false
  property bool running: false
  property int remainingSeconds: 25 * 60
  property bool popupOpen: false
  readonly property bool tooltipHovered: visible && opacity > 0 && !popupOpen && (timerMouse.containsMouse || configMouse.containsMouse)
  property bool configLoaded: false
  property bool userModifiedTimer: false

  readonly property string configPath: Quickshell.env("HOME") + "/.config/omarchy/bar/pomodoro.json"
  readonly property string formattedTime: {
    var total = Math.max(0, remainingSeconds)
    var mins = Math.floor(total / 60)
    var secs = total % 60
    return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs
  }
  readonly property string phaseLabel: isBreak ? "Descanso" : "Enfoque"
  readonly property string tooltipText: {
    var status = running ? "En marcha" : "En pausa"
    return "Pomodoro · " + phaseLabel + " (" + status + ")\n"
      + "Clic izq: " + (running ? "Pausar" : "Iniciar")
      + " · Clic der: Reiniciar · 󰒓 / Clic medio: Configurar"
  }

  implicitWidth: barRow.implicitWidth + 10
  implicitHeight: bar ? bar.barSize : 26

  function close() {
    popupOpen = false
  }

  function clampInt(value, minVal, maxVal, fallback) {
    var n = parseInt(value, 10)
    if (isNaN(n)) return fallback
    return Math.max(minVal, Math.min(maxVal, n))
  }

  function shellSingleQuote(text) {
    return "'" + String(text || "").replace(/'/g, "'\\''") + "'"
  }

  function sendNotification(title, body) {
    if (!bar) return
    bar.run(
      "notify-send -a 'Pomodoro' -u normal "
      + shellSingleQuote(title) + " "
      + shellSingleQuote(body)
    )
  }

  function applySavedConfig(raw) {
    try {
      var parsed = JSON.parse(String(raw || "{}"))
      var nextFocus = clampInt(parsed.focusMinutes, 1, 180, focusMinutes)
      var nextBreak = clampInt(parsed.breakMinutes, 1, 60, breakMinutes)
      var nextAuto = typeof parsed.autoStart === "boolean" ? parsed.autoStart : autoStart

      var focusChanged = nextFocus !== focusMinutes
      var breakChanged = nextBreak !== breakMinutes
      focusMinutes = nextFocus
      breakMinutes = nextBreak
      autoStart = nextAuto

      if (!running && !userModifiedTimer) {
        remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60
      } else if (!running && ((isBreak && breakChanged) || (!isBreak && focusChanged))) {
        remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60
      }
    } catch (e) {
      // Keep defaults on invalid JSON
    }
    configLoaded = true
  }

  function saveConfig() {
    if (!configLoaded) return
    var payload = {
      focusMinutes: focusMinutes,
      breakMinutes: breakMinutes,
      autoStart: autoStart
    }
    configFile.setText(JSON.stringify(payload, null, 2) + "\n")
  }

  function setFocusMinutes(minutes) {
    var next = clampInt(minutes, 1, 180, focusMinutes)
    if (next === focusMinutes) return
    focusMinutes = next
    if (!isBreak && !running) {
      remainingSeconds = focusMinutes * 60
    }
    saveConfig()
  }

  function setBreakMinutes(minutes) {
    var next = clampInt(minutes, 1, 60, breakMinutes)
    if (next === breakMinutes) return
    breakMinutes = next
    if (isBreak && !running) {
      remainingSeconds = breakMinutes * 60
    }
    saveConfig()
  }

  function applyPreset(focusMin, breakMin) {
    focusMinutes = clampInt(focusMin, 1, 180, focusMinutes)
    breakMinutes = clampInt(breakMin, 1, 60, breakMinutes)
    if (!running) {
      remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60
    }
    saveConfig()
  }

  function toggleRunning() {
    userModifiedTimer = true
    running = !running
  }

  function resetTimer() {
    userModifiedTimer = false
    running = false
    remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60
  }

  function switchPhase() {
    userModifiedTimer = false
    running = false
    isBreak = !isBreak
    remainingSeconds = (isBreak ? breakMinutes : focusMinutes) * 60
  }

  onPopupOpenChanged: {
    if (popupOpen && bar) bar.hideTooltip(root)
  }

  Component.onDestruction: {
    if (bar) bar.hideTooltip(root)
  }

  FileView {
    id: configFile
    path: root.configPath
    atomicWrites: true
    watchChanges: true
    printErrors: false
    onLoaded: root.applySavedConfig(text())
    onLoadFailed: root.configLoaded = true
    onFileChanged: reload()
  }

  Timer {
    id: countdownTimer
    interval: 1000
    repeat: true
    running: root.running
    onTriggered: {
      if (root.remainingSeconds > 1) {
        root.remainingSeconds -= 1
        return
      }

      var finishedFocus = !root.isBreak
      root.isBreak = finishedFocus
      root.remainingSeconds = (root.isBreak ? root.breakMinutes : root.focusMinutes) * 60
      root.running = root.autoStart

      if (finishedFocus) {
        root.sendNotification(
          "Pomodoro completado",
          "Enfoque terminado. Hora de descansar (" + root.breakMinutes + " min)."
        )
      } else {
        root.sendNotification(
          "Descanso terminado",
          "De vuelta al enfoque (" + root.focusMinutes + " min)."
        )
      }
    }
  }

  Row {
    id: barRow
    anchors.centerIn: parent
    spacing: 4

    Item {
      id: timerHitbox
      implicitWidth: timerContent.implicitWidth + 4
      implicitHeight: root.implicitHeight
      anchors.verticalCenter: parent.verticalCenter

      Row {
        id: timerContent
        anchors.centerIn: parent
        spacing: 5

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.isBreak ? "󰅶" : "󰔟"
          color: root.running && !root.isBreak ? root.urgentColor : root.barFg
          font.family: root.fontName
          font.pixelSize: 13
          opacity: root.running ? 1.0 : 0.72
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.formattedTime
          color: root.barFg
          font.family: root.fontName
          font.pixelSize: 12
          opacity: root.running ? 1.0 : 0.82
        }
      }

      MouseArea {
        id: timerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton) {
            root.resetTimer()
          } else if (mouse.button === Qt.MiddleButton) {
            root.popupOpen = !root.popupOpen
          } else if (mouse.button === Qt.LeftButton) {
            root.toggleRunning()
          }
          if (root.bar && !root.popupOpen && containsMouse) {
            root.bar.showTooltip(root, root.tooltipText)
          }
        }

        onEntered: {
          if (root.bar && !root.popupOpen) root.bar.showTooltip(root, root.tooltipText)
        }
        onExited: {
          if (root.bar) root.bar.hideTooltip(root)
        }
      }
    }

    Rectangle {
      id: configTrigger
      width: 18
      height: 18
      radius: 4
      anchors.verticalCenter: parent.verticalCenter
      color: (configMouse.containsMouse || root.popupOpen)
        ? Qt.rgba(root.barFg.r, root.barFg.g, root.barFg.b, root.popupOpen ? 0.22 : 0.14)
        : "transparent"

      Text {
        anchors.centerIn: parent
        text: "󰒓"
        color: root.barFg
        font.family: root.fontName
        font.pixelSize: 11
        opacity: (configMouse.containsMouse || root.popupOpen) ? 1.0 : 0.55
      }

      MouseArea {
        id: configMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.popupOpen = !root.popupOpen
        onEntered: {
          if (root.bar && !root.popupOpen) root.bar.showTooltip(root, "Configurar Pomodoro")
        }
        onExited: {
          if (root.bar) root.bar.hideTooltip(root)
        }
      }
    }
  }

  component DurationRow: Row {
    id: dRow
    property string label: ""
    property int value: 25
    property int minValue: 1
    property int maxValue: 180
    signal adjusted(int nextValue)

    width: parent ? parent.width : 240
    spacing: Style.space(6)

    Text {
      text: dRow.label
      color: root.fg
      font.family: root.fontName
      font.pixelSize: Style.font.body
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(Style.space(68), parent.width - stepperRow.implicitWidth - Style.space(6))
      elide: Text.ElideRight
    }

    Row {
      id: stepperRow
      spacing: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter

      Button {
        text: "-5"
        fontFamily: root.fontName
        fontSize: Style.font.caption
        foreground: root.fg
        bordered: true
        horizontalPadding: Style.space(6)
        verticalPadding: Style.space(4)
        enabled: dRow.value > dRow.minValue
        opacity: enabled ? 1.0 : 0.4
        onClicked: dRow.adjusted(Math.max(dRow.minValue, dRow.value - 5))
      }

      Button {
        text: "-"
        fontFamily: root.fontName
        fontSize: Style.font.body
        foreground: root.fg
        bordered: true
        horizontalPadding: Style.space(8)
        verticalPadding: Style.space(4)
        enabled: dRow.value > dRow.minValue
        opacity: enabled ? 1.0 : 0.4
        onClicked: dRow.adjusted(Math.max(dRow.minValue, dRow.value - 1))
      }

      BorderSurface {
        width: Style.space(56)
        height: Style.space(26)
        radius: Style.cornerRadius
        color: Style.normalFillFor(root.fg, Commons.Color.accent)
        borderSpec: Border.controlSpec("normal", root.fg, Commons.Color.accent)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          anchors.centerIn: parent
          text: dRow.value + "m"
          color: root.fg
          font.family: root.fontName
          font.pixelSize: Style.font.body
          font.bold: true
        }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.NoButton
          onWheel: function(wheel) {
            var delta = wheel.angleDelta.y > 0 ? 1 : -1
            var next = Math.max(dRow.minValue, Math.min(dRow.maxValue, dRow.value + delta))
            if (next !== dRow.value) dRow.adjusted(next)
          }
        }
      }

      Button {
        text: "+"
        fontFamily: root.fontName
        fontSize: Style.font.body
        foreground: root.fg
        bordered: true
        horizontalPadding: Style.space(8)
        verticalPadding: Style.space(4)
        enabled: dRow.value < dRow.maxValue
        opacity: enabled ? 1.0 : 0.4
        onClicked: dRow.adjusted(Math.min(dRow.maxValue, dRow.value + 1))
      }

      Button {
        text: "+5"
        fontFamily: root.fontName
        fontSize: Style.font.caption
        foreground: root.fg
        bordered: true
        horizontalPadding: Style.space(6)
        verticalPadding: Style.space(4)
        enabled: dRow.value < dRow.maxValue
        opacity: enabled ? 1.0 : 0.4
        onClicked: dRow.adjusted(Math.min(dRow.maxValue, dRow.value + 5))
      }
    }
  }

  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    focusTarget: popupKeyCatcher
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(popupCol.implicitHeight)

    Item {
      id: popupKeyCatcher
      Keys.onEscapePressed: root.close()
    }

    Column {
      id: popupCol
      width: parent.width
      spacing: Style.space(10)

      // Header: phase + live countdown
      Item {
        width: parent.width
        height: Math.max(headerLeft.implicitHeight, headerTime.implicitHeight)

        Row {
          id: headerLeft
          spacing: Style.space(6)
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter

          Text {
            text: root.isBreak ? "󰅶" : "󰔟"
            color: root.running && !root.isBreak ? root.urgentColor : root.fg
            font.family: root.fontName
            font.pixelSize: Style.font.iconLarge
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            spacing: Style.space(1)
            anchors.verticalCenter: parent.verticalCenter

            Text {
              text: "Pomodoro"
              color: root.fg
              font.family: root.fontName
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }

            Text {
              text: root.phaseLabel + (root.running ? " · En marcha" : " · En pausa")
              color: root.fgMuted
              font.family: root.fontName
              font.pixelSize: Style.font.caption
            }
          }
        }

        Text {
          id: headerTime
          text: root.formattedTime
          color: root.fg
          font.family: root.fontName
          font.pixelSize: Style.font.heading
          font.bold: true
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      // Action buttons
      Row {
        width: parent.width
        spacing: Style.space(6)

        Button {
          width: Math.floor((parent.width - Style.space(12)) / 3)
          text: root.running ? "Pausar" : "Iniciar"
          fontFamily: root.fontName
          fontSize: Style.font.bodySmall
          foreground: root.fg
          bordered: true
          selected: root.running
          horizontalPadding: Style.space(6)
          verticalPadding: Style.space(5)
          onClicked: root.toggleRunning()
        }

        Button {
          width: Math.floor((parent.width - Style.space(12)) / 3)
          text: "Reiniciar"
          fontFamily: root.fontName
          fontSize: Style.font.bodySmall
          foreground: root.fg
          bordered: true
          horizontalPadding: Style.space(6)
          verticalPadding: Style.space(5)
          onClicked: root.resetTimer()
        }

        Button {
          width: parent.width - 2 * Math.floor((parent.width - Style.space(12)) / 3) - Style.space(12)
          text: root.isBreak ? "Enfoque" : "Descanso"
          fontFamily: root.fontName
          fontSize: Style.font.bodySmall
          foreground: root.fg
          bordered: true
          horizontalPadding: Style.space(6)
          verticalPadding: Style.space(5)
          onClicked: root.switchPhase()
        }
      }

      PanelSeparator {
        foreground: root.fg
      }

      // Quick presets
      Column {
        width: parent.width
        spacing: Style.space(6)

        Text {
          text: "Ajustes rápidos"
          color: root.fgMuted
          font.family: root.fontName
          font.pixelSize: Style.font.caption
        }

        Row {
          width: parent.width
          spacing: Style.space(6)

          Repeater {
            model: [
              { label: "25 / 5", focus: 25, rest: 5 },
              { label: "30 / 5", focus: 30, rest: 5 },
              { label: "45 / 10", focus: 45, rest: 10 },
              { label: "50 / 10", focus: 50, rest: 10 }
            ]

            Button {
              required property var modelData
              width: Math.floor((parent.width - Style.space(18)) / 4)
              text: modelData.label
              fontFamily: root.fontName
              fontSize: Style.font.caption
              foreground: root.fg
              bordered: true
              selected: root.focusMinutes === modelData.focus && root.breakMinutes === modelData.rest
              horizontalPadding: Style.space(4)
              verticalPadding: Style.space(4)
              onClicked: root.applyPreset(modelData.focus, modelData.rest)
            }
          }
        }
      }

      PanelSeparator {
        foreground: root.fg
      }

      // Custom durations
      Column {
        width: parent.width
        spacing: Style.space(8)

        DurationRow {
          label: "Enfoque"
          value: root.focusMinutes
          minValue: 1
          maxValue: 180
          onAdjusted: function(next) { root.setFocusMinutes(next) }
        }

        DurationRow {
          label: "Descanso"
          value: root.breakMinutes
          minValue: 1
          maxValue: 60
          onAdjusted: function(next) { root.setBreakMinutes(next) }
        }
      }

      PanelSeparator {
        foreground: root.fg
      }

      // Auto-start next phase
      Row {
        width: parent.width
        spacing: Style.space(8)

        Text {
          text: "Auto-iniciar siguiente fase"
          color: root.fg
          font.family: root.fontName
          font.pixelSize: Style.font.bodySmall
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - autoStartSwitch.implicitWidth - Style.space(8)
          elide: Text.ElideRight
        }

        ToggleSwitch {
          id: autoStartSwitch
          checked: root.autoStart
          foreground: root.fg
          anchors.verticalCenter: parent.verticalCenter
          onToggled: {
            root.autoStart = !root.autoStart
            root.saveConfig()
          }
        }
      }
    }
  }
}
