#!/usr/bin/env bash
# Prints one "label|millidegrees" line per CPU temperature sensor,
# plus "@fan|rpm" lines for fans.
# Intel: coretemp (Package + Cores), AMD: k10temp/zenpower. Fallback: thermal zones.
# Fan speeds (e.g. ThinkPad: thinkpad_acpi), one "@fan|rpm" line per fan
for f in /sys/class/hwmon/hwmon*/fan*_input; do
  [ -r "$f" ] || continue
  val=$(cat "$f" 2>/dev/null) || continue
  printf '@fan|%s\n' "$val"
done

for d in /sys/class/hwmon/hwmon*; do
  name=$(cat "$d/name" 2>/dev/null)
  case "$name" in
    coretemp|k10temp|zenpower) ;;
    *) continue ;;
  esac
  for f in "$d"/temp*_input; do
    [ -r "$f" ] || continue
    base=${f%_input}
    label=$(cat "${base}_label" 2>/dev/null || basename "$base")
    val=$(cat "$f" 2>/dev/null) || continue
    printf '%s|%s\n' "$label" "$val"
  done
  exit 0
done

for z in /sys/class/thermal/thermal_zone*; do
  type=$(cat "$z/type" 2>/dev/null)
  case "$type" in
    x86_pkg_temp|acpitz|cpu*)
      val=$(cat "$z/temp" 2>/dev/null) || continue
      printf 'Package %s|%s\n' "$type" "$val"
      ;;
  esac
done
