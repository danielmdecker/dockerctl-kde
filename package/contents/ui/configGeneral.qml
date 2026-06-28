import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configPage

    // The plasmoid config system loads/saves these `cfg_<key>` properties automatically.
    property alias cfg_showRunningOnly: runningOnlyCheck.checked
    property alias cfg_refreshInterval: refreshSpin.value
    property alias cfg_terminalApplication: terminalField.text
    property alias cfg_dockerExecutable: dockerField.text

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: runningOnlyCheck
            Kirigami.FormData.label: i18n("Filter:")
            text: i18n("Show running containers only")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.SpinBox {
            id: refreshSpin
            Kirigami.FormData.label: i18n("Auto-refresh interval:")
            from: 1
            to: 3600
            editable: true
            textFromValue: function (value) {
                return i18np("%1 second", "%1 seconds", value)
            }
            valueFromText: function (text) {
                return parseInt(text, 10)
            }
        }

        QQC2.TextField {
            id: terminalField
            Kirigami.FormData.label: i18n("Terminal application:")
            placeholderText: i18n("Auto-detect (system default)")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        }

        QQC2.TextField {
            id: dockerField
            Kirigami.FormData.label: i18n("Docker executable:")
            placeholderText: "docker"
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        }
    }
}
