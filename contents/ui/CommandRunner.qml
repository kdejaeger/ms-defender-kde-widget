import QtQuick
import org.kde.plasma.plasma5support as Plasma5Support

// Runs commands one at a time through the executable data engine.
//
// The engine emits once before a command finishes, with no exit code, so the
// exit code is what marks a complete result. Every queued job gets its callback
// exactly once, and a job that outlives its budget is killed rather than left to
// block the queue forever.
QtObject {
    id: runner

    property var pending: []
    property bool busy: false
    property string activeSource: ""
    property var activeCallback: null
    property int activeBudget: 180000
    property double activeStartedAt: 0

    function start(command, callback, budgetMs) {
        const job = { command: command, callback: callback, budget: budgetMs || 180000 }
        if (runner.busy) {
            runner.pending.push(job)
            return
        }
        runner.begin(job)
    }

    function begin(job) {
        runner.busy = true
        runner.activeSource = job.command
        runner.activeCallback = job.callback
        runner.activeBudget = job.budget
        runner.activeStartedAt = Date.now()
        dataSource.connectSource(job.command)
    }

    function finish(out, code, err) {
        const callback = runner.activeCallback
        runner.busy = false
        runner.activeCallback = null
        runner.activeBudget = 180000
        runner.activeSource = ""
        if (runner.pending.length > 0)
            runner.begin(runner.pending.shift())
        Qt.callLater(function () {
            if (callback)
                callback(out, code, err)
        })
    }

    // Drop the running command and release whoever is waiting for it.
    function cancel() {
        const source = runner.activeSource
        if (source !== "")
            dataSource.disconnectSource(source)
        if (runner.busy)
            runner.finish("", 124, "Command timed out")
    }

    // Not named "engine": the data source already has a property called
    // engine (the executable engine name), which would shadow it.
    property Plasma5Support.DataSource dataSource: Plasma5Support.DataSource {
        engine: "executable"
        connectedSources: []

        onNewData: (source, data) => {
            if (source !== runner.activeSource || data["exit code"] === undefined)
                return
            dataSource.disconnectSource(source)
            runner.finish(data["stdout"] || "", Number(data["exit code"]), data["stderr"] || "")
        }
    }

    property Timer watchdog: Timer {
        interval: 5000
        repeat: true
        running: runner.busy
        onTriggered: {
            if (Date.now() - runner.activeStartedAt > runner.activeBudget)
                runner.cancel()
        }
    }
}
