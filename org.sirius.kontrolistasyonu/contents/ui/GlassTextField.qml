import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Yuvarlatılmış, cam/Windows 13 temasıyla uyumlu metin giriş alanı
QQC2.TextField {
    id: field

    leftPadding: 14
    rightPadding: 14
    topPadding: 8
    bottomPadding: 8
    implicitHeight: 36
    color: Kirigami.Theme.textColor
    placeholderTextColor: Qt.alpha(Kirigami.Theme.textColor, 0.52)
    selectionColor: Qt.alpha(Kirigami.Theme.highlightColor, 0.35)
    selectedTextColor: Kirigami.Theme.textColor
    verticalAlignment: TextInput.AlignVCenter
    font.pixelSize: 12

    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, field.activeFocus ? 0.11 : (field.hovered ? 0.09 : 0.06))
        border.width: field.activeFocus ? 1.5 : 1
        border.color: field.activeFocus
                      ? Qt.alpha(Kirigami.Theme.highlightColor, 0.75)
                      : Qt.alpha(Kirigami.Theme.textColor, field.hovered ? 0.18 : 0.12)
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }
    }
}
