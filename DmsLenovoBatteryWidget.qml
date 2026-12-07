import QtQuick
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Widgets
import qs.Modules.Plugins
import Quickshell.Io

PluginComponent {
    id: root

    property bool isConservationModeActive: false
    property int refreshInterval: pluginData.refreshInterval || 5
    property int conservationChargeLimit: pluginData.conservationChargeLimit ?? 80
    property string lenovoAcpiId: "/sys/bus/platform/devices/VPC2004:00"
    property string conservationModeAcpiNode: "/conservation_mode"
    property bool hardwareExists: false
    property bool scaleToConservationLimit: pluginData.scaleToConservationLimit ?? false
    property bool statusKnown: false

    onScaleToConservationLimitChanged: {
        if (scaleToConservationLimit)
            syncChargeLimit();
        else
            restoreChargeLimit();
    }
    onConservationChargeLimitChanged: {
        if (scaleToConservationLimit)
            syncChargeLimit();
    }

    // Control Center Widget Properties
    ccWidgetIcon: {
        if (!root.hardwareExists)
            return "battery_alert";
        return root.isConservationModeActive ? "battery_android_frame_shield" : "battery_android_shield";
    }
    ccWidgetPrimaryText: "Battery Conservation"
    ccWidgetSecondaryText: {
        if (!root.hardwareExists)
            return "Hardware not found";
        return root.isConservationModeActive ? "Active" : "Inactive";
    }
    ccWidgetIsActive: root.hardwareExists && root.isConservationModeActive
    onCcWidgetToggled: {
        if (root.hardwareExists) {
            root.toggleConservationMode();
        } else {
            ToastService.showError("Lenovo ACPI device not found");
        }
    }
    ccDetailHeight: 280
    ccDetailContent: Component {
        Column {
            width: parent.width
            spacing: Theme.spacingM
            padding: Theme.spacingM
            StyledText {
                width: parent.width
                text: "Battery Conservation Mode"
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Bold
                color: Theme.surfaceText
            }
            StyledRect {
                width: parent.width
                height: 1
                color: Theme.surfaceVariant
            }
            Row {
                width: parent.width
                spacing: Theme.spacingS
                DIcon {
                    name: root.hardwareExists ? (root.isConservationModeActive ? "check_circle" : "cancel") : "error"
                    size: Theme.iconSize
                    color: root.hardwareExists ? (root.isConservationModeActive ? Theme.success : Theme.error) : Theme.error
                    anchors.verticalCenter: parent.verticalCenter
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    StyledText {
                        text: root.hardwareExists ? (root.isConservationModeActive ? "Conservation Mode Enabled" : "Conservation Mode Disabled") : "Hardware Not Detected"
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Medium
                        color: Theme.surfaceText
                    }
                    StyledText {
                        text: root.hardwareExists ? "Battery charging limited to ~60-80%" : "Lenovo VPC2004 ACPI device not found"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        wrapMode: Text.WordWrap
                    }
                }
            }
            StyledRect {
                width: parent.width
                height: 1
                color: Theme.surfaceVariant
            }
            StyledText {
                text: "Details"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: Theme.surfaceText
            }
            Row {
                spacing: Theme.spacingS
                StyledText {
                    text: "ACPI device:"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
                StyledText {
                    text: root.lenovoAcpiId
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                }
            }
            Row {
                spacing: Theme.spacingS
                StyledText {
                    text: "Hardware detected:"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
                DIcon {
                    name: root.hardwareExists ? "check_circle" : "cancel"
                    size: 16
                    color: root.hardwareExists ? Theme.success : Theme.error
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Row {
                visible: root.hardwareExists
                spacing: Theme.spacingS
                StyledText {
                    text: "Current mode:"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
                StyledText {
                    text: root.isConservationModeActive ? "Limited (60-80%)" : "Normal (100%)"
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: root.isConservationModeActive ? Theme.primary : Theme.surfaceText
                }
            }
            Item {
                width: 1
                height: Theme.spacingS
                visible: false
            }
            DButton {
                width: parent.width
                text: root.isConservationModeActive ? "Disable Conservation Mode" : "Enable Conservation Mode"
                iconName: root.isConservationModeActive ? "battery_android_frame_shield" : "battery_android_shield"
                enabled: root.hardwareExists
                onClicked: root.toggleConservationMode()
            }
            StyledText {
                visible: !root.hardwareExists
                width: parent.width
                text: "Note: This feature is only available on supported Lenovo laptops."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }
        }
    }

    Process {
        id: hardwareCheck
        command: ["test", "-d", root.lenovoAcpiId]
        running: true
        onExited: code => {
            if (code === 0) {
                root.hardwareExists = (code === 0);
            } else {
                ToastService.showError("Lenovo ACPI device " + root.lenovoAcpiId + " not found.");
            }
        }
    }

    Timer {
        interval: root.refreshInterval * 1000
        running: root.hardwareExists
        repeat: true
        onTriggered: statusCheck.running = true
    }

    Process {
        id: statusCheck
        command: ["cat", root.lenovoAcpiId + root.conservationModeAcpiNode]
        running: root.hardwareExists

        property string pendingTarget: ""

        stdout: StdioCollector {
            id: outputCollector
            onStreamFinished: {
                const value = this.text.trim();
                if (value === "0") {
                    isConservationModeActive = false;
                } else if (value === "1") {
                    isConservationModeActive = true;
                } else {
                    ToastService.showError("Can't determine conservation mode status.");
                    statusCheck.pendingTarget = "";
                    statusCheck.running = false;
                    return;
                }
                root.statusKnown = true;
                root.syncChargeLimit();
                if (statusCheck.pendingTarget !== "" && value === statusCheck.pendingTarget) {
                    ToastService.showInfo(isConservationModeActive ? "Conservation mode enabled" : "Conservation mode disabled");
                    statusCheck.pendingTarget = "";
                }
                statusCheck.running = false;
            }
        }
    }

    function syncChargeLimit() {
        if (!root.scaleToConservationLimit || !root.statusKnown)
            return;
        const limit = root.isConservationModeActive ? root.conservationChargeLimit : 100;
        if (SettingsData.batteryChargeLimit !== limit)
            SettingsData.set("batteryChargeLimit", limit);
    }

    // Called once when the option is turned off: undo our own value, leave any other user-chosen limit alone.
    function restoreChargeLimit() {
        if (SettingsData.batteryChargeLimit === root.conservationChargeLimit)
            SettingsData.set("batteryChargeLimit", 100);
    }

    function toggleConservationMode() {
        if (statusCheck.running || statusCheck.pendingTarget !== "") {
            console.log("Process already running, ignoring click.");
            return;
        }

        const targetValue = root.isConservationModeActive ? "0" : "1";
        statusCheck.pendingTarget = targetValue;
        Proc.runCommand("dmsLenovoBatterySettings.toggleConservationMode", ["pkexec", "sh", "-c", `echo ${targetValue} > ${root.lenovoAcpiId}${root.conservationModeAcpiNode}`], (output, exitCode) => {
            if (exitCode === 0) {
                statusCheck.running = true;
                return;
            }
            statusCheck.pendingTarget = "";
            if (exitCode === 126 || exitCode === 127) {
                ToastService.showError("Authentication error. Command aborted or no graphical polkit agent is running.");
            } else {
                ToastService.showError("Unknown error toggling battery setting. Code: " + exitCode);
            }
        });
    }

    horizontalBarPill: Component {
        MouseArea {
            implicitWidth: contentRow.implicitWidth
            implicitHeight: contentRow.implicitHeight
            cursorShape: Qt.PointingHandCursor
            onClicked: toggleConservationMode()

            Row {
                id: contentRow
                spacing: Theme.spacingS

                DIcon {
                    name: root.isConservationModeActive ? "battery_android_frame_shield" : "battery_android_shield"
                    size: Theme.iconSize - 6
                    color: root.isConservationModeActive ? Theme.primary : Theme.surfaceText
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.hardwareExists
                }
            }
        }
    }

    verticalBarPill: Component {
        MouseArea {
            implicitWidth: contentColumn.implicitWidth
            implicitHeight: contentColumn.implicitHeight
            cursorShape: Qt.PointingHandCursor
            onClicked: toggleConservationMode()

            Column {
                id: contentColumn
                spacing: Theme.spacingS

                DIcon {
                    name: root.isConservationModeActive ? "battery_android_frame_shield" : "battery_android_shield"
                    size: Theme.iconSize - 6
                    color: root.isConservationModeActive ? Theme.primary : Theme.surfaceText
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.hardwareExists
                }
            }
        }
    }
}
