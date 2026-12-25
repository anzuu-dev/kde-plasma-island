pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

ColumnLayout {
    id: view
    objectName: "calendarDetails"
    required property var popup
    property var locale: Qt.locale()
    // Keep the grid unchanged on second and minute ticks within the same day.
    readonly property double dayStamp: {
        const now = popup.clock.now
        return new Date(now.getFullYear(), now.getMonth(), now.getDate(), 12).getTime()
    }
    readonly property date today: new Date(dayStamp)
    readonly property string heading: selected.toLocaleDateString(locale, Locale.LongFormat)
    property var selection: null
    readonly property date selected: selection ?? today
    readonly property int year: selected.getFullYear()
    readonly property int month: selected.getMonth()
    readonly property int firstDay: locale.firstDayOfWeek % 7
    readonly property int offset: (new Date(year, month, 1).getDay() - firstDay + 7) % 7
    readonly property color ink: popup.ink
    readonly property color accent: popup.accent
    spacing: 10
    activeFocusOnTab: true
    Accessible.role: Accessible.Table
    Accessible.name: heading

    // Calendar arithmetic uses local noon to avoid DST changes near midnight.
    function dayAt(index) { return new Date(year, month, 1 - offset + index, 12) }
    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }
    function pick(date) {
        selection = sameDay(date, today) ? null : date
        forceActiveFocus()
    }
    function moveMonth(delta) {
        const last = new Date(year, month + delta + 1, 0, 12).getDate()
        pick(new Date(year, month + delta, Math.min(last, selected.getDate()), 12))
    }
    function moveDay(delta) { pick(new Date(year, month, selected.getDate() + delta, 12)) }
    Keys.onLeftPressed: moveDay(-1)
    Keys.onRightPressed: moveDay(1)
    Keys.onUpPressed: moveDay(-7)
    Keys.onDownPressed: moveDay(7)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageUp) moveMonth(-1)
        else if (event.key === Qt.Key_PageDown) moveMonth(1)
        else if (event.key === Qt.Key_Home) pick(today)
        else return
        event.accepted = true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        DetailCaption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            color: view.ink
            opacity: 1
            font.pixelSize: 18
            font.weight: Font.DemiBold
            text: view.selected.toLocaleDateString(view.locale, "MMMM yyyy")
        }
        DetailAction {
            popup: view.popup
            small: true
            label: view.popup.strings.i18n("Previous month")
            symbol: "go-previous-symbolic"
            onClicked: view.moveMonth(-1)
        }
        Controls.Button {
            id: todayButton
            objectName: "todayButton"
            text: view.popup.strings.i18n("Today")
            implicitHeight: 30
            horizontalPadding: 11
            contentItem: DetailCaption {
                text: todayButton.text
                color: view.ink
                font.weight: Font.DemiBold
                opacity: 1
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                radius: height / 2
                color: todayButton.hovered ? Qt.tint(view.popup.subtle, "#22888888") : view.popup.subtle
                border.width: todayButton.visualFocus ? 2 : 0
                border.color: view.ink
            }
            onClicked: view.pick(view.today)
        }
        DetailAction {
            popup: view.popup
            small: true
            label: view.popup.strings.i18n("Next month")
            symbol: "go-next-symbolic"
            onClicked: view.moveMonth(1)
        }
    }

    Grid {
        id: grid
        Layout.fillWidth: true
        columns: 7
        rowSpacing: 2
        Repeater {
            model: 7
            DetailCaption {
                required property int index
                width: grid.width / 7
                height: 22
                color: view.ink
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: view.locale.standaloneDayName((view.firstDay + index) % 7, Locale.ShortFormat)
            }
        }
        Repeater {
            model: 42
            Item {
                id: cell
                required property int index
                readonly property date date: view.dayAt(index)
                readonly property bool current: view.sameDay(date, view.today)
                readonly property bool chosen: view.sameDay(date, view.selected)
                width: grid.width / 7
                height: 33
                Accessible.role: Accessible.Button
                Accessible.name: date.toLocaleDateString(view.locale, Locale.LongFormat)
                Accessible.selected: chosen
                Accessible.onPressAction: view.pick(date)
                Rectangle {
                    anchors.centerIn: parent
                    width: 33
                    height: width
                    radius: width / 2
                    color: cell.chosen ? Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.32)
                        : hover.hovered && view.popup.motion.hoverEffects ? view.popup.subtle : "transparent"
                    border.width: cell.current ? 2 : cell.chosen ? 1 : 0
                    border.color: cell.current ? view.accent : view.ink
                }
                DetailCaption {
                    anchors.centerIn: parent
                    color: view.ink
                    opacity: cell.date.getMonth() === view.month ? 1 : 0.42
                    font.pixelSize: 13
                    font.weight: cell.current || cell.chosen ? Font.Bold : Font.Normal
                    text: cell.date.toLocaleDateString(view.locale, "d")
                }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: view.pick(cell.date) }
            }
        }
    }
}
