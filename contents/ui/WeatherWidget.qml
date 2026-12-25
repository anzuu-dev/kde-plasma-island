// WeatherWidget.qml — Plasma Island for KDE Plasma 6
// Clean Kirigami symbolic icons with fallback, temperature unit formatting
import QtQuick
import "../config" as IslandConfig
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: root
    required property var config
    required property IslandMotion motion
    readonly property IslandConfig.Translations strings: IslandConfig.Translations { id: translations }

    readonly property bool   showWidget:     root.config.showWeatherWidget
    readonly property string tempUnit:       root.config.weatherTempUnit
    readonly property int    refreshMinutes: root.config.weatherRefreshInterval
    readonly property string location:       root.config.weatherLocation
    readonly property bool   isAutoLocation: location.trim() === ""
    property bool isLight: root.config.themeMode === "light"
    property color foreground: isLight ? "#18181b" : "white"
    readonly property bool   showTooltips:   root.config.showTooltips !== false
    property real uiScale: 1.0

    signal detailsRequested()
    property string description: ""
    property string humidity: ""
    property string wind: ""
    property string city: ""
    property string feelsC: ""
    property string feelsF: ""
    property double updatedAt: 0
    readonly property string feelsLike: tempUnit === "F" ? feelsF : feelsC

    onShowWidgetChanged: {
        if (showWidget) {
            refreshTimer.restart()
        } else {
            refreshTimer.stop()
            locationDebounce.stop()
            cancelRequest()
            root.loading = false
        }
    }
    onTempUnitChanged: {
        if (root._cachedTempC !== "" && root._cachedTempF !== "") {
            root.temp = (root.tempUnit === "F" ? root._cachedTempF : root._cachedTempC) + "°" + root.tempUnit
        }
    }
    onLocationChanged: {
        if (!initialized) return
        cancelRequest()
        root.temp = "--"
        root.description = ""
        root.humidity = ""
        root.wind = ""
        root.city = ""
        root.feelsC = ""
        root.feelsF = ""
        root.updatedAt = 0
        root.hasError = false
        root.loading = showWidget
        root._cachedTempC = ""
        root._cachedTempF = ""
        if (showWidget) locationDebounce.restart()
    }
    onRefreshMinutesChanged: {
        if (showWidget) refreshTimer.restart()
    }

    visible:        showWidget
    implicitWidth:  showWidget ? row.implicitWidth + Math.round(18 * uiScale) : 0
    implicitHeight: Math.round(34 * uiScale)

    property string temp:         "--"
    property string _cachedTempC: ""
    property string _cachedTempF: ""
    property string weatherCode:  "113"
    property bool   loading:      false
    property bool   hasError:     false
    property var    _activeXhr:   null

    function codeToIcon(code) {
        const c = parseInt(code)
        if (c === 113)                                  return "weather-clear-symbolic"
        if (c === 116)                                  return "weather-few-clouds-symbolic"
        if ([119, 122].includes(c))                     return "weather-overcast-symbolic"
        if ([143, 248, 260].includes(c))                return "weather-fog-symbolic"
        if ([176, 263, 266, 293, 296, 353].includes(c)) return "weather-showers-scattered-symbolic"
        if ([299, 302, 305, 308, 356, 359].includes(c)) return "weather-showers-symbolic"
        if ([200, 386, 389, 392, 395].includes(c))      return "weather-storm-symbolic"
        if (c >= 179 && c <= 395)                       return "weather-snow-symbolic"
        return "weather-clouds-symbolic"
    }

    function cancelRequest() {
        requestTimeout.stop()
        const xhr = root._activeXhr
        root._activeXhr = null
        if (xhr) xhr.abort()
    }

    property bool initialized: false
    Component.onCompleted: initialized = true
    Component.onDestruction: cancelRequest()

    function applyWeather(data) {
        const cc   = data.current_condition[0]
        if (![cc.temp_C, cc.temp_F, cc.weatherCode].every(value =>
                (typeof value === "string" || typeof value === "number")
                && String(value).trim() !== "" && Number.isFinite(Number(value)))) {
            throw new Error("Invalid weather data")
        }
        root._cachedTempC = String(cc.temp_C)
        root._cachedTempF = String(cc.temp_F)
        const t    = root.tempUnit === "F" ? root._cachedTempF : root._cachedTempC
        root.temp        = t + "°" + root.tempUnit
        root.weatherCode = cc.weatherCode
        root.description = cc.weatherDesc?.[0]?.value ?? ""
        root.city = data.nearest_area?.[0]?.areaName?.[0]?.value ?? ""
        root.humidity = String(cc.humidity ?? "")
        root.wind = String(cc.windspeedKmph ?? "")
        root.feelsC = String(cc.FeelsLikeC ?? "")
        root.feelsF = String(cc.FeelsLikeF ?? "")
        root.updatedAt = Date.now()
        root.hasError    = false
    }

    property var createRequest: () => new XMLHttpRequest()
    function fetchWeather() {
        if (!root.showWidget) return
        locationDebounce.stop()
        cancelRequest()

        root.loading  = true
        root.hasError = false
        const loc  = root.location.trim()
        const unit = root.tempUnit === "F" ? "u" : "m"
        // encodeURIComponent sanitizes location for HTTP query; empty loc uses wttr.in IP geolocation
        const url  = `https://wttr.in/${encodeURIComponent(loc)}?format=j1&${unit}`

        const xhr = root.createRequest()
        root._activeXhr = xhr
        requestTimeout.restart()

        xhr.onerror = function() {
            if (root._activeXhr !== xhr) return
            requestTimeout.stop()
            root._activeXhr = null
            root.loading = false
            root.hasError = true
        }
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root._activeXhr !== xhr) return
            requestTimeout.stop()
            root._activeXhr = null
            if (xhr.status === 200) {
                try {
                    root.applyWeather(JSON.parse(xhr.responseText))
                } catch(e) {
                    root.hasError = true
                }
            } else {
                root.hasError = true
            }
            root.loading = false
        }
        xhr.open("GET", url)
        xhr.send()
    }

    Timer {
        id: requestTimeout
        interval: 10000
        repeat:   false
        onTriggered: {
            if (root._activeXhr) {
                const xhr = root._activeXhr
                root._activeXhr = null
                xhr.abort()
                root.loading = false
                root.hasError = true
            }
        }
    }

    Timer {
        id: locationDebounce
        interval: 400
        repeat:   false
        onTriggered: if (root.showWidget) root.fetchWeather()
    }

    Timer {
        id: refreshTimer
        interval:         Math.max(1, parseInt(root.refreshMinutes) || 10) * 60000
        running:          root.showWidget
        repeat:           true
        triggeredOnStart: true
        onTriggered:      root.fetchWeather()
    }

    IslandFeedback {
        motion: root.motion
        hovered: weatherMouseArea.containsMouse
        pressed: weatherMouseArea.pressed
        ink: root.foreground
        height: Math.round(28 * root.uiScale)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(6 * root.uiScale)

        Kirigami.Icon {
            source:           root.codeToIcon(root.weatherCode)
            implicitWidth:    Math.round(16 * root.uiScale)
            implicitHeight:   Math.round(16 * root.uiScale)
            anchors.verticalCenter: parent.verticalCenter
            isMask:           true
            color:            root.foreground
            visible:          root.temp !== "--"
        }

        IslandLabel {
            text:             (root.loading && root.temp === "--") ? "⏳" : (root.hasError && root.temp === "--" ? translations.i18n("N/A") : root.temp)
            font.pixelSize:   Math.round(12 * root.uiScale)
            font.weight:      Font.DemiBold
            font.features:    { "tnum": 1 }
            anchors.verticalCenter: parent.verticalCenter
            color:            (root.hasError && root.temp === "--")
                              ? (root.isLight ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.4))
                              : root.foreground
        }
    }

    readonly property string locationLabel: root.isAutoLocation
                                          ? translations.i18n("Auto-detected via IP")
                                          : root.location.trim()

    MouseArea {
        id: weatherMouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked: {
            weatherTip.hideToolTip()
            root.detailsRequested()
        }

        PlasmaCore.ToolTipArea {
            id: weatherTip
            anchors.fill: parent
            visible:      root.showTooltips
            enabled:      root.showTooltips
            active:       root.showTooltips
            interactive:  false
            location:     Plasmoid.location ?? PlasmaCore.Types.Floating
            textFormat:   Text.PlainText
            mainText:     root.loading
                          ? translations.i18n("Fetching weather...")
                          : translations.i18n("Weather: %1", root.temp)
            subText:      root.loading
                          ? root.locationLabel
                          : (root.hasError
                             ? translations.i18n("%1 — Refresh failed, click for details", root.locationLabel)
                             : translations.i18n("%1 — Click for details", root.locationLabel))
        }
    }
}
