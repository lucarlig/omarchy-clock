import QtQuick
import Quickshell.Io

// The Google meetings of the six weeks on screen, from `omeetingbar agenda`
// (https://github.com/lucarlig/omeetingbar-rs). That program keeps the months
// seen last for five minutes, so asking it again costs nothing.
Item {
  id: root
  required property string firstDate
  required property bool popupOpen

  property var days: ({})
  property string status: "loading"
  property string requestedDate: ""
  property string loadedDate: ""

  onFirstDateChanged: {
    days = ({})
    status = "loading"
    // Later: a step from December to January changes the year and the month one
    // after the other.
    Qt.callLater(refresh)
  }
  onPopupOpenChanged: refresh()

  function refresh() {
    if (!popupOpen || firstDate === "") return
    if (reader.running) {
      // Nobody waits for a month that is off the screen; the exit below asks
      // for the one that is on it.
      if (requestedDate !== firstDate) reader.running = false
      return
    }
    requestedDate = firstDate
    if (loadedDate !== firstDate) status = "loading"
    // `timeout` also turns a missing program into an exit code, 127.
    reader.command = ["timeout", "25s", "omeetingbar", "agenda", requestedDate]
    reader.running = true
  }

  Process {
    id: reader
    stdout: StdioCollector { id: response }
    stderr: StdioCollector {}
    onExited: function(exitCode) {
      if (root.requestedDate !== root.firstDate) {
        Qt.callLater(root.refresh)
        return
      }
      if (exitCode === 127) {
        root.status = "missing"
        return
      }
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
  }

  Timer {
    running: root.popupOpen
    interval: 5 * 60 * 1000
    repeat: true
    onTriggered: root.refresh()
  }
}
