import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Lock, log out, reboot or shut down, laid out like the app list.
// Up/Down or Ctrl+P/Ctrl+N to move, Enter to run.
Item {
  id: root

  readonly property var entries: [
    { label: "Lock", icon: "\u{f033e}", action: "shell-system-lock" },
    { label: "Logout", icon: "\u{f0343}", action: "shell-system logout" },
    { label: "Reboot", icon: "\u{f0709}", action: "shell-system reboot" },
    { label: "Shutdown", icon: "\u{f0425}", action: "shell-system shutdown" }
  ]

  property bool opened: false
  property int selectedIndex: 0
  // Last pointer position over the list, in screen coordinates.
  property var lastPointer: null

  readonly property int iconSize: Math.round(36 * Style.fontScale)
  readonly property int cellGutter: Style.spacing.sm
  readonly property int rowHeight: iconSize + Style.spacing.sm * 2
  readonly property int visibleRows: entries.length
  readonly property int borderWidth: Math.max(1, Style.space(2))
  readonly property int contentMargin: Style.spacing.panelPadding
  readonly property int inset: contentMargin + borderWidth
  readonly property int screenMargin: Style.space(40)

  readonly property int cardWidth: Math.min(panel.width - screenMargin * 2, Style.space(560))
  readonly property int listWidth: cardWidth - inset * 2
  readonly property int cardHeight: Math.min(panel.height - screenMargin * 2, inset * 2 + visibleRows * rowHeight)

  function open() {
    root.selectedIndex = 0
    root.lastPointer = null
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function select(delta) {
    if (root.entries.length === 0) return
    root.selectedIndex = Math.max(0, Math.min(root.entries.length - 1, root.selectedIndex + delta))
  }

  function run(index) {
    var entry = root.entries[index]
    if (!entry) return
    root.close()
    Util.execDetached(entry.action)
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "shell-power"
    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: root.close()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      anchors.centerIn: parent
      radius: Style.cornerRadius
      color: Commons.Color.menu.background
      borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, root.borderWidth)
      padding: root.contentMargin

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
      }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.close()
          } else if (event.key === Qt.Key_Up
                     || (event.key === Qt.Key_P && event.modifiers === Qt.ControlModifier)) {
            root.select(-1)
          } else if (event.key === Qt.Key_Down
                     || (event.key === Qt.Key_N && event.modifiers === Qt.ControlModifier)) {
            root.select(1)
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.run(root.selectedIndex)
          } else {
            return
          }
          event.accepted = true
        }
      }

      ListView {
        id: list
        width: root.listWidth
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: card.contentTopInset
        anchors.bottomMargin: card.contentBottomInset
        model: root.entries
        clip: true
        interactive: false

        delegate: Rectangle {
          id: cell

          required property int index
          required property var modelData
          readonly property bool selected: index === root.selectedIndex

          width: ListView.view.width
          height: root.rowHeight
          radius: Style.cornerRadius
          color: cell.selected ? Commons.Color.menu.selectedBackground : "transparent"

          Text {
            id: icon
            anchors.left: parent.left
            anchors.leftMargin: Style.spacing.controlPaddingX
            anchors.verticalCenter: parent.verticalCenter
            width: root.iconSize
            height: root.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            text: cell.modelData.icon
            color: cell.selected ? Commons.Color.menu.selectedText : Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Math.round(root.iconSize * 0.8)
          }

          Text {
            anchors.left: icon.right
            anchors.leftMargin: Style.spacing.md
            anchors.right: parent.right
            anchors.rightMargin: Style.spacing.controlPaddingX
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: cell.modelData.label
            color: cell.selected ? Commons.Color.menu.selectedText : Commons.Color.menu.text
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            // Only a real pointer move selects, so a still pointer does
            // not steal the keyboard selection.
            onPositionChanged: function(mouse) {
              var g = cell.mapToGlobal(mouse.x, mouse.y)
              var last = root.lastPointer
              root.lastPointer = g
              if (!last || (Math.abs(g.x - last.x) < 1 && Math.abs(g.y - last.y) < 1)) return
              root.selectedIndex = cell.index
            }
            onClicked: root.run(cell.index)
          }
        }
      }
    }
  }
}
