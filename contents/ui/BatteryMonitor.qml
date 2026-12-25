import QtQuick
import org.kde.plasma.private.battery as Battery

Battery.BatteryControlModel {
    readonly property string chargeLabel: {
        switch (state) {
        case Battery.BatteryControlModel.Charging: return "charging"
        case Battery.BatteryControlModel.Discharging: return "discharging"
        case Battery.BatteryControlModel.FullyCharged: return "full"
        default: return "not charging"
        }
    }
    readonly property bool onBattery: hasInternalBatteries && !pluggedIn
}
