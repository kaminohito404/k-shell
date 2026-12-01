pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Models
import qs.services
import qs.utils

Searcher {
    id: root

    readonly property string currentNamePath: `${Paths.state}/wallpaper/path.txt`
    readonly property list<string> smartArg: GlobalConfig.services.smartScheme ? [] : ["--no-smart"]
    readonly property string fallback: Quickshell.shellPath("assets/wallpaper.webp")

    property bool showPreview: false
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string actualCurrent
    property bool previewColourLock
    property bool pendingPreviewClear
    property var previewMap: ({})

    // Wallpaper that was active before the most recent setWallpaper() call.
    // Used to replay the reveal animation when a wallpaper is picked from the
    // launcher, where hover previews have already swapped the image.
    property string previousActual

    signal committed(string path, bool wasPreviewing)

    function getCategoryFor(w: FileSystemEntry): string {
        let category = w.parentDir.slice(Paths.wallsdir.length + 1);
        if (category.includes("/"))
            category = category.slice(0, category.indexOf("/"));
        return category;
    }

    function setRandom(): void {
        Quickshell.execDetached(["caelestia", "wallpaper", "-r", ...smartArg]);
    }

    function setWallpaper(path: string): void {
        previousActual = actualCurrent;
        const wasPreviewing = showPreview;
        Colours.showPreview = false;

        // The hook applies the matched theme a moment later. Load it now so
        // the shell's colours change together with the wallpaper.
        const data = root.previewMap[path];
        if (data)
            Colours.load(JSON.stringify(data), false);

        actualCurrent = path;
        Quickshell.execDetached(["caelestia", "wallpaper", "-f", path, ...smartArg]);
        committed(path, wasPreviewing);
    }

    function preview(path: string): void {
        previewPath = path;
        showPreview = true;

        if (Colours.scheme === "dynamic") {
            getPreviewColoursProc.running = true;
            return;
        }

        // Synchronous: apply the precomputed matching scheme immediately.
        const data = root.previewMap[path];
        if (data) {
            Colours.load(JSON.stringify(data), true);
            Colours.showPreview = true;
        } else {
            // Unknown wallpaper: compute it in the background as a fallback.
            Quickshell.execDetached(["/home/kaminohito/.local/bin/caelestia-match-scheme", "--preview", path]);
        }
    }

    function stopPreview(): void {
        showPreview = false;
        if (previewColourLock)
            pendingPreviewClear = true;
        else
            Colours.showPreview = false;
    }

    onPreviewColourLockChanged: {
        if (!previewColourLock && pendingPreviewClear)
            Colours.showPreview = false;
    }

    list: {
        // FileSystemModel can emit the same entry twice after a watched file
        // changes, so keep only one entry per path.
        const seen = new Set();
        return wallpapers.entries.filter(w => {
            if (seen.has(w.path))
                return false;
            seen.add(w.path);
            return true;
        });
    }
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })

    IpcHandler {
        function get(): string {
            return root.actualCurrent;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }

        function preview(path: string): void {
            root.preview(path);
        }

        function clearPreview(): void {
            root.stopPreview();
        }

        function previewInfo(): string {
            const d = root.previewMap[root.previewPath];
            return JSON.stringify({
                path: root.previewPath,
                name: d ? d.name : null,
                active: Colours.showPreview,
                primary: String(Colours.palette.m3primary),
                background: String(Colours.palette.m3background)
            });
        }

        // Called by the scheme-bind hook after a manual scheme change. Pushes the
        // fresh entry straight into memory and drops any in-flight preview so the
        // just-applied scheme is what the user actually sees.
        function schemeApplied(path: string, data: string): void {
            try {
                root.previewMap[path] = JSON.parse(data);
            } catch (e) {}
            root.showPreview = false;
            root.previewColourLock = false;
            root.pendingPreviewClear = false;
            Colours.showPreview = false;
        }

        function list(): string {
            return root.list.map(w => w.path).join("\n");
        }

        target: "wallpaper"
    }

    FileView {
        path: root.currentNamePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let wall = text().trim();
            if (!wall) {
                wall = root.fallback;
                Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
            }
            root.actualCurrent = wall;
            root.previewColourLock = false;
            Colours.showPreview = false;
        }
        onLoadFailed: {
            root.actualCurrent = root.fallback;
            root.previewColourLock = false;
            Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
        }
    }

    FileSystemModel {
        id: wallpapers

        recursive: true
        path: Paths.wallsdir
        filter: FileSystemModel.Images
    }

    Process {
        id: getPreviewColoursProc

        command: ["caelestia", "wallpaper", "-p", root.previewPath, ...root.smartArg]
        stdout: StdioCollector {
            onStreamFinished: {
                Colours.load(text, true);
                Colours.showPreview = true;
            }
        }
    }

    // Precomputed wallpaper -> matching scheme colours, loaded once at startup.
    FileView {
        id: previewMapFile

        path: `${Paths.state}/preview-map.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.previewMap = JSON.parse(text());
                // Keep an in-flight preview in sync when its scheme changes.
                const d = root.previewMap[root.previewPath];
                if (root.showPreview && d)
                    Colours.load(JSON.stringify(d), true);
            } catch (e) {}
        }
    }

    // Fallback for wallpapers not in the precomputed map.
    FileView {
        path: `${Paths.state}/preview-scheme.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (root.showPreview && text().trim()) {
                try {
                    const d = JSON.parse(text());
                    // Ignore a stale/background result meant for another wallpaper.
                    if (d.path === root.previewPath) {
                        Colours.load(text(), true);
                        Colours.showPreview = true;
                    }
                } catch (e) {}
            }
        }
    }
}
