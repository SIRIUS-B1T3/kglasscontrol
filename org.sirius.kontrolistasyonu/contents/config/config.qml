import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: "Görünüm"; icon: "preferences-desktop-theme"; source: "configAppearance.qml" }
    ConfigCategory { name: "Karolar ve Davranış"; icon: "view-grid"; source: "configBehavior.qml" }
    ConfigCategory { name: "Özel Komutlar"; icon: "system-run"; source: "configCustom.qml" }
    ConfigCategory { name: "Tema ve Sistem"; icon: "preferences-desktop-color"; source: "configGeneral.qml" }
    ConfigCategory { name: "Güncelleme ve Sürüm"; icon: "system-software-update"; source: "configUpdates.qml" }
}
