import QtQuick
import Quickshell.Io

Item {
  id: root
  required property string firstDate
  required property bool popupOpen

  property var days: ({})
  property string status: "loading"
  property string requestedDate: ""
  property string loadedDate: ""
  property bool refreshPending: false
  property double lastSyncRequested: 0
  readonly property int syncInterval: 5 * 60 * 1000

  onFirstDateChanged: {
    days = ({})
    status = "loading"
    if (popupOpen) refresh()
  }
  onPopupOpenChanged: {
    if (popupOpen) refresh()
    else postSync.stop()
  }

  function refresh(forceRead) {
    if (!popupOpen || firstDate === "") return
    if (reader.running) {
      refreshPending = Boolean(forceRead) || requestedDate !== firstDate
      return
    }
    requestedDate = firstDate
    refreshPending = false
    if (loadedDate !== firstDate) status = "loading"
    var helperUrl = Qt.resolvedUrl("read-google-agenda.py").toString()
    var helper = decodeURIComponent(helperUrl.replace(/^file:\/\//, ""))
    var command = ["/usr/bin/timeout", "25s", "/usr/bin/python3", helper, requestedDate]
    var now = Date.now()
    if (now < lastSyncRequested || now - lastSyncRequested >= syncInterval) {
      lastSyncRequested = now
      command.push("--refresh")
      postSync.restart()
    }
    reader.command = command
    reader.running = true
  }

  Process {
    id: reader
    stdout: StdioCollector { id: response }
    stderr: StdioCollector {}
    onExited: function(exitCode) {
      if (root.requestedDate === root.firstDate) {
        try {
          if (exitCode !== 0) throw new Error("Calendar read failed")
          var payload = JSON.parse(response.text)
          if (payload.status !== "unavailable" || root.loadedDate !== root.firstDate)
            root.days = payload.days
          root.loadedDate = root.firstDate
          root.status = payload.status
        } catch (error) {
          root.status = "unavailable"
        }
      }
      if (root.refreshPending && root.popupOpen) Qt.callLater(root.refresh)
    }
  }

  Timer {
    running: root.popupOpen
    interval: root.syncInterval
    repeat: true
    onTriggered: root.refresh()
  }

  // Evolution starts the network fetch and serves the local copy meanwhile.
  Timer {
    id: postSync
    interval: 12000
    onTriggered: root.refresh(true)
  }
}
