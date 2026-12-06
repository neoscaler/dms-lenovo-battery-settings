import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "dmsLenovoBatterySettings"

    StyledText {
        width: parent.width
        text: "Lenovo battery settings config"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Click the icon in your bar to toggle specific battery setting"
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    SliderSetting {
        settingKey: "refreshInterval"
        label: "Refresh Interval"
        description: "Context refresh interval (in seconds)."
        defaultValue: 5
        minimum: 1
        maximum: 600
        unit: "sec"
        leftIcon: "schedule"
    }

    ToggleSetting {
        settingKey: "scaleToConservationLimit"
        label: "Scale battery level to conservation limit"
        description: "While conservation mode is on, set the DMS charge limit to the value below so the battery shows 100% when full, and back to 100% when it is off. Overwrites the charge limit in DMS Battery settings; needs \"Scale battery level to charge limit\" enabled there."
        defaultValue: false
    }

    SliderSetting {
        settingKey: "conservationChargeLimit"
        label: "Conservation mode charge limit"
        description: "Where your laptop stops charging with conservation mode on (usually 60% or 80%, depends on the model)."
        defaultValue: 80
        minimum: 50
        maximum: 100
        unit: "%"
        leftIcon: "battery_android_shield"
    }
}
