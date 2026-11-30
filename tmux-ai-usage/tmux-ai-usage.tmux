#!/usr/bin/env bash
# tpm entry point: swaps the #{ai_usage} placeholder in the status line
# for the status script.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

placeholder='#{ai_usage}'
command="#($DIR/scripts/status.sh)"

for option in status-right status-left; do
  value=$(tmux show -gqv "$option")
  if [[ $value == *"$placeholder"* ]]; then
    tmux set -g "$option" "${value//"$placeholder"/"$command"}"
  fi
done
