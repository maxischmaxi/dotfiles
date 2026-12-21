# Turns `ai-usagebar usage --json` into one tmux status string.
# One segment per account; the account list comes from the JSON alone.

# 18000 -> "5h", 604800 -> "7d"
def window_tag:
  if . == null then null
  elif . % 86400 == 0 then "\(. / 86400)d"
  elif . % 3600 == 0 then "\(. / 3600)h"
  else "\(. / 60 | floor)m"
  end;

def first_word: (.label // "") | ascii_downcase | split(" ")[0];

def escape: gsub("#"; "##");

def percent_style:
  if . >= $crit then "fg=red" elif . >= $warn then "fg=yellow" else "default" end;

[ .entries[]?
  | . as $entry
  | (($entry.id // "") | tostring | split("@")) as $id
  | (($id[1] // $id[0] // "?") | escape) as $name
  | [ $entry.metrics[]? | select(.headline == "percent" and .percent != null) ] as $metrics
  | ($entry.error != null) as $failed
  | if ($metrics | length) == 0 and ($failed | not) then empty
    elif ($failed | not) and ($show_idle | not) and ([$metrics[].percent] | max) == 0 then empty
    else
      ( reduce $metrics[:$max][] as $metric ({seen: [], parts: []};
          ($metric.window_secs | window_tag) as $window
          # a second metric over the same window is named by its label instead
          | (if $window == null or (.seen | index($window)) != null
             then ($metric | first_word | escape) else $window end) as $tag
          | .seen += [$window]
          | .parts += ["\($tag) #[\($metric.percent | percent_style)]\($metric.percent)%#[default]"]
        ) | .parts
      ) as $parts
      | (if $failed or $entry.stale == true then ["#[fg=red]!#[default]"] else [] end) as $flag
      | (["#[\($label_style)]\($name)#[default]"] + $parts + $flag) | join(" ")
    end
] | join($sep)
