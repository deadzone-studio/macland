// Cienka ikona z settings/icons/<name>.svg
import QtQuick

Image {
    property string name
    property int size: 16
    source: name ? Qt.resolvedUrl("icons/" + name + ".svg") : ""
    sourceSize: Qt.size(size, size)
    width: size
    height: size
    smooth: true
}
