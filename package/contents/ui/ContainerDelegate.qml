import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: delegate

    property var backend
    signal deleteClicked(string id, string name)

    // Roles provided by the ListModel in main.qml.
    required property string containerId
    required property string name
    required property string image
    required property string containerState
    required property string status

    implicitHeight: Kirigami.Units.gridUnit * 2.5

    readonly property bool running: containerState === "running"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        // status indicator dot
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Kirigami.Units.gridUnit * 0.6
            implicitHeight: Kirigami.Units.gridUnit * 0.6
            radius: width / 2
            color: delegate.running ? Kirigami.Theme.positiveTextColor
                 : delegate.containerState === "paused" ? Kirigami.Theme.neutralTextColor
                 : Kirigami.Theme.disabledTextColor
        }

        // name + image
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: delegate.name
                elide: Text.ElideRight
                font.weight: Font.Bold
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: delegate.image
                elide: Text.ElideRight
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
        }

        // status text (hidden when the popup is narrow)
        PlasmaComponents.Label {
            text: delegate.status
            elide: Text.ElideRight
            opacity: 0.7
            visible: delegate.width > Kirigami.Units.gridUnit * 17
            Layout.maximumWidth: delegate.width * 0.28
        }

        // ---- action buttons (colored via Kirigami semantic theme colors) ----
        PlasmaComponents.ToolButton {
            visible: !delegate.running
            icon.name: "media-playback-start"
            icon.color: Kirigami.Theme.positiveTextColor
            display: QQC2.AbstractButton.IconOnly
            onClicked: delegate.backend.startContainer(delegate.containerId)
            QQC2.ToolTip.text: i18n("Start")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
        PlasmaComponents.ToolButton {
            visible: delegate.running
            icon.name: "media-playback-stop"
            icon.color: Kirigami.Theme.neutralTextColor
            display: QQC2.AbstractButton.IconOnly
            onClicked: delegate.backend.stopContainer(delegate.containerId)
            QQC2.ToolTip.text: i18n("Stop")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
        PlasmaComponents.ToolButton {
            enabled: delegate.running
            icon.name: "utilities-terminal"
            icon.color: enabled ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor
            display: QQC2.AbstractButton.IconOnly
            onClicked: delegate.backend.execContainer(delegate.containerId)
            QQC2.ToolTip.text: enabled ? i18n("Open a shell (exec)") : i18n("Container is not running")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
        PlasmaComponents.ToolButton {
            icon.name: "view-list-text"
            icon.color: Kirigami.Theme.linkColor
            display: QQC2.AbstractButton.IconOnly
            onClicked: delegate.backend.showLogs(delegate.containerId)
            QQC2.ToolTip.text: i18n("Show logs")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
        PlasmaComponents.ToolButton {
            enabled: !delegate.running
            icon.name: "edit-delete"
            icon.color: enabled ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
            display: QQC2.AbstractButton.IconOnly
            onClicked: delegate.deleteClicked(delegate.containerId, delegate.name)
            QQC2.ToolTip.text: enabled ? i18n("Delete") : i18n("Stop the container before deleting")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
    }
}
