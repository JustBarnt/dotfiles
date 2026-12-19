# Claude Code statusline for Windows (PowerShell). Same output as statusline.sh:
#   context bar | cost | model | 5h and 7d subscription usage
# rate_limits is absent for API-key users and until a session's first response, so each part is optional.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$raw = [Console]::In.ReadToEnd()
$d = $raw | ConvertFrom-Json

$pct = [math]::Floor([double]($d.context_window.used_percentage ?? 0))
$cost = [double]($d.cost.total_cost_usd ?? 0)
$model = $d.model.display_name

$filled = [math]::Min([math]::Floor($pct / 10), 10)
$bar = ('█' * $filled) + ('░' * (10 - $filled))

$line = '{0} {1}% | ${2:N2} | {3}' -f $bar, $pct, $cost, $model

$parts = @()
$five = $d.rate_limits.five_hour.used_percentage
$week = $d.rate_limits.seven_day.used_percentage
if ($null -ne $five) { $parts += ('5h {0:N0}%' -f [double]$five) }
if ($null -ne $week) {
  $text = '7d {0:N0}%' -f [double]$week
  $reset = $d.rate_limits.seven_day.resets_at
  if ($null -ne $reset) {
    $text += ' (' + [DateTimeOffset]::FromUnixTimeSeconds([long]$reset).LocalDateTime.ToString('ddd') + ')'
  }
  $parts += $text
}
if ($parts.Count -gt 0) { $line += ' | ' + ($parts -join ' ') }
Write-Output $line
