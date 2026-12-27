import QtQuick
import Quickshell.Io

// The Google meetings of the six weeks on screen, from `omeetingbar agenda`
// (https://github.com/lucarlig/omeetingbar-rs). That program keeps the months
// seen last for five minutes, so asking it again costs nothing.
Item {
  id: root
  required property string firstDate
  required property bool popupOpen

  // The shell draws the whole desktop, so a huge calendar must not keep it busy.
  // `omeetingbar agenda` has limits too, but an older one or another program of
  // that name may not. More than this is not read, and less is drawn.
  readonly property int maxBytes: 1024 * 1024
  readonly property int maxPerDay: 50
  readonly property int maxTitle: 200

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

  // Only what the panel draws, and no more of it than fits. False when
  // something is left out.
  function takeDays(given) {
    var taken = {}
    var isWhole = true
    var keys = Object.keys(given || {}).filter(function(key) { return /^\d{4}-\d{2}-\d{2}$/.test(key) }).sort()
    for (var key of keys.slice(0, 42)) {
      if (!Array.isArray(given[key])) continue
      if (given[key].length > maxPerDay) isWhole = false
      taken[key] = given[key].slice(0, maxPerDay).map(function(event) {
        return {
          title: String(event && event.title || "").slice(0, maxTitle),
          time: String(event && event.time || "").slice(0, 40),
          allDay: !!(event && event.allDay)
        }
      })
    }
    days = taken
    return isWhole && keys.length <= 42
  }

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
    response.isTooLong = false
    reader.command = ["timeout", "25s", "omeetingbar", "agenda", requestedDate]
    reader.running = true
  }

  Process {
    id: reader
    stdout: StdioCollector {
      id: response
      property bool isTooLong: false
      waitForEnd: false
      onDataChanged: {
        if (isTooLong || data.byteLength <= root.maxBytes) return
        isTooLong = true
        reader.running = false
      }
    }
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
        if (exitCode !== 0 || response.isTooLong) throw new Error("Calendar read failed")
        var payload = JSON.parse(response.text)
        var isWhole = true
        if (payload.status !== "unavailable" || root.loadedDate !== root.firstDate)
          isWhole = root.takeDays(payload.days)
        root.loadedDate = root.firstDate
        root.status = isWhole || payload.status !== "ok" ? String(payload.status) : "partial"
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
