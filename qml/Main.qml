import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Effects

import untitled 1.0
import untitled.files 1.0
import "./" as Example

ApplicationWindow 
{
    id: win

    width: 800        
    height: 450
    minimumWidth: 500
    minimumHeight: 190
    title: "tagka"
    color: "transparent"

    flags: Qt.Window
        | Qt.WindowTitleHint
        | Qt.WindowSystemMenuHint
        | Qt.WindowMinimizeButtonHint
        | Qt.WindowMaximizeButtonHint
        | Qt.FramelessWindowHint

    readonly property bool maximized: visibility === Window.Maximized
    property bool nativeFrame: false

    System { id: system }

    Component.onCompleted:
    {
        nativeFrame = system.enableNativeWindowFrame(win)
        show()
    }

    property string editingPath: ""
    property string editingName: ""
    property bool addTagHighlight: false

    property bool renameMode: false
    property bool settings_mode: false
    property bool help_mode: false
    property bool file_find_error_mode: false

    onSettings_modeChanged: 
    {
        if (settings_mode) 
        {
            settings_dialog.open()
        } 
        else if (settings_dialog.visible) 
        {
            settings_dialog.close()
        }
    }

    onHelp_modeChanged: 
    {
        if (help_mode) 
        {
            help_dialog.open()
        } 
        else if (help_dialog.visible) 
        {
            help_dialog.close()
        }
    }

    onFile_find_error_modeChanged: 
    {
        if (file_find_error_mode) 
        {
            file_find_error_dialog.open()
        } 
        else if (file_find_error_dialog.visible) 
        {
            file_find_error_dialog.close()
        }
    }
    
    function startRename(path, name) 
    {
        editingPath = path
        editingName = name
        renameMode = true
    }

    function commitRename(newName)
    {
        const path = editingPath
        const oldName = editingName
        const trimmed = newName.trim()

        renameMode = false
        editingPath = ""
        editingName = ""

        if (path === "" || trimmed === "" || trimmed === oldName)
            return

        const newPath = system.renameFile(path, trimmed)
        if (newPath === "")
        {
            showError(qsTr("Не удалось переименовать «%1» в «%2»").arg(oldName).arg(trimmed))
            return
        }

        search.files.renamePath(path, newPath)
        file_panel.selectOnly(newPath)
    }

    function showError(message)
    {
        file_find_error_dialog.message = message
        file_find_error_dialog.critical = false
        file_find_error_mode = true
    }

    function fileNameOf(path)
    {
        return path.substring(path.lastIndexOf("/") + 1)
    }

    function confirmDelete(text, action)
    {
        if (settings_dialog.showDeleteWarnings)
            confirm_dialog.ask(text, action)
        else
            action()
    }

    function requestDeleteTags(paths)
    {
        if (!paths || paths.length === 0)
            return

        const text = paths.length === 1
            ? qsTr("Удалить все метки у файла «%1»?").arg(fileNameOf(paths[0]))
            : qsTr("Удалить все метки у выбранных файлов (%1)?").arg(paths.length)

        confirmDelete(text, function()
        {
            if (!TagList.removeAllTags(paths))
                showError(qsTr("Не удалось удалить метки"))
            file_panel.clearSelection()
        })
    }

    function requestDelete(paths)
    {
        if (!paths || paths.length === 0)
            return

        const text = paths.length === 1
            ? qsTr("Переместить файл «%1» в корзину? Все его метки будут удалены").arg(fileNameOf(paths[0]))
            : qsTr("Переместить выбранные файлы (%1) в корзину? Все их метки будут удалены").arg(paths.length)

        confirmDelete(text, function()
        {
            const removed = system.moveToTrash(paths)

            if (removed.length > 0 && !TagList.removeAllTags(removed))
                showError(qsTr("Файлы удалены, но их метки удалить не удалось"))

            for (let i = 0; i < removed.length; i++)
                search.files.removePath(removed[i])
            file_panel.clearSelection()

            if (removed.length !== paths.length)
                showError(qsTr("Не удалось удалить %1 из %2 элементов")
                          .arg(paths.length - removed.length).arg(paths.length))
        })
    }

    function cancelRename() 
    {
        renameMode = false
        editingPath = ""
        editingName = ""
    }
    
    Item
    {
        id: content

        property int r: win.maximized ? 0 : 8
        property int frame: win.maximized ? 0 : 4
        property string tagText: tag_panel.tagInput.text

        anchors.fill: parent
        clip: true
        layer.enabled: true
        layer.smooth: true

        MouseArea
        {
            anchors.fill: parent
            onClicked: file_panel.clearSelection()
        }

        Rectangle 
        {
            anchors.fill: parent
            visible: content.frame > 0
            radius: content.r
            color: Qt.alpha(Theme.borderColor, 0.4)
        }

        Rectangle 
        {
            anchors.fill: parent
            anchors.margins: content.frame
            radius: content.r - content.frame
            color: Theme.backgroundColor
        }

        Item 
        {
            anchors.fill: parent

            Example.TopBar
            {
                id: top_bar

                width: parent.width
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: content.frame
                radius: 4
                color: Theme.fieldBackground
                border.color: Theme.borderColor
                border.width: 1

                corner_radius: content.r - content.frame
                title_text: win.title
                move_target: win
                maximized: win.maximized

                onMinimizeClicked: win.showMinimized()
                onMaximizeClicked: system.toggleWindowMaximized(win, win.nativeFrame)
                onCloseClicked: win.close() 
            }

            ColumnLayout 
            {
                anchors.margins: 10
                anchors.fill: parent
                anchors.topMargin: top_bar.height
                anchors.bottomMargin: bottom_bar.height

                Item
                {
                    id: panels

                    property real tagWidth: 320
                    readonly property int minTagWidth: 250
                    readonly property int minFileWidth: 160
                    readonly property int gap: 2
                    readonly property int fileRightMargin: 6
                    readonly property real maxTagWidth: Math.max(minTagWidth,
                        width - panelDivider.width - 2 * gap - minFileWidth - fileRightMargin)

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RequestProcessor
                    {
                        id: search
                        storage: Storage
                        onErrorOccurred: (message, critical) =>
                        {
                            file_find_error_dialog.message = message
                            file_find_error_dialog.critical = critical
                            win.file_find_error_mode = true
                        }
                    }

                    Binding
                    {
                        target: search.paths
                        property: "showHidden"
                        value: settings_dialog.showHiddenFiles
                    }

                    Connections
                    {
                        target: FileMonitor
                        function onFilePathChanged() { search.refreshPendingSearch() }
                        function onFileDeleted() { search.refreshPendingSearch() }
                    }

                    Connections
                    {
                        target: TagList
                        function onTagsAssigned() { search.refreshPendingSearch() }
                        function onRowsRemoved() { search.refreshPendingSearch() }
                    }

                    Connections
                    {
                        target: search.paths
                        function onShowHiddenChanged()
                        {
                            const input = tag_panel.tagInput.text
                            if (input.indexOf("#") === -1)
                                search.doRequest(input)
                        }
                    }

                    TagPanel 
                    {
                        id: tag_panel

                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                        width: Math.min(panels.tagWidth, panels.maxTagWidth)

                        search: search;
                        thingModel: TagList
                        dragOverlay: drag_overlay

                        addTagHighlight: win.addTagHighlight

                        onSettingsClicked: win.settings_mode = true
                        onHelpClicked: win.help_mode = true 
                        onTaggingConfirmed: file_panel.clearSelection() 
                    }

                    MouseArea
                    {
                        id: panelDivider

                        width: 10
                        anchors {
                            left: tag_panel.right
                            leftMargin: panels.gap
                            top: parent.top
                            bottom: parent.bottom
                            topMargin: 12
                            bottomMargin: 12
                        }
                        hoverEnabled: true

                        property real pressOffset: 0
                        property bool hoverHighlight: false
                        readonly property bool highlighted: pressed || hoverHighlight

                        onEntered: highlightDelay.restart()
                        onExited: {
                            highlightDelay.stop()
                            hoverHighlight = false
                        }

                        Timer
                        {
                            id: highlightDelay
                            interval: 400
                            onTriggered: panelDivider.hoverHighlight = panelDivider.containsMouse
                        }

                        onPressed: mouse => {
                            pressOffset = mapToItem(panels, mouse.x, mouse.y).x - tag_panel.width
                        }
                        onPositionChanged: mouse => {
                            if (pressed)
                            {
                                const width = mapToItem(panels, mouse.x, mouse.y).x - pressOffset
                                panels.tagWidth = Math.round(Math.max(panels.minTagWidth,
                                    Math.min(width, panels.maxTagWidth)))
                            }
                        }

                        Rectangle
                        {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: parent.height
                            width: panelDivider.highlighted ? 3 : 1
                            radius: width / 2
                            color: panelDivider.highlighted
                                ? Theme.accentColor : Theme.borderColor
                        }
                    }

                    FilePanel
                    {
                        id: file_panel

                        anchors {
                            left: panelDivider.right
                            leftMargin: panels.gap
                            right: parent.right
                            rightMargin: panels.fileRightMargin
                            top: panelDivider.top
                            bottom: panelDivider.bottom
                        }

                        tagModel: TagList

                        renameMode: win.renameMode
                        editingPath: win.editingPath
                        editingName: win.editingName

                        files: search.files
                        searching: search.searching
                        tagQuery: search.tags
                        onOpenFileRequested: (path) => system.openFile(path, win)
                        onOpenWithRequested: (path) => system.openWith(path, win)
                        
                        onFolderOpened: (path) =>
                        {
                            tag_panel.tagInput.text = path
                            search.doRequest(path)
                        }

                        onTagRequested: (paths, name) => tag_panel.startTagging(paths, name)
                        onRenameRequested: (path, name) => win.startRename(path, name)
                        onRenameCommitted: (newName) => win.commitRename(newName)
                        onRenameCancelled: win.cancelRename()
                        onDeleteTagsRequested: (paths) => win.requestDeleteTags(paths)
                        onDeleteRequested: (paths) => win.requestDelete(paths)
                    }
                }

                SettingsDialog 
                { 
                    id: settings_dialog; 
                    onClosed: win.settings_mode = false 
                }
                HelpDialog
                { 
                    id: help_dialog; 
                    onClosed: win.help_mode = false 
                }
                ErrorDialog
                { 
                    id: file_find_error_dialog; 
                    onClosed: win.file_find_error_mode = false 
                }
                ChooseCandidateDialog { id: choose_candidate_dialog }
                ConfirmDialog { id: confirm_dialog }
            }

            Example.BottomBar
            {
                id: bottom_bar

                width: parent.width
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: content.frame
 
                radius: 4
                color: Theme.fieldBackground
                border.color: Theme.borderColor
                border.width: 1

                corner_radius: content.r - content.frame
                move_target: win

                onSettingsClicked: win.settings_mode = true
                onHelpClicked: win.help_mode = true 
            }
        }
    }

    Item 
    {
        id: drag_overlay
        anchors.fill: parent
        z: 1000
    }

    readonly property int resizeMargin: maximized ? 0 : 6
    MouseArea {
        height: win.resizeMargin
        anchors { left: parent.left; right: parent.right; top: parent.top }
        cursorShape: Qt.SizeVerCursor
        onPressed: win.startSystemResize(Qt.TopEdge)
    }
    MouseArea {
        height: win.resizeMargin
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        cursorShape: Qt.SizeVerCursor
        onPressed: win.startSystemResize(Qt.BottomEdge)
    }
    MouseArea {
        width: win.resizeMargin
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        cursorShape: Qt.SizeHorCursor
        onPressed: win.startSystemResize(Qt.LeftEdge)
    }
    MouseArea {
        width: win.resizeMargin
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        cursorShape: Qt.SizeHorCursor
        onPressed: win.startSystemResize(Qt.RightEdge)
    }

    MouseArea {
        width: win.resizeMargin * 2
        height: win.resizeMargin * 2
        anchors { top: parent.top; left: parent.left }
        cursorShape: Qt.SizeFDiagCursor
        onPressed: win.startSystemResize(Qt.TopEdge | Qt.LeftEdge)
    }
    MouseArea {
        width: win.resizeMargin * 2
        height: win.resizeMargin * 2
        anchors { top: parent.top; right: parent.right }
        cursorShape: Qt.SizeBDiagCursor
        onPressed: win.startSystemResize(Qt.TopEdge | Qt.RightEdge)
    }
    MouseArea {
        width: win.resizeMargin * 2
        height: win.resizeMargin * 2
        anchors { bottom: parent.bottom; left: parent.left }
        cursorShape: Qt.SizeBDiagCursor
        onPressed: win.startSystemResize(Qt.BottomEdge | Qt.LeftEdge)
    }
    MouseArea {
        width: win.resizeMargin * 2
        height: win.resizeMargin * 2
        anchors { bottom: parent.bottom; right: parent.right }
        cursorShape: Qt.SizeFDiagCursor
        onPressed: win.startSystemResize(Qt.BottomEdge | Qt.RightEdge)
    }
}
