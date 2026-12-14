import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "Util.js" as Util

Panel {
  id: root
  moduleName: "vilege.cpu-temp"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property var tempSource: null   // injected by BarWidget.qml

  // ---------- theme ----------
  // Colors come from BarWidget.qml (bar.foreground / bar.urgent): that is the
  // source that updates live with the Omarchy theme. root.barForeground came
  // out transparent in this panel, which made all text and grid lines invisible.
  readonly property color fg: tempSource ? tempSource.fg
    : (root.bar ? root.bar.foreground : "#ffffff")
  readonly property color urgent: tempSource ? tempSource.urgent
    : (root.bar ? root.bar.urgent : "#ff5555")
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
  readonly property int small: Math.round(Style.font.subtitle * 0.8)

  // ---------- data ----------
  readonly property var hist: tempSource ? tempSource.history : []
  readonly property real cur: tempSource ? tempSource.packageTemp : NaN
  readonly property real warnC: tempSource ? tempSource.warnC : 70
  readonly property real critC: tempSource ? tempSource.critC : 90
  readonly property color tempColor: Util.tempColor(cur, fg, urgent, warnC, critC)
  readonly property bool hasTemp: !isNaN(cur)

  function r0(x) { return isNaN(x) ? "--" : Math.round(x) }
  function r1(x) { return isNaN(x) ? "--" : Math.round(x * 10) / 10 }
  function col(t) { return Util.tempColor(t, fg, urgent, warnC, critC) }

  readonly property var statsTop: tempSource ? [
    { label: "CURRENT", value: r0(cur) + " °C", color: tempColor },
    { label: "MIN",     value: r0(tempSource.minTemp) + " °C", color: fg },
    { label: "AVG",      value: r0(tempSource.avgTemp) + " °C", color: fg },
    { label: "MAX",     value: r0(tempSource.maxTemp) + " °C", color: col(tempSource.maxTemp) }
  ] : []

  function open() { root.controller.show() }
  function close() { root.controller.hide() }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
    return false
  }

  onOpenedChanged: if (opened) graph.requestPaint()

  Connections {
    target: root.tempSource
    function onHistoryChanged() { graph.requestPaint() }
  }

  // one stat tile; the parent Row provides cellWidth
  Component {
    id: statTile

    Rectangle {
      required property var modelData
      width: parent.cellWidth
      height: Style.space(54)
      radius: Style.space(8)
      color: Util.alpha(root.fg, 0.06)
      border.width: 1
      border.color: Util.alpha(root.fg, 0.1)

      Column {
        anchors.centerIn: parent
        width: parent.width - Style.space(8)
        spacing: Style.space(4)

        Text {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: modelData.label
          textFormat: Text.PlainText
          elide: Text.ElideRight
          color: Util.alpha(root.fg, 0.55)
          font.family: root.fontFamily
          font.pixelSize: Math.round(root.small * 0.85)
          font.bold: true
          font.letterSpacing: 0.5
        }
        Text {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: modelData.value
          textFormat: Text.PlainText
          elide: Text.ElideRight
          color: modelData.color
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    // wide enough that the card is clamped to the screen edge next to the widget
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: content
        width: parent.width
        spacing: Style.space(12)

        // ----- header -----
        Item {
          width: parent.width
          height: headLeft.implicitHeight

          Row {
            id: headLeft
            anchors.left: parent.left
            spacing: Style.space(14)

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "\uf2c9"
              textFormat: Text.PlainText
              color: root.tempColor
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
            }

            Column {
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              Text {
                text: "CPU Temperature"
                textFormat: Text.PlainText
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
              }
              Text {
                text: "Warning at " + root.r0(root.warnC) + "°  ·  critical at " + root.r0(root.critC) + "°"
                textFormat: Text.PlainText
                color: Util.alpha(root.fg, 0.6)
                font.family: root.fontFamily
                font.pixelSize: root.small
              }
            }
          }

          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.hasTemp ? root.r1(root.cur) + " °C" : "--"
            textFormat: Text.PlainText
            color: root.tempColor
            font.family: root.fontFamily
            font.pixelSize: Math.round(Style.font.subtitle * 1.5)
            font.bold: true
          }
        }

        Rectangle { width: parent.width; height: 1; color: Util.alpha(root.fg, 0.15) }

        // ----- history -----
        Item {
          width: parent.width
          height: lblHist.implicitHeight

          Text {
            id: lblHist
            anchors.left: parent.left
            text: "HISTORY"
            textFormat: Text.PlainText
            color: Util.alpha(root.fg, 0.6)
            font.family: root.fontFamily
            font.pixelSize: root.small
            font.bold: true
            font.letterSpacing: 0.5
          }
          Text {
            anchors.right: parent.right
            text: root.tempSource
              ? "last " + Math.max(1, Math.round(root.tempSource.historyLength
                  * root.tempSource.pollSec / 60)) + " min"
              : ""
            textFormat: Text.PlainText
            color: Util.alpha(root.fg, 0.5)
            font.family: root.fontFamily
            font.pixelSize: root.small
          }
        }

        Canvas {
          id: graph
          width: parent.width
          height: Style.space(140)

          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var W = width, H = height
            var src = root.tempSource
            var h = root.hist
            var n = h.length
            var padR = 8, padT = 16, padB = 6   // padT leaves room for the top label above its line

            // value range
            // Sliding axis window that follows the data: the top is the highest value
            // in the history (rounded up to a step), the bottom the lowest (rounded
            // down), at least 3 steps tall. At 90° the top is 90 and the bottom moves
            // up with it; when lows are in the history they stay visible too. Steps
            // are 10°, or 20° if the range would need more than 6 of them.
            var dMin = n > 0 ? Math.min.apply(null, h) : 40
            var dMax = n > 0 ? Math.max.apply(null, h) : 50
            var step = 10
            var lo = Math.max(0, Math.floor((dMin - 3) / step) * step)
            var hi = Math.max(Math.ceil(dMax / step) * step, lo + 3 * step)
            if ((hi - lo) / step > 6) {
              step = 20
              lo = Math.max(0, Math.floor((dMin - 3) / step) * step)
              hi = Math.max(Math.ceil(dMax / step) * step, lo + 3 * step)
            }
            var span = hi - lo
            var steps = span / step
            var plotH = H - padT - padB
            var yOf = function(v) { return padT + plotH - (v - lo) / (hi - lo) * plotH }

            // grid + y labels
            ctx.font = "10px sans-serif"
            for (var g = 0; g <= steps; g++) {
              var val = lo + step * g
              var gy = Math.round(yOf(val)) + 0.5
              ctx.lineWidth = 1
              ctx.strokeStyle = Util.css(root.fg, 0.1)
              ctx.beginPath()
              ctx.moveTo(0, gy)
              ctx.lineTo(W, gy)
              ctx.stroke()
              ctx.fillStyle = Util.css(root.fg, 0.5)
              ctx.fillText(Math.round(val) + "°", 3, gy - 3)
            }

            // warn / critical reference lines
            var dash = function(on) { if (ctx.setLineDash) ctx.setLineDash(on ? [4, 4] : []) }
            var refLine = function(v, a) {
              if (v < lo || v > hi) return
              var ry = Math.round(yOf(v)) + 0.5
              dash(true)
              ctx.lineWidth = 1
              ctx.strokeStyle = Util.css(root.urgent, a)
              ctx.beginPath()
              ctx.moveTo(0, ry)
              ctx.lineTo(W, ry)
              ctx.stroke()
              dash(false)
            }
            refLine(root.warnC, 0.45)
            refLine(root.critC, 0.8)

            // keep the curve inside the plot area
            ctx.save()
            ctx.beginPath()
            ctx.rect(0, 0, W, padT + plotH + 1)
            ctx.clip()

            if (n < 2) return

            var xStep = (W - padR) / (src.historyLength - 1)
            var xs = [], ys = []
            for (var i = 0; i < n; i++) {
              xs.push((W - padR) - (n - 1 - i) * xStep)
              ys.push(yOf(h[i]))
            }

            // average line
            var ay = Math.round(yOf(src.avgTemp)) + 0.5
            dash(true)
            ctx.lineWidth = 1
            ctx.strokeStyle = Util.css(root.fg, 0.3)
            ctx.beginPath()
            ctx.moveTo(xs[0], ay)
            ctx.lineTo(W - padR, ay)
            ctx.stroke()
            dash(false)

            // smooth curve (monotone cubic: passes through every sample, no overshoot)
            var dd = [], mm = []
            for (var q = 0; q < n - 1; q++) dd.push((ys[q + 1] - ys[q]) / (xs[q + 1] - xs[q]))
            mm.push(dd[0])
            for (var q2 = 1; q2 < n - 1; q2++)
              mm.push(dd[q2 - 1] * dd[q2] <= 0 ? 0 : (dd[q2 - 1] + dd[q2]) / 2)
            mm.push(dd[n - 2])
            for (var q3 = 0; q3 < n - 1; q3++) {
              if (dd[q3] === 0) { mm[q3] = 0; mm[q3 + 1] = 0; continue }
              var ra = mm[q3] / dd[q3], rb = mm[q3 + 1] / dd[q3]
              var rs = ra * ra + rb * rb
              if (rs > 9) {
                var rt = 3 / Math.sqrt(rs)
                mm[q3] = rt * ra * dd[q3]
                mm[q3 + 1] = rt * rb * dd[q3]
              }
            }
            var trace = function() {
              ctx.moveTo(xs[0], ys[0])
              for (var j = 0; j < n - 1; j++) {
                var dx = (xs[j + 1] - xs[j]) / 3
                ctx.bezierCurveTo(xs[j] + dx, ys[j] + mm[j] * dx,
                                  xs[j + 1] - dx, ys[j + 1] - mm[j + 1] * dx,
                                  xs[j + 1], ys[j + 1])
              }
            }

            var c = root.tempColor

            // fill
            ctx.beginPath()
            trace()
            ctx.lineTo(xs[n - 1], H)
            ctx.lineTo(xs[0], H)
            ctx.closePath()
            var grad = ctx.createLinearGradient(0, padT, 0, H)
            grad.addColorStop(0, Util.css(c, 0.38))
            grad.addColorStop(1, Util.css(c, 0.0))
            ctx.fillStyle = grad
            ctx.fill()

            // line
            ctx.beginPath()
            trace()
            ctx.lineWidth = 2
            ctx.lineJoin = "round"
            ctx.lineCap = "round"
            ctx.strokeStyle = Util.css(c, 1)
            ctx.stroke()

            // max marker
            var mi = 0
            for (var m = 1; m < n; m++) if (h[m] >= h[mi]) mi = m
            if (mi !== n - 1) {
              ctx.beginPath()
              ctx.arc(xs[mi], ys[mi], 2.5, 0, Math.PI * 2)
              ctx.fillStyle = Util.css(root.col(h[mi]), 1)
              ctx.fill()
            }

            // current value: halo + dot
            ctx.beginPath()
            ctx.arc(xs[n - 1], ys[n - 1], 7, 0, Math.PI * 2)
            ctx.fillStyle = Util.css(c, 0.22)
            ctx.fill()
            ctx.beginPath()
            ctx.arc(xs[n - 1], ys[n - 1], 3.5, 0, Math.PI * 2)
            ctx.fillStyle = Util.css(c, 1)
            ctx.fill()
          }
        }

        Item {
          width: parent.width
          height: tLeft.implicitHeight

          Text {
            id: tLeft
            anchors.left: parent.left
            text: root.tempSource
              ? Math.max(1, Math.round(root.tempSource.historyLength
                  * root.tempSource.pollSec / 60)) + " min ago"
              : ""
            textFormat: Text.PlainText
            color: Util.alpha(root.fg, 0.5)
            font.family: root.fontFamily
            font.pixelSize: Math.round(root.small * 0.9)
          }
          Text {
            anchors.right: parent.right
            text: "now"
            textFormat: Text.PlainText
            color: Util.alpha(root.fg, 0.5)
            font.family: root.fontFamily
            font.pixelSize: Math.round(root.small * 0.9)
          }
        }

        Rectangle { width: parent.width; height: 1; color: Util.alpha(root.fg, 0.15) }

        // ----- stats -----
        Row {
          id: rowTop
          width: parent.width
          spacing: Style.space(8)
          readonly property int cols: 4
          readonly property real cellWidth: (width - spacing * (cols - 1)) / cols

          Repeater { model: root.statsTop; delegate: statTile }
        }
      }
    }
  }
}
