#!/usr/bin/env bash
# Push a location from your Mac to a USB-connected iPhone so ALL apps see it.
# Uses Apple's developer location service via the open-source pymobiledevice3 tool.
#
# One-time setup:
#   1. iPhone: Settings > Privacy & Security > Developer Mode > On. Connect by cable, tap Trust.
#   2. python3 -m pip install -U pymobiledevice3
#   3. pymobiledevice3 mounter auto-mount
#
# Every session:
#   Terminal 1:  ./locus-push.sh tunnel          (leave open; asks for your Mac password)
#   Terminal 2:  ./locus-push.sh set 40.409264 49.867092   (leave open while you want the location)
#   When done:   Ctrl+C in Terminal 2, then ./locus-push.sh clear
#
# Not tested against every pymobiledevice3 release. If a flag has changed, run
#   pymobiledevice3 developer dvt simulate-location --help
set -euo pipefail

usage() { sed -n '2,15p' "$0"; exit "${1:-1}"; }

command -v pymobiledevice3 >/dev/null 2>&1 || {
  echo "pymobiledevice3 not found. Install it: python3 -m pip install -U pymobiledevice3" >&2
  exit 1
}

cmd="${1:-}"
case "$cmd" in
  tunnel)
    sudo pymobiledevice3 remote tunneld
    ;;
  set)
    lat="${2:-}"; lon="${3:-}"
    [[ -n "$lat" && -n "$lon" ]] || usage
    awk -v a="$lat" -v b="$lon" 'BEGIN { exit !(a ~ /^-?[0-9.]+$/ && b ~ /^-?[0-9.]+$/ && a >= -90 && a <= 90 && b >= -180 && b <= 180) }' \
      || { echo "Invalid coordinate: latitude must be -90..90 and longitude -180..180." >&2; exit 1; }
    echo "Setting location to $lat, $lon. Keep this window open; press Ctrl+C to stop."
    pymobiledevice3 developer dvt simulate-location set -- "$lat" "$lon"
    ;;
  clear)
    pymobiledevice3 developer dvt simulate-location clear
    echo "Back to the real location."
    ;;
  *)
    usage 0
    ;;
esac
