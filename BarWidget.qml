import QtQuick
import qs.Ui

// Bar button that toggles this plugin's keybindings overlay.
// It runs the same command as the optional hotkey, so both behave identically.
BarWidget {
  id: root
  moduleName: "io.github.nitfolio.active-window-keybindings"

  readonly property string pluginId: "io.github.nitfolio.active-window-keybindings"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    tooltipText: "Active window keybindings"
    onPressed: function(b) {
      if (!root.bar) return
      if (b === Qt.LeftButton) root.bar.run("omarchy-shell shell toggle " + root.pluginId)
    }
  }
}
