import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

// One command at a time through the executable data engine.
//
// The engine emits before a command finishes with an empty stdout, so the exit
// code is the signal that the output is complete. Callers get (stdout, code,
// stderr) exactly once per command.
Plasma5Support.DataSource {
    id: runner

    engine: "executable"
    connectedSources: []

    property string activeSource: ""
    property var activeCallback: null

    onNewData: (source, data) => {
        if (source !== runner.activeSource || data["exit code"] === undefined)
            return
        const callback = runner.activeCallback
        const stdout = data["stdout"] || ""
        const stderr = data["stderr"] || ""
        const code = Number(data["exit code"])
        runner.activeSource = ""
        runner.activeCallback = null
        runner.disconnectSource(source)
        // Leave the dataUpdated signal before a callback starts another command.
        Qt.callLater(function () {
            if (callback)
                callback(stdout, code, stderr)
        })
    }

    function start(command, callback) {
        activeSource = command
        activeCallback = callback
        connectSource(command)
    }

    function cancel() {
        const source = activeSource
        activeSource = ""
        activeCallback = null
        if (source !== "")
            disconnectSource(source)
    }
}
