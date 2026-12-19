#!/bin/bash
# Context bar | cost | model | 5h and 7d subscription usage (rate_limits is absent for API-key users
# and until the first response of a session, so each part is optional).
input=$(cat)
pct=$(echo "$input" | jq -r '.context_window.used_percentage // 0 | floor')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
model=$(echo "$input" | jq -r '.model.display_name')
five=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
week=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
week_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

filled=$((pct / 10))
[ "$filled" -gt 10 ] && filled=10
bar=''
for i in 1 2 3 4 5 6 7 8 9 10; do
  if [ "$i" -le "$filled" ]; then bar="${bar}█"; else bar="${bar}░"; fi
done

printf '%s %s%% | $%.2f | %s' "$bar" "$pct" "$cost" "$model"

usage=''
[ -n "$five" ] && usage="5h $(printf '%.0f' "$five")%"
if [ -n "$week" ]; then
  usage="${usage:+$usage }7d $(printf '%.0f' "$week")%"
  # Day of the week the weekly window resets, e.g. "(Mon)".
  [ -n "$week_reset" ] && usage="$usage ($(date -r "$week_reset" '+%a'))"
fi
[ -n "$usage" ] && printf ' | %s' "$usage"
echo
