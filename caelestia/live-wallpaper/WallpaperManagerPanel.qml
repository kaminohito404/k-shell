/*
 * Caelestia Wallpaper Manager Panel
 * A comprehensive wallpaper management UI integrated into the shell
 * 
 * Place at: ~/.config/quickshell/caelestia/components/wallpaper/WallpaperManagerPanel.qml
 * Access via: Shell IPC or keybind
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.images
import qs.services
import qs.utils

// Main Panel Component
Item {
    id: root
    property bool visible: false
    property int width: 900
    property int height: 650
    
    // Internal state
    property var _wallpapers: []
    property var _liveWallpapers: []
    property string _selectedCategory: "all"
    property string _searchText: ""
    property var _selectedWallpaper: null
    property bool _loading: false
    
    // Categories
    property var _categories: [
        { id: "all", name: "All", icon: "photo_library" },
        { id: "favorites", name: "Favorites", icon: "favorite" },
        { id: "live", name: "Live", icon: "live_tv" },
        { id: "video", name: "Videos", icon: "videocam" },
        { id: "image", name: "Images", icon: "image" },
        { id: "recent", name: "Recent", icon: "history" }
    ]

    function show() {
        root.visible = true
        _loadWallpapers()
    }
    
    function hide() {
        root.visible = false
    }
    
    function toggle() {
        if (root.visible) hide()
        else show()
    }

    // Load wallpapers from directories
    function _loadWallpapers() {
        _loading = true
        
        // Use shell command to get wallpaper list
        var result = Shell.exec("cwl scan --json 2>/dev/null || echo '[]'")
        try {
            _liveWallpapers = JSON.parse(result.stdout || "[]")
        } catch (e) {
            _liveWallpapers = []
        }
        
        // Also get static wallpapers from Pictures/Wallpapers
        var staticResult = Shell.exec("find ~/Pictures/Wallpapers -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) 2>/dev/null | head -100")
        var staticFiles = (staticResult.stdout || "").trim().split("\n").filter(f => f.length > 0)
        
        var allWalls = []
        
        // Add static wallpapers
        for (var i = 0; i < staticFiles.length; i++) {
            var path = staticFiles[i]
            var name = path.split("/").pop()
            allWalls.push({
                path: path,
                name: name,
                type: "image",
                category: "static",
                favorite: _isFavorite(path),
                thumbnail: path,
                size: _getFileSize(path)
            })
        }
        
        // Add live wallpapers
        for (var i = 0; i < _liveWallpapers.length; i++) {
            var lw = _liveWallpapers[i]
            allWalls.push({
                path: lw.path,
                name: lw.name,
                type: lw.type,
                category: "live",
                favorite: _isFavorite(lw.path),
                thumbnail: lw.thumbnail || "",
                duration: lw.duration || 0,
                size: _getFileSize(lw.path)
            })
        }
        
        _wallpapers = allWalls
        _loading = false
        wallpaperGrid.model = _getFilteredWallpapers()
    }
    
    function _getFilteredWallpapers() {
        var filtered = _wallpapers
        
        // Category filter
        if (_selectedCategory !== "all") {
            if (_selectedCategory === "favorites") {
                filtered = filtered.filter(w => w.favorite)
            } else if (_selectedCategory === "live") {
                filtered = filtered.filter(w => w.category === "live")
            } else if (_selectedCategory === "video") {
                filtered = filtered.filter(w => w.type === "video")
            } else if (_selectedCategory === "image") {
                filtered = filtered.filter(w => w.type === "image" || w.type === "gif")
            } else if (_selectedCategory === "recent") {
                // Sort by most recently used (would need tracking)
                filtered = filtered.slice(0, 20)
            }
        }
        
        // Search filter
        if (_searchText.length > 0) {
            var search = _searchText.toLowerCase()
            filtered = filtered.filter(w => w.name.toLowerCase().includes(search))
        }
        
        return filtered
    }
    
    function _isFavorite(path) {
        // Check favorites file
        var favFile = "~/.config/caelestia/wallpaper-favorites.json"
        try {
            var result = Shell.exec("cat " + favFile + " 2>/dev/null || echo '[]'")
            var favs = JSON.parse(result.stdout || "[]")
            return favs.includes(path)
        } catch (e) {
            return false
        }
    }
    
    function _toggleFavorite(wallpaper) {
        var favFile = "~/.config/caelestia/wallpaper-favorites.json"
        var favs = []
        try {
            var result = Shell.exec("cat " + favFile + " 2>/dev/null || echo '[]'")
            favs = JSON.parse(result.stdout || "[]")
        } catch (e) {}
        
        var idx = favs.indexOf(wallpaper.path)
        if (idx >= 0) {
            favs.splice(idx, 1)
        } else {
            favs.push(wallpaper.path)
        }
        
        Shell.exec("echo '" + JSON.stringify(favs) + "' > " + favFile)
        _loadWallpapers() // Refresh
    }
    
    function _getFileSize(path) {
        var result = Shell.exec("stat -c%s '" + path + "' 2>/dev/null || echo 0")
        var bytes = parseInt(result.stdout || "0")
        if (bytes > 1024*1024*1024) return (bytes/1024/1024/1024).toFixed(1) + " GB"
        if (bytes > 1024*1024) return (bytes/1024/1024).toFixed(1) + " MB"
        if (bytes > 1024) return (bytes/1024).toFixed(1) + " KB"
        return bytes + " B"
    }
    
    function _setWallpaper(wallpaper) {
        if (wallpaper.category === "live" || wallpaper.type === "video" || wallpaper.type === "gif") {
            // Use live wallpaper daemon
            Shell.exec("cwl set '" + wallpaper.path + "'")
        } else {
            // Use caelestia's built-in wallpaper setter
            Shell.exec("caelestia wallpaper set '" + wallpaper.path + "'")
        }
        
        // Show notification
        Shell.notify("Wallpaper set", wallpaper.name)
    }
    
    function _addToPlaylist(wallpaper) {
        Shell.exec("cwl add '" + wallpaper.path + "'")
        Shell.notify("Added to playlist", wallpaper.name)
    }
    
    function _removeWallpaper(wallpaper) {
        // Just remove from our list (not delete file)
        var idx = _wallpapers.indexOf(wallpaper)
        if (idx >= 0) {
            _wallpapers.splice(idx, 1)
            wallpaperGrid.model = _getFilteredWallpapers()
        }
    }
    
    function _openInFileManager(wallpaper) {
        Shell.exec("dolphin --select '" + wallpaper.path + "'")
    }
    
    function _copyPath(wallpaper) {
        Shell.exec("echo -n '" + wallpaper.path + "' | wl-copy")
        Shell.notify("Path copied", wallpaper.path)
    }

    // Main UI
    visibility: root.visible ? Item.Visible : Item.Hidden
    
    // Background overlay
    Rectangle {
        anchors.fill: parent
        color: "#00000080"
        opacity: root.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        
        MouseArea {
            anchors.fill: parent
            onClicked: root.hide()
        }
    }
    
    // Panel window
    StyledWindow {
        id: panelWindow
        width: root.width
        height: root.height
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        
        visible: root.visible
        
        // Entrance animation
        scale: root.visible ? 1 : 0.95
        opacity: root.visible ? 1 : 0
        Behavior on scale { SpringAnimation { spring: 2, damping: 0.8 } }
        Behavior on opacity { NumberAnimation { duration: 150 } }
        
        Column {
            anchors.fill: parent
            spacing: 0
            
            // Header
            StyledRect {
                width: parent.width
                height: 64
                color: Colours.palette.m3surfaceContainer
                radius: Tokens.rounding.large
                
                Row {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.large
                    spacing: Tokens.spacing.medium
                    
                    // Title
                    Column {
                        spacing: 2
                        StyledText {
                            text: "Wallpaper Manager"
                            font: Tokens.font.body.builders.large.size(22 * 2).weight(Font.Bold).build()
                            color: Colours.palette.m3onSurface
                        }
                        StyledText {
                            text: _wallpapers.length + " wallpapers • " + _getFilteredWallpapers().length + " shown"
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }
                    
                    // Search
                    StyledTextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Search wallpapers..."
                        text: _searchText
                        onTextChanged: {
                            _searchText = text
                            wallpaperGrid.model = _getFilteredWallpapers()
                        }
                        clearButtonEnabled: true
                        leadingIcon: "search"
                        maxWidth: 300
                    }
                    
                    // Category tabs
                    Row {
                        spacing: 4
                        Repeater {
                            model: _categories
                            delegate: StyledButton {
                                text: modelData.name
                                leadingIcon: modelData.icon
                                checkable: true
                                checked: _selectedCategory === modelData.id
                                onClicked: {
                                    _selectedCategory = modelData.id
                                    wallpaperGrid.model = _getFilteredWallpapers()
                                }
                                font: Tokens.font.body.medium
                            }
                        }
                    }
                    
                    // Actions
                    Row {
                        spacing: 8
                        
                        StyledButton {
                            text: "Add Folder"
                            leadingIcon: "folder_open"
                            onClicked: _addFolder()
                        }
                        
                        StyledButton {
                            text: "Refresh"
                            leadingIcon: "refresh"
                            onClicked: _loadWallpapers()
                        }
                        
                        StyledButton {
                            text: "Close"
                            leadingIcon: "close"
                            onClicked: root.hide()
                        }
                    }
                }
            }
            
            // Content area
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "transparent"
                
                // Loading indicator
                Loader {
                    anchors.centerIn: parent
                    active: _loading
                    sourceComponent: Column {
                        spacing: Tokens.spacing.medium
                        CircularProgress { indeterminate: true }
                        StyledText { text: "Loading wallpapers..."; color: Colours.palette.m3onSurfaceVariant }
                    }
                }
                
                // Wallpaper grid
                Flickable {
                    id: scrollArea
                    anchors.fill: parent
                    contentHeight: wallpaperGrid.height + Tokens.padding.large
                    clip: true
                    
                    ScrollBar.vertical: ScrollBar { }
                    
                    GridView {
                        id: wallpaperGrid
                        width: parent.width - Tokens.padding.large * 2
                        x: Tokens.padding.large
                        y: Tokens.padding.large
                        cellWidth: 220
                        cellHeight: 280
                        spacing: Tokens.spacing.medium
                        model: _getFilteredWallpapers()
                        
                        delegate: WallpaperCard {
                            wallpaper: modelData
                            onSetClicked: _setWallpaper(wallpaper)
                            onFavoriteClicked: _toggleFavorite(wallpaper)
                            onAddToPlaylistClicked: _addToPlaylist(wallpaper)
                            onRemoveClicked: _removeWallpaper(wallpaper)
                            onOpenFolderClicked: _openInFileManager(wallpaper)
                            onCopyPathClicked: _copyPath(wallpaper)
                            onPreviewClicked: _previewWallpaper(wallpaper)
                        }
                    }
                }
                
                // Empty state
                Item {
                    anchors.centerIn: parent
                    visible: !_loading && _getFilteredWallpapers().length === 0
                    
                    Column {
                        spacing: Tokens.spacing.medium
                        MaterialIcon {
                            text: "photo_library_off"
                            color: Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.builders.extraLarge.scale(6).build()
                        }
                        StyledText {
                            text: _searchText ? "No wallpapers match '" + _searchText + "'" : "No wallpapers found"
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.large
                        }
                        StyledButton {
                            text: _searchText ? "Clear search" : "Add wallpaper folder"
                            leadingIcon: _searchText ? "clear" : "folder_open"
                            onClicked: _searchText ? (() => { searchField.text = "" }) : _addFolder
                        }
                    }
                }
            }
        }
    }
    
    function _addFolder() {
        // Open file dialog to select folder
        Shell.exec("zenity --file-selection --directory --title='Select Wallpaper Folder' 2>/dev/null | xargs -I {} ln -sf {} ~/Pictures/Wallpapers/ 2>/dev/null; cwl scan")
        _loadWallpapers()
    }
    
    function _previewWallpaper(wallpaper) {
        _selectedWallpaper = wallpaper
        previewDialog.open()
    }
    
    // Preview Dialog
    Dialog {
        id: previewDialog
        width: Math.min(800, parent.width * 0.9)
        height: Math.min(600, parent.height * 0.9)
        standardButtons: Dialog.Close
        onAccepted: previewDialog.close()
        
        Column {
            anchors.fill: parent
            spacing: 0
            
            // Preview area
            Rectangle {
                width: parent.width
                Layout.fillHeight: true
                color: "black"
                radius: Tokens.rounding.medium
                
                Loader {
                    id: previewLoader
                    anchors.fill: parent
                    anchors.margins: 2
                    sourceComponent: _getPreviewComponent(_selectedWallpaper)
                }
            }
            
            // Info bar
            StyledRect {
                width: parent.width
                height: 80
                color: Colours.palette.m3surfaceContainer
                radius: Tokens.rounding.medium
                anchors.margins: Tokens.padding.small
                
                Row {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.medium
                    
                    Column {
                        Layout.fillWidth: true
                        spacing: 4
                        StyledText {
                            text: _selectedWallpaper?.name || ""
                            font: Tokens.font.body.builders.large.size(18 * 2).weight(Font.Bold).build()
                            color: Colours.palette.m3onSurface
                        }
                        StyledText {
                            text: _selectedWallpaper?.path || ""
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }
                    
                    Row {
                        spacing: 8
                        StyledButton {
                            text: "Set as Wallpaper"
                            leadingIcon: "wallpaper"
                            onClicked: {
                                _setWallpaper(_selectedWallpaper)
                                previewDialog.close()
                            }
                        }
                        StyledButton {
                            text: _selectedWallpaper?.category === "live" ? "Add to Playlist" : "Add to Live"
                            leadingIcon: "playlist_add"
                            onClicked: {
                                _addToPlaylist(_selectedWallpaper)
                            }
                        }
                    }
                }
            }
        }
    }
    
    function _getPreviewComponent(wallpaper) {
        if (!wallpaper) return null
        
        if (wallpaper.type === "video" || wallpaper.type === "gif") {
            return VideoPreview { source: wallpaper.path }
        } else {
            return ImagePreview { source: wallpaper.path }
        }
    }
}


// Wallpaper Card Delegate
Component {
    id: WallpaperCard
    
    property var wallpaper: null
    signal setClicked(var wallpaper)
    signal favoriteClicked(var wallpaper)
    signal addToPlaylistClicked(var wallpaper)
    signal removeClicked(var wallpaper)
    signal openFolderClicked(var wallpaper)
    signal copyPathClicked(var wallpaper)
    signal previewClicked(var wallpaper)
    
    StyledRect {
        width: 220
        height: 280
        color: Colours.palette.m3surfaceContainer
        radius: Tokens.rounding.large
        border.color: Colours.palette.m3outlineVariant
        border.width: 1
        
        Column {
            anchors.fill: parent
            spacing: 0
            
            // Thumbnail
            StackLayout {
                width: parent.width
                height: 160
                
                // Thumbnail image/video preview
                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    sourceComponent: _getThumbnailComponent(wallpaper)
                }
                
                // Type badge
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    anchors.margins: Tokens.padding.small
                    
                    Row {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        spacing: 4
                        
                        // Live badge
                        StyledRect {
                            visible: wallpaper.category === "live"
                            height: 24
                            radius: Tokens.rounding.full
                            color: Colours.palette.m3primaryContainer
                            padding: Tokens.padding.small
                            
                            Row {
                                spacing: 4
                                MaterialIcon { text: "live_tv"; size: 12; color: Colours.palette.m3onPrimaryContainer }
                                StyledText { text: "LIVE"; font: Tokens.font.label.small; color: Colours.palette.m3onPrimaryContainer }
                            }
                        }
                        
                        // Video badge
                        StyledRect {
                            visible: wallpaper.type === "video" && wallpaper.category !== "live"
                            height: 24
                            radius: Tokens.rounding.full
                            color: Colours.palette.m3secondaryContainer
                            padding: Tokens.padding.small
                            
                            Row {
                                spacing: 4
                                MaterialIcon { text: "videocam"; size: 12; color: Colours.palette.m3onSecondaryContainer }
                                StyledText { text: "VIDEO"; font: Tokens.font.label.small; color: Colours.palette.m3onSecondaryContainer }
                            }
                        }
                        
                        // GIF badge
                        StyledRect {
                            visible: wallpaper.type === "gif"
                            height: 24
                            radius: Tokens.rounding.full
                            color: Colours.palette.m3tertiaryContainer
                            padding: Tokens.padding.small
                            
                            Row {
                                spacing: 4
                                MaterialIcon { text: "animation"; size: 12; color: Colours.palette.m3onTertiaryContainer }
                                StyledText { text: "GIF"; font: Tokens.font.label.small; color: Colours.palette.m3onTertiaryContainer }
                            }
                        }
                    }
                }
                
                // Favorite button overlay
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    anchors.margins: Tokens.padding.small
                    
                    StyledButton {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        width: 36
                        height: 36
                        radius: Tokens.rounding.full
                        background: Colours.palette.m3surfaceContainer
                        checked: wallpaper.favorite
                        leadingIcon: wallpaper.favorite ? "favorite" : "favorite_border"
                        iconColor: wallpaper.favorite ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                        onClicked: favoriteClicked(wallpaper)
                    }
                }
            }
            
            // Info
            Column {
                width: parent.width
                spacing: 4
                anchors.margins: Tokens.padding.medium
                
                StyledText {
                    text: wallpaper.name
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurface
                    elide: Text.ElideRight
                    width: parent.width
                }
                
                Row {
                    spacing: Tokens.spacing.small
                    StyledText {
                        text: wallpaper.size
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                    StyledText {
                        visible: wallpaper.duration > 0
                        text: _formatDuration(wallpaper.duration)
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }
            
            // Actions
            Row {
                width: parent.width
                height: 48
                spacing: 4
                anchors.margins: Tokens.padding.small
                
                StyledButton {
                    Layout.fillWidth: true
                    text: "Set"
                    leadingIcon: "wallpaper"
                    onClicked: setClicked(wallpaper)
                }
                
                StyledButton {
                    Layout.fillWidth: true
                    text: wallpaper.category === "live" ? "Playlist" : "Add Live"
                    leadingIcon: "playlist_add"
                    onClicked: addToPlaylistClicked(wallpaper)
                }
                
                StyledButton {
                    width: 40
                    leadingIcon: "preview"
                    onClicked: previewClicked(wallpaper)
                }
                
                StyledButton {
                    width: 40
                    leadingIcon: "more_vert"
                    onClicked: _showContextMenu(wallpaper)
                }
            }
        }
        
        // Hover effect
        StateLayer {
            anchors.fill: parent
            radius: Tokens.rounding.large
            color: Colours.palette.m3onSurface
        }
    }
    
    function _getThumbnailComponent(wallpaper) {
        if (wallpaper.type === "video" || wallpaper.type === "gif") {
            return VideoThumbnail { source: wallpaper.path }
        } else {
            return ImageThumbnail { source: wallpaper.path }
        }
    }
    
    function _formatDuration(seconds) {
        var mins = Math.floor(seconds / 60)
        var secs = Math.floor(seconds % 60)
        return mins + ":" + (secs < 10 ? "0" : "") + secs
    }
    
    function _showContextMenu(wallpaper) {
        // Context menu would go here
        // For now, just show options via console
        console.log("Context menu for:", wallpaper.name)
    }
}


// Video Thumbnail (shows first frame)
Component {
    id: VideoThumbnail
    property string source: ""
    
    CachingImage {
        id: thumb
        anchors.fill: parent
        path: source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}


// Image Thumbnail
Component {
    id: ImageThumbnail
    property string source: ""
    
    CachingImage {
        anchors.fill: parent
        path: source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}


// Video Preview (full preview in dialog)
Component {
    id: VideoPreview
    property string source: ""
    
    Video {
        anchors.fill: parent
        source: source
        autoPlay: true
        loops: Video.Infinite
        muted: true
        fillMode: Video.PreserveAspectFit
    }
}


// Image Preview (full preview in dialog)
Component {
    id: ImagePreview
    property string source: ""
    
    CachingImage {
        anchors.fill: parent
        path: source
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }
}