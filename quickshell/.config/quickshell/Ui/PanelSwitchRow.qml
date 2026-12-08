import QtQuick
import qs.Commons
import qs.Commons as Commons

// A panel row with a label and a switch on the trailing edge. The whole row
// takes the click and the panel cursor, so the switch itself only shows the
// state. Lighter than `Toggle`: no box until hovered or under the cursor.
CursorSurface {
  id: root

  property string label: ""
  property bool checked: false
  property string fontFamily: Style.font.family

  signal activated()
  signal hovered(bool isHovered)

  implicitHeight: Math.max(rowLabel.implicitHeight, rowSwitch.implicitHeight) + Style.spacing.xl

  Text {
    id: rowLabel
    anchors.left: parent.left
    anchors.right: rowSwitch.left
    anchors.leftMargin: Style.space(6)
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: root.label
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  ToggleSwitch {
    id: rowSwitch
    anchors.right: parent.right
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter
    checked: root.checked
    interactive: false
    foreground: root.foreground
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onContainsMouseChanged: root.hovered(containsMouse)
    onClicked: root.activated()
  }
}
