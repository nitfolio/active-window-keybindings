import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Active Window Keybindings: a floating, transparent, click-through bar at the bottom of the
// active window that lists the keybindings relevant to that window.
//
// Lifecycle (called by omarchy-shell): open(payloadJson), close(), toggle().
// Data comes from scripts/collect.sh (read-only hyprctl queries + JSON files).
Item {
  id: root

  // Injected by the host on load. Declared so the injection has somewhere to land.
  property var omarchyPath: ""
  property var shell: null
  property var manifest: null
  property var pluginRegistry: null
  property var barWidgetRegistry: null

  // ---- public state ------------------------------------------------------
  property bool opened: false

  // ---- active window geometry (monitor-relative, logical pixels) ---------
  property bool hasWin: false
  property string cls: ""
  property string monitorName: ""
  property real relX: 0
  property real relY: 0
  property real winW: 0
  property real winH: 0

  // ---- content -----------------------------------------------------------
  property var sections: []
  property string hint: ""
  property color cBg: "#111111"
  property color cFg: "#e6e6e6"
  property color cAccent: "#7aa2f7"
  property string keysForClass: ""   // class the current `sections` belong to

  property int maxPerSection: 12     // overridden by config.json
  readonly property real barMargin: 12
  readonly property string collectScript: decodeURIComponent(
    Qt.resolvedUrl("scripts/collect.sh").toString().replace(/^file:\/\//, ""))

  // ---- lifecycle ---------------------------------------------------------
  function open(payloadJson) {
    root.keysForClass = ""          // re-read apps.json / binds on every open
    root.opened = true
    root.refresh()
  }

  function close() {
    root.opened = false
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open("{}")
  }

  // ---- data flow ---------------------------------------------------------
  function refresh() {
    if (!root.opened) return
    if (!winProc.running) winProc.running = true
  }

  function onWindowData(text) {
    var d = null
    try { d = JSON.parse(text) } catch (e) { d = null }
    if (!d || !d.cls) {
      root.hasWin = false
      root.cls = ""
      return
    }
    root.monitorName = d.monitorName || ""
    root.relX = (d.x || 0) - (d.mx || 0)
    root.relY = (d.y || 0) - (d.my || 0)
    root.winW = d.w || 0
    root.winH = d.h || 0
    root.cls = d.cls
    root.hasWin = root.winW > 0 && root.winH > 0
    if (root.cls !== root.keysForClass && !keysProc.running) {
      root.keysForClass = root.cls
      keysProc.running = true
    }
  }

  function onKeysData(text) {
    var d = null
    try { d = JSON.parse(text) } catch (e) { d = null }
    if (!d) return
    root.sections = d.sections || []
    root.hint = d.hint || ""
    root.maxPerSection = (typeof d.maxPerSection === "number" && d.maxPerSection >= 1) ? Math.floor(d.maxPerSection) : 12
    if (d.colors) {
      root.cBg = d.colors.background || root.cBg
      root.cFg = d.colors.foreground || root.cFg
      root.cAccent = d.colors.accent || root.cAccent
    }
  }

  Process {
    id: winProc
    command: ["bash", root.collectScript, "window"]
    stdout: StdioCollector {
      onStreamFinished: root.onWindowData(text)
    }
  }

  Process {
    id: keysProc
    command: ["bash", root.collectScript, "keys", root.keysForClass]
    stdout: StdioCollector {
      onStreamFinished: root.onKeysData(text)
    }
  }

  // Follow the active window (focus changes, moves, resizes) while shown.
  Timer {
    interval: 700
    repeat: true
    running: root.opened
    onTriggered: root.refresh()
  }

  // ---- the surface -------------------------------------------------------
  PanelWindow {
    id: win

    screen: {
      var list = Quickshell.screens
      for (let i = 0; i < list.length; i++)
        if (list[i].name === root.monitorName) return list[i]
      return list.length > 0 ? list[0] : null
    }
    visible: root.opened && root.hasWin

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.namespace: "active-window-keybindings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Empty input region: every click and key goes through to the window below.
    mask: Region {}

    Rectangle {
      id: bar

      width: Math.max(220, Math.min(root.winW - 2 * root.barMargin, 1100))
      height: content.implicitHeight + 22
      x: root.relX + (root.winW - width) / 2
      y: root.relY + root.winH - height - root.barMargin

      radius: 12
      color: Qt.rgba(root.cBg.r, root.cBg.g, root.cBg.b, 0.78)
      border.width: 1
      border.color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.55)

      Column {
        id: content
        x: 14
        y: 11
        width: bar.width - 28
        spacing: 6

        Repeater {
          model: root.sections

          delegate: Flow {
            id: sectionFlow
            required property var modelData
            width: content.width
            spacing: 8

            Text {
              text: sectionFlow.modelData.title + "  ▸"
              color: root.cAccent
              font.pixelSize: 13
              font.bold: true
              height: 24
              verticalAlignment: Text.AlignVCenter
            }

            Repeater {
              model: sectionFlow.modelData.items.slice(0, root.maxPerSection)

              delegate: Row {
                id: chip
                required property var modelData
                spacing: 5
                height: 24

                Rectangle {
                  height: 22
                  width: keyText.implicitWidth + 12
                  anchors.verticalCenter: parent.verticalCenter
                  radius: 5
                  color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22)
                  Text {
                    id: keyText
                    anchors.centerIn: parent
                    text: chip.modelData.keys
                    color: root.cFg
                    font.family: "monospace"
                    font.pixelSize: 12
                    font.bold: true
                  }
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: chip.modelData.desc
                  color: root.cFg
                  opacity: 0.85
                  font.pixelSize: 12
                }
              }
            }

            Text {
              visible: sectionFlow.modelData.items.length > root.maxPerSection
              text: "+" + (sectionFlow.modelData.items.length - root.maxPerSection) + " more"
              color: root.cFg
              opacity: 0.55
              font.pixelSize: 12
              height: 24
              verticalAlignment: Text.AlignVCenter
            }
          }
        }

        Text {
          visible: root.hint !== ""
          width: content.width
          text: root.hint
          color: root.cFg
          opacity: 0.7
          font.pixelSize: 12
          wrapMode: Text.WordWrap
        }
      }
    }
  }
}
