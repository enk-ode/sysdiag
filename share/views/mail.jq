"sysdiag \(.host) \(.time): \(.status)", "",
(.modules[] | select(.status != "ok")
 | "[\(.status)] \(.name): \(.result.summary // .error.message)",
   (.result.findings[]? | "    \(.level) \(.key): \(.text)"))
