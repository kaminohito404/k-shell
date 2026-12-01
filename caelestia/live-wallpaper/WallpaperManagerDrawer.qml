/*
 * Caelestia Wallpaper Manager - Drawer Integration
 * Add this to your shell's drawer or create a new drawer entry
 * 
 * Place at: ~/.config/quickshell/caelestia/components/wallpaper/WallpaperManagerDrawer.qml
 * Then add to drawers in your shell config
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

// Wallpaper Manager Drawer Content
Item {
    id: root
    property alias visible: drawer.visible
    
    // State
    property var wallpapers: []
    property string selectedCategory: "all"
    property string searchText: ""
    property bool loading: false
    
    // Categories
    property var categories: [
        { id: "all", name: "All", icon: "photo_library", count: 0 },
        { id: "favorites", name: "Favorites", icon: "favorite", count: 0 },
        { id: "live", name: "Live", icon: "live_tv", count: 0 },
        { id: "video", name: "Videos", icon: "videocam", count: 0 },
        { id: "image", name: "Images", icon: "image", count: 0 }
    ]
    
    function loadWallpapers() {
        loading = true
        
        // Get live wallpapers
        var liveResult = Shell.exec("cwl scan --json 2>/dev/null || echo '[]'")
        var liveWalls = []
        try { liveWalls = JSON.parse(liveResult.stdout || "[]") } catch(e) {}
        
        // Get static wallpapers
        var staticResult = Shell.exec("find ~/Pictures/Wallpapers -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) 2>/dev/null | head -200")
        var staticFiles = (staticResult.stdout || "").trim().split("\n").filter(f => f.length > 0)
        
        var all = []
        
        // Add static
        for (var i = 0; i < staticFiles.length; i++) {
            var path = staticFiles[i]
            var name = path.split("/").pop()
            all.push({
                path: path, name: name, type: "image", category: "static",
                favorite: checkFavorite(path), thumbnail: path
            })
        }
        
        // Add live
        for (var i = 0; i < liveWalls.length; i++) {
            var lw = liveWalls[i]
            all.push({
                path: lw.path, name: lw.name, type: lw.type, category: "live",
                favorite: checkFavorite(lw.path), thumbnail: lw.thumbnail || ""
            })
        }
        
        wallpapers = all
        updateCategoryCounts()
        loading = false
    }
    
    function checkFavorite(path) {
        try {
            var result = Shell.exec("cat ~/.config/caelestia/wallpaper-favorites.json 2>/dev/null || echo '[]'")
            var favs = JSON.parse(result.stdout || "[]")
            return favs.includes(path)
        } catch(e) { return false }
    }
    
    function updateCategoryCounts() {
        for (var i = 0; i < categories.length; i++) {
            var cat = categories[i]
            if (cat.id === "all") cat.count = wallpapers.length
            else if (cat.id === "favorites") cat.count = wallpapers.filter(w => w.favorite).length
            else if (cat.id === "live") cat.count = wallpapers.filter(w => w.category === "live").length
            else if (cat.id === "video") cat.count = wallpapers.filter(w => w.type === "video").length
            else if (cat.id === "image") cat.count = wallpapers.filter(w => w.type === "image" || w.type === "gif").length
        }
    }
    
    function getFiltered() {
        var filtered = wallpapers
        
        if (selectedCategory === "favorites") filtered = filtered.filter(w => w.favorite)
        else if (selectedCategory === "live") filtered = filtered.filter(w => w.category === "live")
        else if (selectedCategory === "video") filtered = filtered.filter(w => w.type === "video")
        else if (selectedCategory === "image") filtered = filtered.filter(w => w.type === "image" || w.type === "gif")
        
        if (searchText) {
            var s = searchText.toLowerCase()
            filtered = filtered.filter(w => w.name.toLowerCase().includes(s))
        }
        
        return filtered
    }
    
    function toggleFavorite(w) {
        var favFile = "~/.config/caelestia/wallpaper-favorites.json"
        var favs = []
        try {
            var r = Shell.exec("cat " + favFile + " 2>/dev/null || echo '[]'")
            favs = JSON.parse(r.stdout || "[]")
        } catch(e) {}
        
        var idx = favs.indexOf(w.path)
        if (idx >= 0) favs.splice(idx, 1)
        else favs.push(w.path)
        
        Shell.exec("echo '" + JSON.stringify(favs) + "' > " + favFile)
        loadWallpapers()
    }
    
    function setWallpaper(w) {
        if (w.category === "live" || w.type === "video" || w.type === "gif") {
            Shell.exec("cwl set '" + w.path + "'")
        } else {
            Shell.exec("caelestia wallpaper set '" + w.path + "'")
        }
        Shell.notify("Wallpaper set", w.name)
    }
    
    function addToPlaylist(w) {
        Shell.exec("cwl add '" + w.path + "'")
        Shell.notify("Added to playlist", w.name)
    }
    
    function openFolder(w) {
        Shell.exec("dolphin --select '" + w.path + "'")
    }
    
    function copyPath(w) {
        Shell.exec("echo -n '" + w.path + "' | wl-copy")
        Shell.notify("Path copied", w.path)
    }
    
    // Load on first show
    Component.onCompleted: loadWallpapers()
    
    // Drawer
    Drawer {
        id: drawer
        width: 480
        height: parent.height
        position: Drawer.Right
        dragMargin: 0
        interactive: true
        
        Column {
            anchors.fill: parent
            spacing: 0
            
            // Header
            StyledRect {
                width: parent.width
                height: 60
                color: Colours.palette.m3surfaceContainer
                
                Row {
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.medium
                    
                    MaterialIcon { text: "photo_library"; color: Colours.palette.m3primary; fontSize: 24 }
                    
                    Column {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText { text: "Wallpapers"; font: Tokens.font.body.large; color: Colours.palette.m3onSurface }
                        StyledText { text: getFiltered().length + " wallpapers"; font: Tokens.font.body.small; color: Colours.palette.m3onSurfaceVariant }
                    }
                    
                    StyledButton {
                        text: "Refresh"
                        leadingIcon: "refresh"
                        onClicked: loadWallpapers()
                    }
                }
            }
            
            // Search
            StyledRect {
                width: parent.width
                height: 56
                color: Colours.palette.m3surface
                padding: Tokens.padding.medium
                
                StyledTextField {
                    anchors.fill: parent
                    placeholderText: "Search..."
                    text: searchText
                    onTextChanged: searchText = text
                    clearButtonEnabled: true
                    leadingIcon: "search"
                }
            }
            
            // Category Tabs
            StyledRect {
                width: parent.width
                height: 48
                color: Colours.palette.m3surface
                
                Flickable {
                    anchors.fill: parent
                    contentWidth: categoryRow.width
                    clip: true
                    horizontal: true
                    ScrollBar.horizontal: ScrollBar { }
                    
                    Row {
                        id: categoryRow
                        spacing: 4
                        anchors.margins: Tokens.padding.small
                        
                        Repeater {
                            model: categories
                            delegate: StyledButton {
                                text: modelData.name + " (" + modelData.count + ")"
                                leadingIcon: modelData.icon
                                checkable: true
                                checked: selectedCategory === modelData.id
                                onClicked: selectedCategory = modelData.id
                                font: Tokens.font.label.medium
                                padding: Tokens.padding.medium
                            }
                        }
                    }
                }
            }
            
            // Wallpaper Grid
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: !loading
                
                sourceComponent: Flickable {
                    anchors.fill: parent
                    contentHeight: grid.height + Tokens.padding.medium
                    clip: true
                    ScrollBar.vertical: ScrollBar { }
                    
                    GridView {
                        id: grid
                        width: parent.width - Tokens.padding.medium * 2
                        x: Tokens.padding.medium
                        y: Tokens.padding.medium
                        cellWidth: (parent.width - Tokens.padding.medium * 2 - Tokens.spacing.medium) / 2
                        cellHeight: 200
                        spacing: Tokens.spacing.medium
                        model: getFiltered()
                        
                        delegate: WallpaperCard {
                            wallpaper: modelData
                            onSetClicked: setWallpaper(wallpaper)
                            onFavoriteClicked: toggleFavorite(wallpaper)
                            onPlaylistClicked: addToPlaylist(wallpaper)
                            onMoreClicked: showContextMenu(wallpaper)
                        }
                    }
                }
            }
            
            // Loading
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: loading
                sourceComponent: Item {
                    anchors.centerIn: parent
                    Column { spacing: Tokens.spacing.medium
                        CircularProgress { indeterminate: true; width: 48; height: 48 }
                        StyledText { text: "Loading wallpapers..."; color: Colours.palette.m3onSurfaceVariant }
                    }
                }
            }
            
            // Empty state
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !loading && getFiltered().length === 0
                
                Column {
                    anchors.centerIn: parent
                    spacing: Tokens.spacing.large
                    MaterialIcon { text: searchText ? "search_off" : "photo_library_off"; color: Colours.palette.m3onSurfaceVariant; fontSize: 64 }
                    StyledText { text: searchText ? "No matches for '" + searchText + "'" : "No wallpapers found"; color: Colours.palette.m3onSurfaceVariant; font: Tokens.font.body.large }
                    StyledButton {
                        text: searchText ? "Clear search" : "Add wallpaper folder"
                        leadingIcon: searchText ? "clear" : "folder_open"
                        onClicked: searchText ? searchText = "" : Shell.exec("zenity --file-selection --directory --title='Select Wallpaper Folder' 2>/dev/null | xargs -I {} ln -sf {} ~/Pictures/Wallpapers/ 2>/dev/null; cwl scan; loadWallpapers()")
                    }
                }
            }
        }
    }
    
    // Context Menu (simplified - shows as toast/actions)
    function showContextMenu(w) {
        Shell.notify(w.name, "Path: " + w.path + "\nActions: Set, Add to Playlist, Open Folder, Copy Path")
        // In a full implementation, you'd show a proper context menu here
    }
}


// Wallpaper Card
Component {
    id: WallpaperCard
    property var wallpaper: null
    signal setClicked(var wallpaper)
    signal favoriteClicked(var wallpaper)
    signal playlistClicked(var wallpaper)
    signal moreClicked(var wallpaper)
    
    StyledRect {
        width: parent ? (parent.width - Tokens.spacing.medium) / 2 : 200
        height: 200
        color: Colours.palette.m3surfaceContainer
        radius: Tokens.rounding.large
        border.color: Colours.palette.m3outlineVariant
        border.width: 1
        
        Column {
            anchors.fill: parent
            spacing: 0
            
            // Thumbnail area
            StackLayout {
                width: parent.width
                height: 130
                
                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    sourceComponent: wallpaper.type === "video" || wallpaper.type === "gif" 
                        ? VideoThumb { source: wallpaper.path }
                        : ImageThumb { source: wallpaper.path }
                }
                
                // Badges
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    anchors.margins: Tokens.padding.small
                    
                    Column {
                        Row {
                            anchors.right: parent.right
                            spacing: 4
                            
                            // Live badge
                            StyledRect {
                                visible: wallpaper.category === "live"
                                height: 20; radius: Tokens.rounding.full
                                color: Colours.palette.m3primaryContainer
                                padding: Tokens.padding.small
                                Row { spacing: 3
                                    MaterialIcon { text: "live_tv"; size: 10; color: Colours.palette.m3onPrimaryContainer }
                                    StyledText { text: "LIVE"; font: Tokens.font.label.small; color: Colours.palette.m3onPrimaryContainer }
                                }
                            }
                            
                            // Video badge
                            StyledRect {
                                visible: wallpaper.type === "video" && wallpaper.category !== "live"
                                height: 20; radius: Tokens.rounding.full
                                color: Colours.palette.m3secondaryContainer
                                padding: Tokens.padding.small
                                Row { spacing: 3
                                    MaterialIcon { text: "videocam"; size: 10; color: Colours.palette.m3onSecondaryContainer }
                                    StyledText { text: "VIDEO"; font: Tokens.font.label.small; color: Colours.palette.m3onSecondaryContainer }
                                }
                            }
                            
                            // GIF badge
                            StyledRect {
                                visible: wallpaper.type === "gif"
                                height: 20; radius: Tokens.rounding.full
                                color: Colours.palette.m3tertiaryContainer
                                padding: Tokens.padding.small
                                Row { spacing: 3
                                    MaterialIcon { text: "animation"; size: 10; color: Colours.palette.m3onTertiaryContainer }
                                    StyledText { text: "GIF"; font: Tokens.font.label.small; color: Colours.palette.m3onTertiaryContainer }
                                }
                            }
                        }
                        
                        // Favorite button
                        Row {
                            anchors.right: parent.right
                            StyledButton {
                                width: 32; height: 32; radius: Tokens.rounding.full
                                checked: wallpaper.favorite
                                leadingIcon: wallpaper.favorite ? "favorite" : "favorite_border"
                                iconColor: wallpaper.favorite ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                                background: Colours.palette.m3surfaceContainer
                                onClicked: favoriteClicked(wallpaper)
                            }
                        }
                    }
                }
            }
            
            // Info
            Column {
                width: parent.width
                spacing: 2
                anchors.margins: Tokens.padding.medium
                
                StyledText {
                    text: wallpaper.name
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurface
                    elide: Text.ElideRight
                    width: parent.width
                }
            }
            
            // Actions
            Row {
                width: parent.width
                height: 40
                spacing: 4
                anchors.margins: Tokens.padding.small
                
                StyledButton {
                    Layout.fillWidth: true
                    text: "Set"
                    leadingIcon: "wallpaper"
                    font: Tokens.font.label.medium
                    onClicked: setClicked(wallpaper)
                }
                
                StyledButton {
                    Layout.fillWidth: true
                    text: wallpaper.category === "live" ? "Playlist" : "Live"
                    leadingIcon: "playlist_add"
                    font: Tokens.font.label.medium
                    onClicked: playlistClicked(wallpaper)
                }
                
                StyledButton {
                    width: 36
                    leadingIcon: "more_vert"
                    onClicked: moreClicked(wallpaper)
                }
            }
        }
        
        // Hover/press effect
        StateLayer { anchors.fill: parent; radius: Tokens.rounding.large }
    }
}


// Thumbnail Components
Component {
    id: VideoThumb
    property string source: ""
    CachingImage { anchors.fill: parent; path: source; fillMode: Image.PreserveAspectCrop; asynchronous: true }
}

Component {
    id: ImageThumb
    property string source: ""
    CachingImage { anchors.fill: parent; path: source; fillMode: Image.PreserveAspectCrop; asynchronous: true }
}