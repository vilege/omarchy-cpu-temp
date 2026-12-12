.pragma library

function clamp(x, a, b) { return Math.max(a, Math.min(b, x)) }

function mix(a, b, t) {
  t = clamp(t, 0, 1)
  return Qt.rgba(a.r + (b.r - a.r) * t,
                 a.g + (b.g - a.g) * t,
                 a.b + (b.b - a.b) * t,
                 a.a + (b.a - a.a) * t)
}

function opaque(c) { return Qt.rgba(c.r, c.g, c.b, 1) }

function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

function css(c, a) {
  return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
       + Math.round(c.b * 255) + "," + (a === undefined ? c.a : a) + ")"
}

// foreground below `warn`, blending towards the theme's urgent color up to `crit`
function tempColor(t, base, urgent, warn, crit) {
  if (isNaN(t) || t <= warn) return base
  return mix(base, urgent, (t - warn) / Math.max(1, crit - warn))
}
