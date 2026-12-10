# sysdiag

Modular health checks for FreeBSD hosts. Modules run from cron; a *source*
measures, an *analysis* judges; the result is one JSON report with a history
per module. Views are jq programs over the report: a mail, a conky panel,
the raw JSON.

- **A module is a YAML file.** A new topic is a new file and nothing else.
- **One format for everything.** Every module ends as an error or a result
  with status, summary, findings and data.
- **The report is a database, not a page.** Every detail is one jq query
  away.
- **The package carries nothing of a host.** Addresses, paths and
  thresholds of a host live under `/usr/local/etc/sysdiag`.

## Install

Build the package from a checkout and install it as root:

    make package
    pkg add pkg/sysdiag-<version>.pkg

sysdiag needs `go-yq` and `jq`. The wrappers of the shipped modules need
what they measure with: `monitoring-plugins` (df, load, ntp),
`smartmontools` (smart), `tpm2-tools` (tpm), `hs-pandoc` (elvboot).

| Path | Content |
|---|---|
| `/usr/local/sbin/sysdiag` | the runner |
| `/usr/local/libexec/sysdiag/` | wrappers the sources call |
| `/usr/local/share/sysdiag/modules/` | the shipped modules |
| `/usr/local/share/sysdiag/views/` | the shipped views |
| `/usr/local/share/examples/sysdiag/` | samples for cron and newsyslog |
| `/usr/local/share/bash-completion/completions/sysdiag` | completion for bash: commands, modules, views |
| `/usr/local/etc/sysdiag/` | this host: enabled modules, `expect.yml`, own views |
| `/var/db/sysdiag/` | report, last result and history per module |
| `/var/spool/sysdiag/` | stamps, lock, generated Makefile |

## First steps

    sysdiag setup mailto=you@example.org
    sysdiag available
    sysdiag enable zpool-state disk-health stale
    sysdiag run all
    sysdiag view mail

- `setup` creates the directories and writes
  `/usr/local/etc/cron.d/sysdiag` (the tick every minute, `periodic
  security` at night, the mail in the morning) and
  `/usr/local/etc/newsyslog.conf.d/sysdiag.conf`. A later `setup` without
  `mailto` or `mailfrom` keeps the address the cron entry has.
- `enable` links a shipped module into `/usr/local/etc/sysdiag/modules`
  and enables the modules it runs after. `enable all` takes every shipped
  module.
- From then on cron runs what is due: a module whose interval has passed,
  and with it the analyses that run after it, whatever their own interval.

## An example report

A host with nine modules enabled, two of them without their tool, after
`sysdiag run all`. `sysdiag list` shows every module with its last status:

    MODULE             KIND      INTERVAL COST   STATUS TIME
    df                 source          15 light  error  2026-11-28T16:46:04Z
    load               source           1 light  error  2026-11-28T16:46:04Z
    nagios-state       analysis         1 light  ok     2026-11-28T16:46:06Z
    procs              source           1 light  ok     2026-11-28T16:46:04Z
    services-state     analysis         5 light  crit   2026-11-28T16:46:05Z
    services           source           5 light  ok     2026-11-28T16:46:05Z
    stale              analysis         1 light  warn   2026-11-28T16:46:06Z
    temperature        source           1 light  ok     2026-11-28T16:46:05Z
    users              source           1 light  ok     2026-11-28T16:46:05Z

`sysdiag view mail` is what cron sends at 06:00. The first line carries the
worst status; a module that is ok takes no line:

    sysdiag myhost 2026-11-28T16:46:06Z: crit

    [error] df: /usr/local/libexec/nagios/check_disk missing
    [error] load: /usr/local/libexec/nagios/check_load missing
    [crit] services-state: service cron is not running; service syslogd is not running
        crit down: service cron is not running
        crit down: service syslogd is not running
    [warn] stale: df: missing-tool: /usr/local/libexec/nagios/check_disk missing; load: missing-tool: /usr/local/libexec/nagios/check_load missing
        warn error: df: missing-tool: /usr/local/libexec/nagios/check_disk missing
        warn error: load: missing-tool: /usr/local/libexec/nagios/check_load missing

