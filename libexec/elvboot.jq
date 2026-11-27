def inl:
  if type == "array" then map(inl) | join("")
  elif type == "object" then
    if .t == "Str" then .c
    elif .t == "Space" or .t == "SoftBreak" or .t == "LineBreak" then " "
    elif .t == "Code" then .c[1]
    elif .t == "Span" or .t == "Link" then (.c[1] | inl)
    elif .t == "Strong" or .t == "Emph" or .t == "Strikeout" then (.c | inl)
    elif .t == "Para" or .t == "Plain" then (.c | inl)
    else "" end
  else "" end;
def spans(cls): [.. | objects | select(.t == "Span" and (.c[0][1] | index(cls)))] | map(.c[1] | inl);
reduce .blocks[] as $b ({path: [], sections: []};
  if $b.t == "Header" then
    ($b.c[0]) as $lv | .path = (.path[0:($lv - 1)] + [($b.c[2] | inl)]) | .sections += [{section: (.path | join(" / ")), level: $lv, lines: []}]
  elif $b.t == "BulletList" then
    ($b.c | map({text: (map(inl) | join(" ")), fail: (spans("fail") | length), pass: (spans("pass") | length)})) as $items
    | .sections[-1].lines += $items
  elif $b.t == "Para" or $b.t == "Plain" then
    .sections[-1].lines += [{text: ($b | inl), fail: ($b | spans("fail") | length), pass: ($b | spans("pass") | length)}]
  else . end)
| .sections as $s
| { stage: $stage,
    title: ($s[0].section // ""),
    sections: ($s | map(select(.level > 1))),
    fails: [$s[] | .section as $sec | .lines[] | select(.fail > 0) | {section: $sec, text}],
    passes: ([$s[] | .lines[] | .pass] | add // 0),
    freeze: ($fr | split("\n") | map(select(length > 0 and (startswith("#") | not)))),
    witnesses: ($wi | split("\n") | map(select(startswith("#   ")) | sub("^#   "; ""))),
    series: { fails: ([$s[] | .lines[] | select(.fail > 0)] | length), freeze: ($fr | split("\n") | map(select(length > 0 and (startswith("#") | not))) | length) } }
