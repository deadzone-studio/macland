// Panel na dole pulpitu w trybie edycji: galeria widgetów do dodania, rozmiar zaznaczonego, „Gotowe”.
import QtQuick
import ".."

Item {
    id: root
    property var placed: []            // id widgetów, które już są na pulpicie
    property string selectedId: ""
    property string selectedSize: ""
    signal addRequested(string id)
    signal resizeRequested(string id, string size)
    signal doneRequested()

    readonly property var available: Registry.widgets.filter(w => Registry.available(w.id) && !placed.includes(w.id))
    readonly property var selected: Registry.byId(selectedId)

    property real maxWidth: 900          // szerokość ekranu minus marginesy (ustawia Desktop)
    implicitWidth: Math.min(row.implicitWidth + 24, maxWidth)
    implicitHeight: 104

    GlassPanel { anchors.fill: parent; radius: Theme.radius; fill: Theme.barFill }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        spacing: 12

        // galeria
        Flickable {
            id: gallery
            width: Math.min(contentWidth, root.maxWidth - 24 - side.width - 24)
            height: 84
            contentWidth: tiles.implicitWidth
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            visible: root.available.length > 0

            Row {
                id: tiles
                spacing: 4
                Repeater {
                    model: root.available
                    Item {
                        id: tile
                        required property var modelData
                        width: 96; height: 84
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.radiusSmall
                            color: Theme.glassFillStrong
                            opacity: tileMouse.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                        }
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 10
                            width: 26; height: 26
                            sourceSize: Qt.size(52, 52)
                            source: Registry.iconUrl(tile.modelData.id)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 42
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            // dłuższe nazwy („Teraz odtwarzane”) w dwóch liniach zamiast „Teraz odtwa…”
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            lineHeight: 0.95
                            text: tile.modelData.name
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.addRequested(tile.modelData.id)
                        }
                    }
                }
            }
        }

        Text {
            visible: root.available.length === 0
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.t("Wszystkie widgety są już na pulpicie", "All widgets are on the desktop")
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        Rectangle { width: 1; height: 52; anchors.verticalCenter: parent.verticalCenter; color: Theme.glassStroke }

        // rozmiar zaznaczonego + Gotowe
        Row {
            id: side
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 170)
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.selected ? root.selected.name : I18n.t("Kliknij widget, by zmienić rozmiar", "Click a widget to resize")
                color: root.selected ? Theme.text : Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: root.selected ? Font.DemiBold : Font.Normal
            }

            Repeater {
                model: root.selected ? root.selected.sizes : []
                Rectangle {
                    id: sz
                    required property string modelData
                    readonly property bool active: modelData === root.selectedSize
                    anchors.verticalCenter: parent.verticalCenter
                    width: szText.implicitWidth + 20; height: 26
                    radius: 13
                    color: active ? Theme.text : (szMouse.containsMouse ? Theme.glassFillStrong : "transparent")
                    border.width: active ? 0 : 1
                    border.color: Theme.glassStroke
                    Text {
                        id: szText
                        anchors.centerIn: parent
                        text: Registry.sizeName(sz.modelData)
                        color: sz.active ? "#000000" : Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    MouseArea {
                        id: szMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.resizeRequested(root.selectedId, sz.modelData)
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: doneText.implicitWidth + 28; height: 30
                radius: 15
                color: doneMouse.containsMouse ? Theme.text : Theme.glassFillStrong
                Text {
                    id: doneText
                    anchors.centerIn: parent
                    text: I18n.t("Gotowe", "Done")
                    color: doneMouse.containsMouse ? "#000000" : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }
                MouseArea { id: doneMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.doneRequested() }
            }
        }
    }
}
