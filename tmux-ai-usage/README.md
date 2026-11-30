# tmux-ai-usage

Shows the quota usage of every [ai-usagebar](https://github.com/akitaonrails/ai-usagebar)
account in the tmux status line.

```
private 5h 12% 7d 56% fable 55% │ globogate 5h 6% 7d 18% fable 35%
```

The account list is not configured here. Every account ai-usagebar reports
gets a segment, so adding an account to `~/.config/ai-usagebar/config.toml`
is enough. Accounts without any usage are hidden until they are used.

## Requirements

`ai-usagebar`, `jq`, `flock`, bash 4.2+

## Install

Put the placeholder into the status line, then load the plugin after it:

```tmux
set -g status-right "#{ai_usage} %H:%M"
run-shell /path/to/tmux-ai-usage/tmux-ai-usage.tmux
```

## Options

| Option | Default | Meaning |
|---|---|---|
| `@ai-usage-interval` | `300` | seconds between fetches |
| `@ai-usage-show-idle` | `off` | `on` also shows accounts at 0% everywhere |
| `@ai-usage-max-metrics` | `3` | quota windows shown per account |
| `@ai-usage-warn` | `70` | percent from which a value turns yellow |
| `@ai-usage-crit` | `90` | percent from which a value turns red |
| `@ai-usage-separator` | ` │ ` | text between accounts |
| `@ai-usage-label-style` | `bold` | tmux style of the account name |

## Reading the line

- `5h`, `7d`: the quota window a percentage belongs to. A second quota over
  the same window is named by its label (`fable`).
- red `!` after an account: ai-usagebar reported an error or stale data.
- red `?` at the end: no successful fetch for three intervals.

`scripts/refresh.sh` forces a fetch.
