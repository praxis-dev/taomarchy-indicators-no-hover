import QtQuick
import Quickshell
import Quickshell.Io
import "RemoteSessionModel.js" as RemoteSessionModel

// Omarchy hands its idle, notification, night light and remote session
// services to its own widgets only; a copy gets none of them. This reads the
// same four states from the shell's commands, every few seconds and whenever
// the widget is asked to refresh, and changes them the same way. The four
// objects below carry the names the indicators use on Omarchy's services.
Item {
  id: root
  visible: false

  property bool stayAwake: false
  property bool doNotDisturb: false
  property bool nightlightEnabled: false
  property bool remoteActive: false
  property var remotePeers: []

  readonly property QtObject idle: QtObject {
    readonly property bool stayAwake: root.stayAwake
    function setIdleEnabled(value) {
      root.stayAwake = !value
      root.send(["idle", value ? "enable" : "disable"])
    }
  }

  readonly property QtObject notifications: QtObject {
    readonly property bool doNotDisturb: root.doNotDisturb
    function setDoNotDisturb(value) {
      root.doNotDisturb = !!value
      root.send(["notifications", "setDnd", value ? "on" : "off"])
    }
  }

  readonly property QtObject nightlight: QtObject {
    readonly property bool enabled: root.nightlightEnabled
    function setNightlight(value) {
      root.nightlightEnabled = !!value
      root.send(["nightlight", value ? "enable" : "disable"])
    }
  }

  readonly property QtObject remoteSession: QtObject {
    readonly property bool active: root.remoteActive
    readonly property var peers: root.remotePeers
    function refresh() { root.refresh() }
  }

  function send(call) {
    Quickshell.execDetached(["omarchy-shell", "-q"].concat(call))
    settle.restart()
  }

  function refresh() {
    if (probe.running) {
      probe.again = true
      return
    }
    probe.again = false
    probe.running = true
  }

  function field(text, name) {
    var match = text.match(new RegExp("^" + name + "=(.*)$", "m"))
    return match ? match[1].trim() : ""
  }

  function flag(json, key) {
    try {
      return JSON.parse(json)[key] === true
    } catch (error) {
      return false
    }
  }

  function apply(text) {
    // A change just made here is not overwritten by a reading taken before it.
    if (settle.running) return
    var parts = String(text || "").split("\nremote:\n")
    root.stayAwake = flag(field(parts[0], "idle"), "stayAwake")
    root.doNotDisturb = field(parts[0], "dnd") === "on"
    root.nightlightEnabled = flag(field(parts[0], "night"), "enabled")
    var remote = RemoteSessionModel.stateFromOutput(parts.length > 1 ? parts[1] : "")
    root.remotePeers = remote.peers
    root.remoteActive = remote.active
  }

  Process {
    id: probe
    property bool again: false
    command: ["bash", "-c",
      "printf 'idle=%s\\n' \"$(omarchy-shell idle status 2>/dev/null)\"; "
      + "printf 'dnd=%s\\n' \"$(omarchy-shell notifications isDnd 2>/dev/null)\"; "
      + "printf 'night=%s\\n' \"$(omarchy-shell nightlight status 2>/dev/null)\"; "
      + "printf 'remote:\\n'; "
      + "bash \"${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/services/remote-session/probe.sh\" 2>/dev/null"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.apply(text)
    }
    onExited: function() {
      if (probe.again) Qt.callLater(root.refresh)
    }
  }

  Timer {
    interval: 3000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Timer {
    id: settle
    interval: 400
    onTriggered: root.refresh()
  }
}