The two sources that could not run end as `error`; the analysis `stale`
turns that into findings, `services-state` judges what `services` measured.
Everything else is one query away: `sysdiag view json | jq .modules.procs`.

## Values of a host

A module carries defaults in its `expect` block. What differs on a host is
set with `expect` and stored in `/usr/local/etc/sysdiag/expect.yml`; it
overrides the block key by key. A value is JSON (a number, `true`,
`["a","b"]`) or else a string.

    sysdiag expect services-state 'services=["pf","devd","sshd"]'
    sysdiag expect smart 'devices=["/dev/nvme0"]'
    sysdiag expect elvboot base=/home/me/.elebake/db
    sysdiag expect services-state

An upgrade replaces the shipped modules; the links and `expect.yml` stay.

## Commands

    sysdiag list                    enabled modules, last status and time
    sysdiag available               shipped modules and whether they are enabled
    sysdiag enable <module>...|all
    sysdiag disable <module>...     also forgets the data of the module; not
                                    while an enabled module runs after it,
                                    unless both are named; a refusal exits 1
    sysdiag expect <module> [key=value...]
    sysdiag describe <module>       the module as JSON, host values merged in
    sysdiag check <module>          run once, print, store nothing
    sysdiag run <module>|all
    sysdiag tick                    what is due (cron)
    sysdiag view <view>             mail, json, conky, conky-status, ...
    sysdiag history <module> [n]
    sysdiag forget <module>
    sysdiag setup [mailto=<address>] [mailfrom=<address>] [events=<socket>|<host>:<port>|none]
    sysdiag version

`enable`, `disable`, `expect` with values, `check`, `run`, `tick`, `forget`
and `setup` need root; `view` and `history` read the database, which root
and the group wheel can read.

`sysdiag help` prints the same with the module format. The manual page
`sysdiag(8)` is [docs/sysdiag.8.md](docs/sysdiag.8.md); `make manpage` renders it.

## Events

    sysdiag setup events=/var/run/log

writes `/usr/local/etc/sysdiag/events`. From then on every stored run is
also written to the syslog socket of that path (the socket is named, never
assumed: a log service may keep one for root alone and trust what comes
from it), as lines of tab separated fields under two tags
(`events=<host>:<port>` sends them to a syslog receiver over UDP instead,
which can lose a line when the receiver is not listening):

| Tag | Fields |
|---|---|
| `sysdiag-run` | time, module, kind, status, duration (s), summary |
| `sysdiag-finding` | time, module, level, key, text; one line per finding |

Time and module of a finding name its run. An error has the status `error`
and `<code>: <message>` as its summary. The receiver puts the lines where
it likes: an rsyslog with a template per tag inserts them into two tables
of a database, typed, without parsing JSON. The data of a run stays in the
report and the history of the host. `setup events=none` ends the delivery.

## Shipped modules

Sources and the analyses over them:

| Sources | Analyses |
|---|---|
| `disk` | `disk-health`, `trend-arc` |
| `zpool` | `zpool-state` |
| `zfs`, `procs`, `users`, `temperature` | |
| `df`, `load`, `ntp` (Nagios plugins) | `nagios-state` |
| `services` | `services-state` |
| `pf`, `unbound` | `pf-drops`, `unbound-blocks`, `net-pressure` |
| `security-log` | `security-findings` |
| `smart` | |
| `efi` | `efi-state` |
| `tpm` | `tpm-state` |
| `elvboot` | `elvboot-state` |
| `vpn-switch` | `vpn-state` |
| `zfreight`, `zrepl` | `zfreight-age` |
| | `stale` (modules that failed or fell silent) |

`sysdiag available` lists them with their descriptions.

## Own modules and views

A file `/usr/local/etc/sysdiag/modules/<name>.yml` owned by root and not
writable by group or others is a module of this host; a file `/usr/local/etc/sysdiag/views/<view>.jq` is a
view of this host and wins over a shipped view of the same name. The
format is in [docs/MODULES.md](docs/MODULES.md).

## License

BSD 2-Clause, see [LICENSE](LICENSE).
