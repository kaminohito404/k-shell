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
    readonly property string overridesPath: `${Paths.state}/wallpaper-scheme-overrides.json`
    readonly property string matchSchemeTool: "/home/kaminohito/.local/bin/caelestia-match-scheme"
    // Smart mode/variant detection only applies to the dynamic scheme. Named
    // schemes must keep the flavour/mode/variant the user chose for them.
    readonly property list<string> smartArg: GlobalConfig.services.smartScheme && Colours.scheme === "dynamic" ? [] : ["--no-smart"]
    readonly property string fallback: Quickshell.shellPath("assets/wallpaper.webp")

    property bool showPreview: false
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string actualCurrent
    property bool previewColourLock
    property bool pendingPreviewClear
    property var previewMap: ({})
    property var overrideMap: ({})
    property string pendingWallpaper
    property var pendingSchemeArgs: []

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

    // The user's own choice wins over any cached/hue-derived scheme.
    function schemeEntry(path: string): var {
        const raw = root.overrideMap[path] ?? root.previewMap[path];
        if (!raw)
            return null;
        // Older bindings stored only the scheme name. Reuse the cached colours
        // when available so previews still show the saved scheme.
        if (typeof raw === "string") {
            const cached = root.previewMap[path];
            if (cached && typeof cached === "object" && cached.name === raw)
                return cached;
            // Legacy binding with a stale cache: keep the current flavour/mode
            // instead of forcing defaults over the user's choice, but always
            // provide complete fields so loading cannot abort the set.
            return {
                name: raw,
                flavour: cached && cached.flavour ? cached.flavour : "default",
                mode: cached && cached.mode ? cached.mode : (Colours.light ? "light" : "dark"),
                variant: cached && cached.variant ? cached.variant : "monochrome",
                colours: cached && cached.colours ? cached.colours : {}
            };
        }
        return raw.name ? raw : null;
    }

    function runWallpaper(path: string): void {
        Quickshell.execDetached(["caelestia", "wallpaper", "-f", path, ...smartArg]);
    }

    // Apply the scheme before changing the wallpaper. The post-hook then sees
    // the same scheme in scheme.json and does nothing, so there is no late
    // switch from one colour scheme to another.
    function applyScheme(entry: var): bool {
        if (!entry || !entry.name || entry.name === "dynamic")
            return false;

        let args = ["/usr/bin/caelestia", "scheme", "set", "-n", entry.name];
        if (entry.flavour)
            args = args.concat(["-f", entry.flavour]);
        if (entry.mode)
            args = args.concat(["-m", entry.mode]);

        if (applySchemeProc.running) {
            // Queue rapid selections instead of killing the in-flight scheme
            // change, which would let the wallpaper win the race.
            root.pendingSchemeArgs = args;
            return true;
        }

        applySchemeProc.command = args;
        applySchemeProc.running = true;
        return true;
    }

    function finishSchemeApply(): void {
        if (!root.pendingWallpaper)
            return;
        const path = root.pendingWallpaper;
        root.pendingWallpaper = "";
        root.runWallpaper(path);
    }

    function setWallpaper(path: string): void {
        previousActual = actualCurrent;
        const wasPreviewing = showPreview;
        const entry = root.schemeEntry(path);

        Colours.showPreview = false;
        if (entry)
            Colours.load(JSON.stringify(entry), false);

        actualCurrent = path;
        pendingWallpaper = path;
        if (!root.applyScheme(entry))
            root.finishSchemeApply();
        committed(path, wasPreviewing);
    }

    function preview(path: string): void {
        previewPath = path;
        showPreview = true;

        // Show the scheme saved for this theme, not the built-in smart one.
        const entry = root.schemeEntry(path);
        if (entry) {
            Colours.load(JSON.stringify(entry), true);
            Colours.showPreview = true;
            return;
        }

        if (Colours.scheme === "dynamic" && GlobalConfig.services.smartScheme) {
            getPreviewColoursProc.running = true;
            return;
        }

        // Unknown wallpaper: compute its scheme in the background as a fallback.
        Quickshell.execDetached([root.matchSchemeTool, "--preview", path]);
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
            const d = root.schemeEntry(root.previewPath);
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
                const entry = JSON.parse(data);
                root.overrideMap[path] = entry;
                root.previewMap[path] = entry;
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

    // Apply the chosen scheme first, then change the wallpaper only once the
    // scheme file is written. Both steps use absolute binaries so a manual
    // scheme applied by the shell is never stored as a new user binding.
    Process {
        id: applySchemeProc

        command: []

        onExited: {
            if (root.pendingSchemeArgs.length > 0) {
                const args = root.pendingSchemeArgs;
                root.pendingSchemeArgs = [];
                applySchemeProc.command = args;
                applySchemeProc.running = true;
            } else {
                root.finishSchemeApply();
            }
        }
    }

    // Manual per-wallpaper schemes. These take priority over the hue matcher.
    FileView {
        id: overrideMapFile

        path: root.overridesPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.overrideMap = JSON.parse(text());
                const d = root.schemeEntry(root.previewPath);
                if (root.showPreview && d)
                    Colours.load(JSON.stringify(d), true);
            } catch (e) {}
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
                // Keep an in-flight preview in sync, but never replace a manual
                // scheme with a cached hue-matched one.
                const d = root.schemeEntry(root.previewPath);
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
            if (root.showPreview && text().trim() && !root.overrideMap[root.previewPath]) {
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
