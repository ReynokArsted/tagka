import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import untitled 1.0

Rectangle 
{
    id: top_bar

    property string title_text: ""
    property real corner_radius: 0
    property Window move_target: null
    property bool maximized: false

    signal minimizeClicked()
    signal maximizeClicked()
    signal closeClicked()

    height: 36
    color: Theme.backgroundColor
    radius: corner_radius
    clip: true

    MouseArea 
    { 
        anchors.fill: parent; 
        onPressed: if (top_bar.move_target) top_bar.move_target.startSystemMove() 
    }

    RowLayout 
    {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        Text 
        { 
            text: top_bar.title_text 
            color: Theme.textColor 
        }

        Item { Layout.fillWidth: true }

        ThemedButton 
        { 
            text: "—"
            showBorder: false
            showBackground: !Theme.isDarkMode
            onClicked: top_bar.minimizeClicked()
        }
        ThemedButton
        {
            id: maximizeButton
            Layout.preferredWidth: 36
            showBorder: false
            showBackground: !Theme.isDarkMode
            Accessible.role: Accessible.Button
            Accessible.onPressAction: top_bar.maximizeClicked()
            onClicked: top_bar.maximizeClicked()

            Rectangle
            {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 2
                anchors.verticalCenterOffset: -2
                width: 9
                height: 9
                visible: top_bar.maximized
                color: "transparent"
                border.color: Theme.textColor
            }

            Rectangle
            {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: top_bar.maximized ? -1 : 0
                anchors.verticalCenterOffset: top_bar.maximized ? 1 : 0
                width: top_bar.maximized ? 9 : 10
                height: width
                color: Theme.isDarkMode ? (top_bar.maximized ? top_bar.color : "transparent")
                    : maximizeButton.backgroundColor
                border.color: Theme.textColor
            }
        }
        ThemedButton
        { 
            text: "x"
            showBorder: false
            showBackground: !Theme.isDarkMode
            onClicked: top_bar.closeClicked() 
        }
    }
}
