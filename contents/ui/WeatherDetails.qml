pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view
    objectName: "weatherDetails"
    required property var popup
    readonly property var translations: popup.strings
    spacing: 14

    readonly property string updatedTime: view.popup.weather.updatedAt
        ? Qt.formatTime(new Date(view.popup.weather.updatedAt), "hh:mm") : ""

    DetailSummary {
        popup: view.popup
        symbol: view.popup.weather.temp === "--" ? "weather-none-available-symbolic"
            : view.popup.weather.codeToIcon(view.popup.weather.weatherCode)
        title: view.popup.weather.temp === "--" ? "—" : view.popup.weather.temp
        subtitle: view.popup.weather.description || view.translations.i18n("Current weather")
    }

    component Metric: Rectangle {
        id: metric
        required property string label
        required property string value
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.minimumWidth: 0
        implicitHeight: 62
        radius: 13
        color: view.popup.subtle
        Column {
            anchors.centerIn: parent
            width: parent.width - 12
            spacing: 3
            DetailCaption {
                color: view.popup.ink
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: metric.label
            }
            DetailCaption {
                color: view.popup.ink
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: metric.value || "—"
                opacity: 1
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
        }
    }
    RowLayout {
        visible: view.popup.weather.temp !== "--"
        Layout.fillWidth: true
        spacing: 7
        Metric {
            label: view.translations.i18n("Feels like")
            value: view.popup.weather.feelsLike ? view.popup.weather.feelsLike + "°" + view.popup.weather.tempUnit : ""
        }
        Metric {
            label: view.translations.i18n("Humidity")
            value: view.popup.weather.humidity ? view.popup.weather.humidity + "%" : ""
        }
        Metric {
            label: view.translations.i18n("Wind")
            value: view.popup.weather.wind ? view.translations.i18n("%1 km/h", view.popup.weather.wind) : ""
        }
    }
    DetailCaption {
        color: view.popup.ink
        objectName: "weatherUpdate"
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        visible: text.length > 0
        text: view.popup.weather.loading ? view.translations.i18n("Updating weather…")
            : view.popup.weather.hasError ? (view.updatedTime
                ? view.translations.i18n("Refresh failed. Showing data from %1.", view.updatedTime)
                : view.translations.i18n("Refresh failed. Try again."))
            : view.updatedTime ? view.translations.i18n("Updated %1", view.updatedTime)
            : ""
    }
}
