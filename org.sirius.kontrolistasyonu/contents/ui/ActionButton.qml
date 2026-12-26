import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

// Yuvarlatılmış hap şeklinde, cam/Windows 13 temasıyla uyumlu eylem düğmesi
PlasmaComponents3.Button {
    id: b
    property var iconNames: []

    implicitHeight: 34
    leftPadding: 14
    rightPadding: 14
    topPadding: 6
    bottomPadding: 6
    hoverEnabled: true

    background: Rectangle {
        radius: height / 2
        scale: b.down ? 0.96 : 1.0
        color: !b.enabled ? Qt.alpha(Kirigami.Theme.textColor, 0.04)
             : b.highlighted ? (b.down ? Qt.darker(Kirigami.Theme.highlightColor, 1.12)
                              : b.hovered ? Qt.lighter(Kirigami.Theme.highlightColor, 1.08)
                              : Kirigami.Theme.highlightColor)
             : b.flat ? Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.16 : (b.hovered ? 0.10 : 0.0))
             : Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.18 : (b.hovered ? 0.13 : 0.08))
        border.width: b.flat || b.highlighted ? 0 : 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, b.hovered ? 0.16 : 0.10)
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 90 } }
    }

    contentItem: RowLayout {
        spacing: b.iconNames.length > 0 && b.text !== "" ? 5 : 0
        Item {
            visible: b.iconNames.length > 0
            readonly property int isz: b.implicitHeight <= 28 ? 14 : 16
            Layout.preferredWidth: isz; Layout.preferredHeight: isz
            Layout.alignment: Qt.AlignVCenter
            Kirigami.Theme.colorSet: b.highlighted ? Kirigami.Theme.Selection : Kirigami.Theme.Window
            Kirigami.Theme.inherit: !b.highlighted
            SysIcon { anchors.fill: parent; names: b.iconNames }
        }
        PlasmaComponents3.Label {
            visible: b.text !== ""
            Layout.fillWidth: true
            text: b.text
            font.pixelSize: b.implicitHeight <= 28 ? 11 : 12
            font.weight: b.highlighted ? Font.DemiBold : Font.Normal
            color: b.highlighted ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            opacity: b.enabled ? 1.0 : 0.45
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
