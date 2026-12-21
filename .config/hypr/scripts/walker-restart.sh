#!/bin/bash

# Restart walker and its data provider — needed after a config or theme edit,
# and what walker's own "Restart Walker" emergency entry calls.

pkill -x walker
pkill -x elephant
# the new service exits right away while the old one still owns the name
for _ in $(seq 1 40); do
  pgrep -x walker >/dev/null || pgrep -x elephant >/dev/null || break
  sleep 0.05
done
setsid elephant >/dev/null 2>&1 &
setsid env GSK_RENDERER=cairo walker --gapplication-service >/dev/null 2>&1 &
