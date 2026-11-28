# Modules, the report and views

## A module

A module is a YAML file `<name>.yml`. The runner accepts it only if it is
owned by root or by the caller and not writable by group or others.

| Key | Meaning |
|---|---|
| `name` | must equal the file name |
| `kind` | `source` or `analysis` |
| `description` | one line |
| `interval` | minutes between two runs by the tick; `0`: none, see *The tick* |
| `command` | source: an sh line |
| `filter` | analysis: a jq program over the report |
| `after` | modules that must have run before; this module runs again whenever one of them has run; an analysis gets their history |
| `expect` | free form values; the host overrides them with `sysdiag expect` |
| `timeout` | source: seconds, default 60 |
| `cost` | source: `light` or `heavy` (heavy runs with `nice 19`) |
| `history` | `slim` (status, summary, findings, series) or `full` |

## A source measures

    name: zpool
    kind: source
    description: Pools, vdevs, error counters, last scrub
    interval: 5
    command: zpool status -j

- The command runs in an empty temporary directory with `LC_ALL=C`; the
  effective `expect` block is in `SYSDIAG_EXPECT` as JSON.
- stdout is exactly one JSON object: `{"error": {code, message, detail}}`,
  or `{"result": {"data": ...}}`, or just the data.
- Exit 124 becomes the error `timeout`, 127 `missing-tool`, any other
  non-zero exit `exit`; output that is not one JSON object becomes
  `invalid-output`.
- A source does not judge. Its status is `ok` or `error`; a status other
  than `ok` in its result is the error `invalid-output`, a summary or
  findings in it are dropped.
- What the history shall keep in `slim` mode goes into `data.series`, a
  flat object of numbers.

A source that needs more than one line is a wrapper in
`/usr/local/libexec/sysdiag` (`${SYSDIAG_LIBEXEC}` in the command). A
wrapper sources `common` for `err <code> <message> [detail-json]` and
`need <tool> [package]`.

## An analysis judges

    name: zfreight-age
    kind: analysis
    description: Age of the last completed zfreight run
    interval: 30
    after: [zfreight]
    expect:
      max_hours: 30
    filter: |
      .modules.zfreight.result.data as $d
      | finish(
          (if $d.newest_close == null
           then [{level: "crit", key: "never", text: "no completed run yet", ref: ".runs"}]
           else [] end);
          {newest_close: $d.newest_close})

The filter runs over the report and sees

- `$expect`, the effective expect block,
- `$now`, the time of the run (ISO 8601, UTC),
- `$history`, an object with the history of every `after` module, oldest
  first,
- `$modules`, all enabled module files,
- `finish(findings; data)`, which derives status and summary: the status
  is the worst level of the findings (`ok` without findings), the summary
  joins the texts of that level.

A finding is `{level, key, text, ref}` with level `warn` or `crit`; `key`
is stable and names the kind of finding, `ref` is a jq path into the data.
An `after` module that has no output or is not `ok` makes the analysis end
with the error `stale-input`. `timeout` and `cost` do not apply to an
analysis.

## The report

`/var/db/sysdiag/report.json`, rewritten after every run:

    { "schema": 2, "host": "...", "time": "...", "status": "ok|warn|crit|error",
      "modules": { "<name>": {
          "name", "kind", "source", "time", "duration", "interval", "cost",
          "status",
          "result": { "status", "summary", "findings", "data" }   or
          "error":  { "code", "message", "detail" } } } }

The status of the report is the worst status of its modules. Beside it lie
`modules/<name>.json` (the last result) and `history/<name>.ndjson` (one
line per run, rotated by newsyslog). A change of status goes to syslog
with the tag `sysdiag`.

## A view

A view is a jq program `<view>.jq` that turns the report into text; it can
use `rank` and `worst`. `sysdiag view <view>` prints its lines.

    "sysdiag \(.host) \(.time): \(.status)", "",
    (.modules[] | select(.status != "ok")
     | "[\(.status)] \(.name): \(.result.summary // .error.message)")

## The tick

cron calls `sysdiag tick` every minute. The tick removes the stamps of the
modules that are due, generates a Makefile from the `after` relations in
`/var/spool/sysdiag` and runs it under a lock; a tick that finds the lock
held ends quietly.

A stamp is set by every stored run. The tick runs a module whose stamp is
missing, older than its interval, or older than the stamp of a module it
names in `after`:

- A module with the interval 0 runs once at the tick after `enable` or
  `forget`, and from then on only with `sysdiag run` or after one of its
  `after` modules.
- An analysis runs as often as the modules it runs after, even if its own
  interval has not passed: `trend-arc` (15) runs every minute after `disk`
  (1).
