// Widget kalendarza (id: calendar, small): miesiąc, dziś w kółku, strzałki zmieniają miesiąc, klik w nazwę wraca do dziś.
// Pierwszy dzień tygodnia z I18n.locale (pl poniedziałek, en niedziela).
import Quickshell
import QtQuick
import ".."

WidgetCard {
    id: root
    padding: 10

    SystemClock { id: clock; precision: SystemClock.Hours }   // o północy przesunie „dziś”
    readonly property date today: clock.date
    property int offset: 0                                     // miesiące od bieżącego
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)

    function step(n) { offset += n }

    // 42 komórki: dni poprzedniego miesiąca, bieżącego, następnego
    readonly property var cells: {
        const fdw = I18n.locale.firstDayOfWeek                          // 0 = niedziela
        const y = shown.getFullYear(), m = shown.getMonth()
        const lead = (new Date(y, m, 1).getDay() - fdw + 7) % 7
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(y, m, 1 - lead + i)
            out.push({ day: d.getDate(), inMonth: d.getMonth() === m,
                       isToday: d.toDateString() === today.toDateString() })
        }
        return out
    }

    Column {
        anchors { fill: parent; topMargin: -1 }
        spacing: 3

        // nagłówek: MIESIĄC ROK + strzałki
        Item {
            width: parent.width
            height: 18
            Text {
                id: title
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - arrows.width - 4
                elide: Text.ElideRight
                text: I18n.locale.standaloneMonthName(root.shown.getMonth(), Locale.LongFormat).toUpperCase()
                      + " " + root.shown.getFullYear()
                color: root.offset === 0 ? Theme.text : Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                font.letterSpacing: 0.4
                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.offset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.offset = 0
                }
            }
            Row {
                id: arrows
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: [-1, 1]
                    Item {
                        required property int modelData
                        width: 18; height: 18
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusSmall
                            color: arrowMouse.containsMouse ? Theme.glassFillStrong : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                        }
                        Image {
                            anchors.centerIn: parent
                            source: Qt.resolvedUrl("../assets/icons/chevron-up.svg")
                            sourceSize: Qt.size(12, 12)
                            rotation: modelData < 0 ? -90 : 90
                        }
                        MouseArea {
                            id: arrowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.step(modelData)
                        }
                    }
                }
            }
        }

        // inicjały dni tygodnia
        Row {
            Repeater {
                model: 7
                Text {
                    required property int index
                    width: root.contentWidth / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.locale.dayName((I18n.locale.firstDayOfWeek + index) % 7, Locale.NarrowFormat).toUpperCase()
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.DemiBold
                }
            }
        }

        // siatka dni
        Grid {
            columns: 7
            Repeater {
                model: root.cells
                Item {
                    required property var modelData
                    width: root.contentWidth / 7
                    height: 17
                    Rectangle {
                        anchors.centerIn: parent
                        width: 17; height: 17; radius: 8.5
                        visible: modelData.isToday
                        color: Theme.text
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.day
                        color: modelData.isToday ? Theme.textOnLight : (modelData.inMonth ? Theme.text : Theme.textFaint)
                        font.family: Theme.mono
                        font.pixelSize: Theme.fontSizeSmall - 1
                        font.weight: modelData.isToday ? Font.Bold : Font.Normal
                    }
                }
            }
        }
    }

    // kółko myszy przewija miesiące
    WheelHandler {
        onWheel: e => root.step(e.angleDelta.y > 0 ? -1 : 1)
    }
}
