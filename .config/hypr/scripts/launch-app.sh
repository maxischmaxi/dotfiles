#!/bin/bash

# Run an app in its own systemd scope under app-graphical.slice, ported from
# omarchy-launch-app. Without this every app lives in the compositor's cgroup,
# so memory pressure from one of them is accounted to (and can take down) the
# whole session.
#
# Usage: launch-app.sh [-p PROPERTY=VALUE]... [--] <command> [args...]

set -euo pipefail

properties=()

while (($# > 0)); do
  case "$1" in
    -p)
      (($# >= 2)) || exit 2
      properties+=("--property=$2")
      shift 2
      ;;
    --)
      shift
      break
      ;;
    *) break ;;
  esac
done

if (($# == 0)) || [[ -z $1 ]]; then
  echo "launch-app.sh: missing command" >&2
  exit 2
fi

# Unit names only allow a small character set; anything else becomes "_".
app_id=${1##*/}
app_id=${app_id%.desktop}
app_id=${app_id//[^A-Za-z0-9:_.]/_}
app_id=${app_id:0:64}

exec systemd-run --user --scope \
  --unit="app-Hyprland-${app_id:-app}-$$.scope" \
  --slice=app-graphical.slice \
  --collect --quiet --same-dir \
  "${properties[@]}" \
  -- "$@"
