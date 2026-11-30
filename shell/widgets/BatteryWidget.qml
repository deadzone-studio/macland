// Baterie (small/medium): pierścienie z % dla urządzeń z UPower (komputer, myszka, klawiatura, słuchawki, pad...).
// small = do 4 urządzeń w kratce 2x2, medium = do 4 w rzędzie z podpisem jak w ref 04. Brak urządzeń = opis, co zrobić.
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import ".."

WidgetCard {
    id: root
    size: "medium"
    // small jak w macOS: same pierścienie, bez nagłówka
    title: compact && devices.length > 0 ? "" : I18n.t("Baterie", "Batteries")
    status: devices.length > 0 ? "ok" : "empty"
    message: compact ? I18n.t("Brak urządzeń z baterią", "No battery devices")
        : I18n.t("Brak urządzeń z baterią. Myszka, klawiatura albo słuchawki Bluetooth pojawią się tu po połączeniu.",
                 "No battery devices. A Bluetooth mouse, keyboard or headphones will show up here once connected.")

    // urządzenia z baterią; zasilacz i zbiorczy DisplayDevice pomijamy
    readonly property var devices: UPower.devices.values.filter(d =>
        d.ready && d.isPresent !== false
        && d.type !== UPowerDeviceType.LinePower && d.type !== UPowerDeviceType.Unknown
        && d !== UPower.displayDevice).slice(0, 4)

    function pct(d) { const p = d.percentage; return p > 1 ? p / 100 : p }
    function charging(d) { return d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged }
    function iconFor(d) {
        switch (d.type) {
        case UPowerDeviceType.Battery: return "computer-laptop-symbolic";
        case UPowerDeviceType.Mouse: return "input-mouse-symbolic";
        case UPowerDeviceType.Keyboard: return "input-keyboard-symbolic";
        case UPowerDeviceType.Headset:
        case UPowerDeviceType.Headphones: return "audio-headphones-symbolic";
        case UPowerDeviceType.Speakers:
        case UPowerDeviceType.OtherAudio: return "audio-speakers-symbolic";
        case UPowerDeviceType.GamingInput: return "input-gaming-symbolic";
        case UPowerDeviceType.Phone: return "phone-symbolic";
        case UPowerDeviceType.Tablet: return "computer-tablet-symbolic";
        case UPowerDeviceType.Pen: return "input-tablet-symbolic";
        case UPowerDeviceType.Ups: return "uninterruptible-power-supply-symbolic";
        default: return "battery-symbolic";
        }
    }
    function nameFor(d) {
        if (d.model) return d.model;
        switch (d.type) {
        case UPowerDeviceType.Battery: return I18n.t("Komputer", "Computer");
        case UPowerDeviceType.Mouse: return I18n.t("Myszka", "Mouse");
        case UPowerDeviceType.Keyboard: return I18n.t("Klawiatura", "Keyboard");
        case UPowerDeviceType.Headset:
        case UPowerDeviceType.Headphones: return I18n.t("Słuchawki", "Headphones");
        case UPowerDeviceType.GamingInput: return I18n.t("Pad", "Controller");
        default: return I18n.t("Urządzenie", "Device");
        }
    }




    Grid {
        anchors.centerIn: parent
        columns: root.size === "small" ? 2 : 4
        columnSpacing: root.size === "small" ? 14 : 18
        rowSpacing: 8

        Repeater {
            model: root.devices
            BatteryRing {
                required property var modelData
                device: modelData
                value: root.pct(modelData)
                charging: root.charging(modelData)
                icon: root.iconFor(modelData)
                label: root.nameFor(modelData)
                compact: root.size === "small"
            }
        }
    }
}
