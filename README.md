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
    sysdiag setup [mailto=<address>] [mailfrom=<address>] [events=<host>:<port>|none]
    sysdiag version

`enable`, `disable`, `expect` with values, `check`, `run`, `tick`, `forget`
and `setup` need root; `view` and `history` read the database, which root
and the group wheel can read.

`sysdiag help` prints the same with the module format. The manual page
`sysdiag(8)` is [docs/sysdiag.8.md](docs/sysdiag.8.md); `make manpage` renders it.

## Events

    sysdiag setup events=127.0.0.1:5514

writes `/usr/local/etc/sysdiag/events`. From then on every stored run is
also sent to the syslog receiver at that address over UDP, as lines of tab
separated fields under two tags:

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
