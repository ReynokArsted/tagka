import QtQuick
import QtQuick.Layouts

RowLayout 
{
    id: search_panel

    property var search
    property var parentWin: null
    property alias path: input.text
    property alias text: input.text
    property alias tagInput: input

    signal folderChanged(string path)

    Rectangle 
    {
        Layout.fillWidth: true
        Layout.preferredHeight: 40

        color: Theme.fieldBackground
        border.color: Theme.borderColor
        border.width: 1
        radius: 4

        Text 
        {
            visible: input.text.length === 0

            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            text: qsTr("Поле поиска")
            color: "#888"
            font.pixelSize: 16
        }

        TextInput 
        {
            id: input

            anchors.fill: parent
            anchors.margins: 8
            horizontalAlignment: Text.AlignLeft

            color: Theme.textColor
            font.pixelSize: 16
            clip: true

            onTextEdited:
            {
                if (search_panel.search)
                    search_panel.search.updateCandidates(text)
            }

            onActiveFocusChanged: 
            {
                if (activeFocus && search_panel.search && !search_panel.search.searching)
                    search_panel.search.updateCandidates(text)
            }

            onAccepted:
            {
                search_panel.folderChanged(text)
            }

            Keys.onPressed: function(event) 
            {
                if (event.key === Qt.Key_Tab) 
                {
                    event.accepted = true
                    if (search_panel.search.paths)
                    {
                        text = search_panel.search.paths.completePrefix(text)
                        search_panel.search.updateCandidates(text)
                    }
                } 
                else if (event.key === Qt.Key_Escape) 
                {
                    event.accepted = true
                    if (search_panel.search)
                        search_panel.search.clearCandidates()
                }
            }
        }
    }

    ThemedButton 
    {
        text: ".."
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40

        enabled: search_panel.search.paths.parentOf(input.text) !== ""
        opacity: enabled ? 1.0 : 0.5

        onClicked: 
        {
            const p = search_panel.search.paths.parentOf(input.text)
            if (p !== "")
            {
                input.text = p.endsWith("/") ? p : p + "/"
                search_panel.search.doRequest(p)
            }
        }
    }
    ThemedButton
    {
        text: "+"
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40

        readonly property bool validTagName: input.text.startsWith("#")
            && input.text.trim().length > 1
            && input.text.indexOf("#", 1) === -1
            && !/\s/.test(input.text.trim())

        enabled: validTagName && TagList.names.indexOf(input.text.trim()) === -1
        opacity: enabled ? 1.0 : 0.5

        onClicked: TagList.addTag(input.text.trim().slice(1))
    }

    ThemedButton 
    {
        visible: parentWin.tagSelectMode
        text: "V"
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40

        onClicked: 
        {
            parentWin.confirmTagging()
        }
    }

    ThemedButton 
    {
        visible: parentWin.tagSelectMode
        text: "X"
        Layout.preferredWidth: 40
        Layout.preferredHeight: 40

        onClicked: parentWin.cancelTagging()
    }
}
