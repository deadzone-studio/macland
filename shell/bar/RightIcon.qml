// Cienka monochromatyczna ikona z shell/assets/icons/<name>.svg
import QtQuick
import ".."

Image {
    property string name
    property int size: 16
    source: name ? Qt.resolvedUrl("../assets/icons/" + name + ".svg") : ""
    sourceSize: Qt.size(size, size)
    width: size
    height: size
    smooth: true
}
