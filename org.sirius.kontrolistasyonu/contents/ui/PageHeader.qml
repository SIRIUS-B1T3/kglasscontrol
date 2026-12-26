import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

RowLayout {
    id: ph
    property var app
    property string title
    default property alias actions: actionRow.data
    signal back()
    spacing: 10

    IconButton { app: ph.app; flat: true; iconNames: ["go-previous", "arrow-left", "go-previous-symbolic"]; onClicked: ph.back() }
    QQC2.Label {
        Layout.fillWidth: true
        text: ph.title
        font.pixelSize: 16
        font.weight: Font.Bold
        elide: Text.ElideRight
        color: Kirigami.Theme.textColor
    }
    RowLayout { id: actionRow; spacing: 8 }
}
