def col: {"crit": "${color cc4444}", "warn": "${color eda870}", "error": "${color 999999}"}[.] // "";
if .status == "ok" then "${color 88aa88}all good${color}  \(.time)"
else [.modules[] | select(.status != "ok")] | sort_by(.status | rank) | reverse | .[]
  | "\(.status | col)\(.status | ascii_upcase | .[0:4])${color} \(.name): \(.result.summary // .error.message)" end
