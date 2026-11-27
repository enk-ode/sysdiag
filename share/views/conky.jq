def pad(n): tostring | (n - length) as $k | . + (if $k <= 0 then "" else " " * $k end);
def k: if . >= 1000000 then "\(. / 1000000 * 10 | round / 10)M" elif . >= 1000 then "\(. / 1000 * 10 | round / 10)k" else tostring end;
def col: {"crit": "${color cc4444}", "warn": "${color eda870}", "error": "${color 999999}", "ok": "${color 88aa88}"}[.] // "";
def red(c): if c > 0 then "${color cc4444}\(c)${color}" else "\(c)" end;
def cell: "\(.status | col)\(.name | pad(17))${color}";
(.modules.unbound.result.data // {}) as $u
| (.modules.users.result.data."uptime-information"."user-table"."user-entry" // []) as $users
| (.modules.pf.result.data.last // []) as $pf
| (.modules.zfreight.result.data // {}) as $b
| ([.modules[] | select(.name != "stale")] | sort_by(.name)) as $all
| "${font DejaVu Sans Mono:size=6}${color1}DNS${color}  ${color1}(local_unbound)${color}",
  (if $u.series then "\($u.series.queries | k) q  \($u.series.hit_pct)% cache  \($u.series.recursion_ms)ms avg  \($u.series.blocks | red(.)) blocked   last: \($u.blocks.last[-1].name // "-")" else "unbound: ?" end),
  "", "${color1}USERS${color}",
  ($users[] | "\(.user | pad(10)) \(.tty | pad(6)) \(.idle | pad(8)) \(.command | .[0:40])"),
  "", "${color1}STATUS${color}  ${color1}(sysdiag \(.time))${color}",
  (if .status == "ok" then "${color 88aa88}all good${color}"
   else ([.modules[] | select(.status != "ok")] | sort_by(.status | rank) | reverse | .[]
         | "\(.status | col)\(.status | ascii_upcase | .[0:4])${color} \(.name): \(.result.summary // .error.message | .[0:110])") end),
  "", "${color1}MODULES${color}  ${color1}(\($all | length), green ok, yellow warn, red crit, grey error)${color}",
  ($all | [range(0; length; 4)] | map(. as $i | $all[$i:$i+4] | map(cell) | join(" ")) | .[]),
  "", "${color1}ZFREIGHT${color}",
  "last run \($b.newest.target // "-") \($b.newest.day // "-")   stream \($b.newest_stream.day // "-")   stamps \($b.series.stamps // 0)",
  "", "${color1}PFLOG${color}  ${color1}(last 40 lines)${color}",
  "${font DejaVu Sans Mono:size=5}" + ($pf | .[-40:] | map("\(.time[11:19]) \(.action[0:1]) \(.dir[0:3]) \(.if | pad(6)) \(.src) > \(.dst) \(.proto)") | join("\n")) + "${font}"
