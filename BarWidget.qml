import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Util.js" as Util

BarWidget {
  id: root
  moduleName: "vilege.cpu-temp"

  // ---------- shared state (read by Panel.qml) ----------
  property real packageTemp: NaN
  property var history: []    // package temperature samples
  property real minTemp: NaN
  property real maxTemp: NaN
  property real avgTemp: NaN
  property real fanRpm: NaN    // fastest fan, NaN if no fan sensor exists
  property real peakTemp: NaN   // highest value since the shell started

  readonly property bool hasTemp: !isNaN(packageTemp)
  readonly property real pollSec: Math.max(0.5, Number(setting("pollIntervalSec", 2)))
  readonly property int historyLength: Math.max(10, Number(setting("historyLength", 60)))
  readonly property real warnC: Number(setting("warnC", 70))
  readonly property real critC: Number(setting("critC", 90))

  // ---------- theme (live-updated by the bar) ----------
  readonly property color fg: root.bar ? root.bar.foreground : "#ffffff"
  readonly property color urgent: root.bar ? root.bar.urgent : "#ff5555"
  readonly property color tempColor: Util.tempColor(packageTemp, fg, urgent, warnC, critC)

  readonly property string scriptPath:
    decodeURIComponent(Qt.resolvedUrl("temps.sh").toString().replace(/^file:\/\//, ""))

  // ---------- panel plumbing ----------
  readonly property bool opened: panelLoader.item
    ? panelLoader.item.opened === true
    : false
  readonly property bool popoutSwitchClosing: panelLoader.item
    ? panelLoader.item.popoutSwitchClosing === true
    : false

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggle() }
  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    if (!panelLoader.item) return
    panelLoader.item.bar = root.bar
    panelLoader.item.anchorItem = button
    panelLoader.item.hostWidget = root
    panelLoader.item.tempSource = root
  }

  // ---------- sensor reading ----------
  function parse(text) {
    var pkg = NaN
    var fan = NaN
    var peak = -Infinity
    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var p = lines[i].split("|")
      if (p.length !== 2) continue
      if (p[0].trim() === "@fan") {
        var rpm = parseInt(p[1])
        if (!isNaN(rpm)) fan = isNaN(fan) ? rpm : Math.max(fan, rpm)
        continue
      }
      var v = parseInt(p[1]) / 1000
      if (isNaN(v)) continue
      peak = Math.max(peak, v)
      if (isNaN(pkg) && /^(Package|Tctl|Tdie|CPU)/i.test(p[0].trim())) pkg = v
    }
    fanRpm = fan
    if (isNaN(pkg) && peak > -Infinity) pkg = peak
    if (isNaN(pkg)) {
      packageTemp = NaN
      return
    }

    var h = history.slice()
    h.push(pkg)
    while (h.length > historyLength) h.shift()

    var lo = Infinity, hi = -Infinity, sum = 0
    for (var k = 0; k < h.length; k++) {
      lo = Math.min(lo, h[k]); hi = Math.max(hi, h[k]); sum += h[k]
    }

    packageTemp = pkg
    history = h
    minTemp = lo
    maxTemp = hi
    avgTemp = sum / h.length
    peakTemp = isNaN(peakTemp) ? pkg : Math.max(peakTemp, pkg)
  }

  Process {
    id: reader
    command: ["bash", root.scriptPath]
    stdout: StdioCollector {
      onStreamFinished: root.parse(text)
    }
  }

  Timer {
    interval: root.pollSec * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!reader.running) reader.running = true
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  onBarChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // icon is configurable: omarchy bar set vilege.cpu-temp icon "<glyph>"
    text: String(root.setting("icon", "\uf2c9")) + " " + (root.hasTemp ? Math.round(root.packageTemp) + "°" : "--")
    tooltipText: "CPU temperature"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.toggle()
    }
  }
}
