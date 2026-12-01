pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.I18n
import qs.utils

Singleton {
    id: root

    property bool loaded: false

    property bool stopwatchRunning: false
    property real stopwatchBaseMs: 0
    property real stopwatchStartedAt: 0
    property real stopwatchElapsedMs: 0

    property bool countdownRunning: false
    property real countdownDurationMs: 300000
    property real countdownDeadline: 0
    property real countdownRemainingMs: 300000

    property real presetSeconds: 300
    property bool notifyOnFinish: true
    property bool showInUtilities: true
    property var laps: []

    readonly property real countdownProgress: countdownDurationMs > 0
        ? Math.max(0, Math.min(1, countdownRemainingMs / countdownDurationMs))
        : 0

    function number(value: var, fallback: real): real {
        return typeof value === "number" && isFinite(value) ? value : fallback;
    }

    function format(ms: real, hundredths: bool): string {
        const total = Math.max(0, Math.floor(ms));
        const hours = Math.floor(total / 3600000);
        const minutes = Math.floor(total / 60000) % 60;
        const seconds = Math.floor(total / 1000) % 60;
        const pad = n => n < 10 ? `0${n}` : `${n}`;
        let out = hours > 0
            ? `${pad(hours)}:${pad(minutes)}:${pad(seconds)}`
            : `${pad(minutes)}:${pad(seconds)}`;
        if (hundredths)
            out += `.${pad(Math.floor((total % 1000) / 10))}`;
        return out;
    }

    function save(): void {
        if (!loaded)
            return;
        storage.setText(JSON.stringify({
            stopwatchRunning,
            stopwatchBaseMs,
            stopwatchStartedAt,
            laps,
            countdownRunning,
            countdownDurationMs,
            countdownDeadline,
            countdownRemainingMs,
            presetSeconds,
            notifyOnFinish,
            showInUtilities
        }));
    }

    // Recompute from wall-clock timestamps so suspend and restarts don't drift.
    function syncNow(): void {
        const now = Date.now();

        if (stopwatchRunning)
            stopwatchElapsedMs = stopwatchBaseMs + now - stopwatchStartedAt;

        if (countdownRunning) {
            countdownRemainingMs = Math.max(0, countdownDeadline - now);

            if (countdownRemainingMs === 0) {
                countdownRunning = false;
                countdownDeadline = 0;
                countdownRemainingMs = 0;
                root.save();

                if (loaded && notifyOnFinish)
                    Toaster.toast(Tr.tr("Timer finished"), Tr.tr("Countdown complete"), "timer", Toast.Info);
            }
        }
    }

    function applyState(data: var): void {
        stopwatchRunning = data.stopwatchRunning === true;
        stopwatchBaseMs = Math.max(0, number(data.stopwatchBaseMs, 0));
        stopwatchStartedAt = number(data.stopwatchStartedAt, 0);
        laps = Array.isArray(data.laps) ? data.laps.filter(t => typeof t === "number") : [];

        presetSeconds = Math.max(1, number(data.presetSeconds, 300));
        notifyOnFinish = data.notifyOnFinish !== false;
        showInUtilities = data.showInUtilities !== false;
        countdownRunning = data.countdownRunning === true;
        countdownDurationMs = Math.max(1000, number(data.countdownDurationMs, presetSeconds * 1000));
        countdownDeadline = number(data.countdownDeadline, 0);
        countdownRemainingMs = Math.max(0, number(data.countdownRemainingMs, countdownDurationMs));

        stopwatchElapsedMs = stopwatchBaseMs + (stopwatchRunning ? Date.now() - stopwatchStartedAt : 0);

        if (countdownRunning) {
            countdownRemainingMs = Math.max(0, countdownDeadline - Date.now());
            if (countdownRemainingMs === 0) {
                countdownRunning = false;
                countdownDeadline = 0;
                countdownRemainingMs = 0;
            }
        }
    }

    function startStopwatch(): void {
        if (stopwatchRunning)
            return;
        stopwatchBaseMs = stopwatchElapsedMs;
        stopwatchStartedAt = Date.now();
        stopwatchRunning = true;
        syncNow();
        root.save();
    }

    function pauseStopwatch(): void {
        if (!stopwatchRunning)
            return;
        syncNow();
        stopwatchBaseMs = stopwatchElapsedMs;
        stopwatchRunning = false;
        root.save();
    }

    function toggleStopwatch(): void {
        if (stopwatchRunning)
            pauseStopwatch();
        else
            startStopwatch();
    }

    function resetStopwatch(): void {
        stopwatchRunning = false;
        stopwatchBaseMs = 0;
        stopwatchStartedAt = 0;
        stopwatchElapsedMs = 0;
        laps = [];
        root.save();
    }

    function lapStopwatch(): void {
        if (!stopwatchRunning && stopwatchElapsedMs <= 0)
            return;
        syncNow();
        laps = [...laps, stopwatchElapsedMs];
        root.save();
    }

    function prepareCountdown(seconds: real): void {
        countdownRunning = false;
        countdownDeadline = 0;
        presetSeconds = Math.max(1, seconds);
        countdownDurationMs = presetSeconds * 1000;
        countdownRemainingMs = countdownDurationMs;
        root.save();
    }

    function startCountdown(seconds: real): void {
        if (countdownRunning)
            return;
        prepareCountdown(seconds);
        countdownDeadline = Date.now() + countdownDurationMs;
        countdownRunning = true;
        syncNow();
        root.save();
    }

    function pauseCountdown(): void {
        if (!countdownRunning)
            return;
        syncNow();
        countdownRunning = false;
        countdownDeadline = 0;
        root.save();
    }

    function resumeCountdown(): void {
        if (countdownRunning || countdownRemainingMs <= 0)
            return;
        countdownDeadline = Date.now() + countdownRemainingMs;
        countdownRunning = true;
        syncNow();
        root.save();
    }

    function toggleCountdown(): void {
        if (countdownRunning)
            pauseCountdown();
        else if (countdownDeadline > 0 && countdownRemainingMs > 0)
            resumeCountdown();
        else
            prepareCountdown(presetSeconds);
    }

    function addCountdown(seconds: real): void {
        const delta = seconds * 1000;
        if (countdownRunning)
            countdownDeadline += delta;
        else
            countdownRemainingMs = Math.max(0, countdownRemainingMs + delta);
        countdownDurationMs = Math.max(1000, countdownDurationMs + delta);
        syncNow();
        root.save();
    }

    function resetCountdown(): void {
        prepareCountdown(presetSeconds);
    }

    onNotifyOnFinishChanged: root.save()
    onShowInUtilitiesChanged: root.save()
    onPresetSecondsChanged: root.save()

    FileView {
        id: storage

        printErrors: false
        path: `${Paths.state}/timers.json`

        onLoaded: {
            try {
                root.applyState(JSON.parse(text()));
            } catch (error) {
                console.warn("Failed to parse saved timer state:", error);
            }
            root.loaded = true;
        }

        onLoadFailed: err => {
            root.loaded = true;
            if (err === FileViewError.FileNotFound)
                root.save();
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: root.loaded && (root.stopwatchRunning || root.countdownRunning)
        triggeredOnStart: true

        onTriggered: root.syncNow()
    }

    IpcHandler {
        function startStopwatch(): void { root.startStopwatch(); }
        function pauseStopwatch(): void { root.pauseStopwatch(); }
        function toggleStopwatch(): void { root.toggleStopwatch(); }
        function resetStopwatch(): void { root.resetStopwatch(); }
        function lapStopwatch(): void { root.lapStopwatch(); }

        function startCountdown(seconds: real): void { root.startCountdown(seconds); }
        function toggleCountdown(): void { root.toggleCountdown(); }
        function resetCountdown(): void { root.resetCountdown(); }
        function addCountdown(seconds: real): void { root.addCountdown(seconds); }

        function status(): string {
            return JSON.stringify({
                stopwatchRunning,
                stopwatch: root.format(stopwatchElapsedMs, true),
                countdownRunning,
                countdown: root.format(countdownRemainingMs, false),
                laps: laps.length
            });
        }

        target: "timers"
    }
}
