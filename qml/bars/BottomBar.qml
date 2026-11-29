import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Controls

import untitled 1.0

Rectangle 
{
    id: bottom_bar

    property string title_text: ""
    property real corner_radius: 0
    property Window move_target: null

    signal settingsClicked()
    signal helpClicked()

    height: 36
    color: Theme.backgroundColor
    radius: corner_radius
    clip: true

    RowLayout 
    {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        RowLayout 
        {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
                            
            ThemedButton 
            {
                text: "⚙"
                onClicked: bottom_bar.settingsClicked()
            }
            ThemedButton 
            {
                id: help_button

                text: "?"
                onClicked: bottom_bar.helpClicked()
            }
        }
    }
}
