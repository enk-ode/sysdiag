% SYSDIAG(8) sysdiag | System Manager's Manual
%
% November 27, 2026

# NAME

sysdiag - modular health checks: modules measure and judge, one JSON report

# SYNOPSIS

**sysdiag** *command* [*arguments*]

**sysdiag setup** [**mailto**=*address*] [**mailfrom**=*address*] [**events**=*socket* | **events**=*host*:*port* | **events=none**]

**sysdiag enable** *module*... | **all**

**sysdiag expect** *module* [*key*=*value*...]

**sysdiag run** *module* | **all**

**sysdiag view** *view*

**sysdiag complete** *word*...

**sysdiag help**

# DESCRIPTION

**sysdiag** runs *modules* from cron and keeps what they return. A module
is a YAML file. A *source* measures: it runs a command and returns data. An
*analysis* judges: it is a jq program over the report and returns findings
with a level. Every run ends as an error or as a result with status,
summary, findings and data. The last result of every module forms one JSON
*report*; every run is appended to a *history* per module. A *view* is a jq
program that turns the report into text: a mail, a panel for conky, the raw
JSON.

The package carries nothing of a host. Which modules run on a host, the
values they are judged against and the views of the host live under
`/usr/local/etc/sysdiag`; results live under `/var/db/sysdiag`, stamps and
the lock under `/var/spool/sysdiag`.

**sysdiag** needs `yq` (the package go-yq) and `jq`. The wrappers of the
shipped sources need the tools they measure with.

Called without a command, **sysdiag** prints its help.

# SOURCES

<https://github.com/enk-ode/sysdiag> (BSD-2-Clause).

# COMMANDS

**list**
:   Print the enabled modules, one line each: name, kind, interval, cost,
    last status and the time of the last run. A module that has not run
    shows `-` for both.

**available**
:   Print the shipped modules and the modules of this host with kind, state
    and description. The state is `enabled` (a link to the shipped module),
    `local` (a file of this host) or `-` (shipped, not enabled).

**enable** *module*... | **all**
:   Link the shipped modules into the module directory, and with each the
    modules it names in `after`. **all** takes every shipped module. A
    regular file of the same name in the module directory is a module of
    this host and is kept. Needs root.

**disable** *module*...
:   Remove the modules from the module directory together with their last
    result, stamp and history, and rebuild the report. A module that an
    enabled module names in `after` is not disabled, unless that module is
    disabled in the same call, in any order; a refusal is said on stderr
    and the command exits 1 after disabling the rest. A file of this host
    is removed as well, with a note. Needs root.

**expect** *module* [*key*=*value*...]
:   Without a value: print the expect values of the module as JSON with
    three keys, `module` (the block in the module file), `host` (the values
    of this host) and `effective` (the block with the host values laid over
    it). With values: store each *key*=*value* for the module in the expect
    file; this needs root. A value that parses as JSON is stored as JSON (a
    number, `true`, `["a","b"]`), anything else as a string. The module
    need not be enabled; it must exist as a shipped module or as a module
    of this host.

**describe** *module*
:   Print an enabled module as JSON with the expect values of this host
    merged in. The module file must be owned by root or by the caller.

**check** *module*
:   Validate the module, run it once and print the result as it would be
    stored. Nothing is stored. Needs root.

**run** *module* | **all**
:   Run the module now, store the result, append it to the history, set
    the stamp and rebuild the report. **all** runs every enabled module:
    sources first, then analyses that name modules in `after`, then the
    other analyses. A module that cannot be run is reported on standard
    error and the others continue. Needs root.

**tick**
:   Run what is due. cron calls this every minute. See *The tick* below.
    Needs root.

**view** *view*
:   Print the view *view* over the report. The report is readable by root
    and the group wheel.

**history** *module* [*n*]
:   Print the last *n* lines of the history file of the module, 20 if *n*
    is not given. Rotated history files are not read. The history is
    readable by root and the group wheel.

**forget** *module*
:   Remove the last result, the stamp and the history of the module and
    rebuild the report. The module file stays. Needs root.

**setup** [**mailto**=*address*] [**mailfrom**=*address*] [**events**=*socket* | **events**=*host*:*port* | **events=none**]
:   Prepare this host: create the directories for modules, views, the
    database and the spool; write `/usr/local/etc/cron.d/sysdiag` from the
    cron sample, preceded by `MAILTO` and `MAILFROM` lines; an address
    that is not given is taken from the cron entry already there; install `/usr/local/etc/newsyslog.conf.d/sysdiag.conf`.
    **events**=*socket* and **events**=*host*:*port* write the events file, **events=none**
    removes it; without either the file stays as it is. The cron and
    newsyslog entries are rewritten on every call. Needs root.

**complete** *word*...
:   Print what may stand in place of the last *word*, one a line: the
    commands, the modules, the views, the names of the values of
    **setup**. `completion/sysdiag.bash` asks this at every Tab.

**version**
:   Print the version. A packaged **sysdiag** prints the package version
    and the commit, a checkout prints `development`.

**help**, **-h**, **\-\-help**
:   Print the commands, the module format and the paths in effect.

# MODULES

A module is a file *name*`.yml` in the module directory. It is read only
if it is owned by root or by the caller and not writable by group or
others; a module that fails this test is skipped with a message.
**enable** places a link to a shipped module there; a regular file there
is a module of this host.

Keys of a module:

**name**
:   Required. Must equal the file name without `.yml`.

**kind**
:   Required. `source` or `analysis`.

**description**
:   Required. One line.

**interval**
:   Required. A number of minutes between two runs by the tick. See *The
    tick* for the interval 0.

**command**
:   Required for a source. One sh(1) line.

**filter**
:   Required for an analysis. A jq program over the report.

**after**
:   A list of enabled modules that run before this one. This module runs
    again whenever one of them has run. An analysis gets their history.

**expect**
:   Free form values of the module, its defaults. See *Expect values*.

**timeout**
:   Seconds a source command may run, 60 by default. After the timeout the
    command gets SIGTERM and five seconds later SIGKILL.

**cost**
:   `light` (the default) or `heavy`. A heavy source command runs with
    `nice -n 19`.

**history**
:   `slim` (the default) or `full`. See *Report and history*.

**priority**
:   `user.notice` (the default) or `security.info`: the syslog priority of
    every line the module's runs write (see *Report and history* and
    EVENTS). A module whose summary names what only root may read (the
    claims of a boot that failed) takes `security.info`: FreeBSD's
    syslog.conf keeps that out of `/var/log/messages` (0644) and in
    `/var/log/security` (0600).

A module with a missing required key, an unknown value for `kind`, `cost`,
`history` or `priority`, a name that differs from its file or an `after` entry that is
not an enabled module is invalid and does not run.

## A source

The command runs through `sh -c` in an empty temporary directory, with
`LC_ALL=C`, `TMPDIR` set to that directory and the effective expect block
as JSON in `SYSDIAG_EXPECT`. A command that needs more than one line is a
wrapper in `/usr/local/libexec/sysdiag`, written as
`${SYSDIAG_LIBEXEC}/`*wrapper* in the module. A wrapper sources the file
`common` there for two functions: `err` *code* *message* [*detail-json*]
prints an error object and ends the wrapper, `need` *tool* [*package*]
ends it with the error `missing-tool` if the tool is not found.

Standard output must hold exactly one JSON value. It is read as follows:

- An object with the single key `error` holding `code` and `message` as
  strings and an optional `detail` is the error of the run.
- An object with the single key `result` holding `data` is a result; its
  data is kept. A source does not judge: a status other than `ok` in it is
  the error `invalid-output`, and a summary or findings in it are
  dropped: summary and findings of a source are always empty.
- Any other single value is the data of a result, if the command ended
  with 0.

Errors the runner assigns:

**timeout**
:   The command ended with 124: the timeout expired.

**missing-tool**
:   The command ended with 127.

**exit**
:   The command ended with another non-zero status and standard output
    held neither an error object nor a result object.

**invalid-output**
:   Standard output held no JSON, more or less than one value, an
    incomplete error object, a result next to other keys or without data,
    or a source that judges.

The status of a source is `ok` or `error`. Numbers the slim history shall
keep go into `data.series`, a flat object.

## An analysis

The filter runs with jq over the report as it stands at that moment. It
sees:

**\$expect**
:   The effective expect block of the module.

**\$now**
:   The time of the run, ISO 8601 in UTC.

**\$history**
:   An object with one key per `after` module: the history of that module
    as an array, oldest first, rotated files included.

**\$modules**
:   All enabled modules as an array, expect values of this host merged in.

**finish**(*findings*; *data*)
:   Builds the result: the status is the worst level among the findings,
    `ok` without findings; the summary joins the texts of the findings of
    that level, separated by a semicolon and a blank.

**rank**, **worst**
:   The order of the levels, and the worst of an array of levels.

A finding is an object with `level` (`warn` or `crit`), `key` (stable,
names the kind of finding), `text` and `ref` (a jq path into the data).

The filter must return exactly one value: what `finish` returns, or an
object with the single key `result`, or an object with the single key
`error`. Anything else, and a filter that fails, is the error `filter`.
If an `after` module has no stored result or its status is not `ok`, the
filter does not run and the analysis ends with the error `stale-input`.
`timeout` and `cost` do not apply to an analysis.

# EXPECT VALUES

A module carries defaults in its `expect` block. Values of a host never go
into a module file: **expect** writes them to the expect file,
`/usr/local/etc/sysdiag/expect.yml`, one object per module. At every run
the values of the host are laid over the block of the module key by key.
A source reads the effective block from `SYSDIAG_EXPECT`, an analysis from
`$expect`. The expect file must be owned by root or by the caller and not
writable by group or others. An upgrade of the package replaces the shipped modules;
the links and the expect file stay.

# REPORT AND HISTORY

The report is `/var/db/sysdiag/report.json`, rebuilt after every stored
run:

    { "schema": 2, "host": "...", "time": "...", "status": "...",
      "modules": { "<name>": {
          "name", "kind", "source", "time", "duration", "interval", "cost",
          "status",
          "result": { "status", "summary", "findings", "data" }   or
          "error":  { "code", "message", "detail" } } } }

`source` is the path of the module file, `duration` is in seconds. The
status of a module is `ok`, `warn`, `crit` or `error`. The status of the
report is the worst status of its modules in the order `ok`, `error`,
`warn`, `crit`.

Beside the report lie `modules/`*name*`.json`, the last result of each
module, and `history/`*name*`.ndjson`, one line per run. With `history:
slim` a line holds name, time, status, summary, findings, error and
`data.series`; with `history: full` it holds the whole result. newsyslog(8)
rotates the history files with the entry **setup** installs.

Every stored run writes a line *name* *status* *duration* to syslog with
the tag `sysdiag` and the module's `priority`; a change of status writes a
second line with the old status, the new status and the summary or the
error message.

# THE TICK

**sysdiag tick** removes the stamp of every module whose interval is
greater than 0 and whose stamp is older than the interval less 30 seconds.
It then writes a Makefile into the spool directory, one target per stamp
with the stamps of the `after` modules as prerequisites, and runs it with
make(1) under a lock. A tick that finds the lock held ends quietly with 0.
The recipe of a target is `sysdiag run` *module*, which sets the stamp.

What follows from this:

- A module without a stamp runs at the next tick, whatever its interval.
  A module with the interval 0 therefore runs once by the tick after it is
  enabled or forgotten, and from then on only by **run** or after one of
  its `after` modules.
- A module runs again as soon as the stamp of one of its `after` modules
  is newer than its own, even if its own interval has not passed. An
  analysis therefore runs as often as the modules it runs after:
  **trend-arc** and **net-pressure** run every minute.
- A module that is invalid sets no stamp and is tried again at every tick.

# VIEWS

A view is a jq program *view*`.jq` that turns the report into lines of
text; **view** runs it with `jq -r`. It can use `rank` and `worst`. A view
in `/usr/local/etc/sysdiag/views` wins over a shipped view of the same
name in `/usr/local/share/sysdiag/views`.

Shipped views:

**mail**
:   A line with host, time and status, then every module that is not `ok`
    with its summary or error message and its findings. The cron entry
    sends it every morning.

**json**
:   The report itself.

**conky**
:   A panel for conky: resolver, users, status, all modules, the backup,
    the pf log.

**conky-status**
:   The modules that are not `ok`, worst first, with conky colours.

**conky-pf**
:   The last 20 lines of the pf log.

**disk-arc**
:   One line: size and hit rate of the ZFS ARC.

**disk-pool**
:   One line: allocated and total space of the pool `zroot`.

# EVENTS

With an events file, every stored run is also written to syslog with
logger(1). The file holds one line and is written by **setup**:
the absolute path of a syslog socket of this host (**events**=*socket*,
`/var/run/log`, or the socket a log service keeps for root alone); or
*host*`:`*port* (**events**=*host*:*port*) for a syslog receiver over UDP,
which can lose a line when the receiver is not listening. The socket is
named, never assumed: which socket syslog(3) takes is the choice of the
system. A line the socket or the receiver refuses is reported under the
tag `sysdiag`, and so is an events file that names neither. A run is
written as lines of tab separated fields, with the module's `priority`,
under two tags:

**sysdiag-run**
:   time, module, kind, status, duration in seconds, summary. For an error
    the status is `error` and the summary is
    `<code>: <message>`.

**sysdiag-finding**
:   time, module, level, key, text. One line per finding; time and module
    name the run.

Tabs and line breaks inside a field are replaced by a blank. A failed
delivery does not fail the run. The data of a run is not sent; it stays in
the report and the history. **setup events=none** ends the delivery.

# SHIPPED MODULES

Sources, with the interval in minutes:

**df** (15), **load** (1), **ntp** (15)
:   Nagios plugins through the wrapper `nagios`: free space on `/`, load
    per core, clock offset against the local ntpd. Need
    monitoring-plugins.

**disk** (1)
:   Disk throughput and latency from iostat(8), the ZFS ARC.

**efi** (60)
:   UEFI boot order and entries, Secure Boot, Setup Mode.

**elvboot** (15)
:   The latest boot from the report of elvboot, the freeze mark, the
    witness receipts. Expect: `stage` (`daily-v1`), `command`
    (`/usr/local/bin/elvboot`), `base` (the database, unset). Needs pandoc.

**pf** (1)
:   pf status, states, counters, the last logged packets, the top sources
    of dropped packets. Needs tcpdump(1).

**procs** (1)
:   Processes with CPU and memory.

**security-log** (60)
:   `/var/log/daily-security.log`, the log of `periodic security` that the
    cron entry writes, by section.

**services** (5)
:   The enabled rc(8) services and whether they run.

**smart** (30, heavy)
:   SMART per disc. Expect: `devices`, a list; without it the discs
    smartctl finds by a scan. Needs smartmontools.

**temperature** (1)
:   Temperatures from sysctl(8), CPU and ACPI.

**tpm** (15, heavy, full history)
:   PCR values, persistent and NV handles, lockout, clock and reset
    counters, firmware. Needs tpm2-tools.

**unbound** (1)
:   Queries and cache of the local unbound, blocklist hits from its log.

**users** (1)
:   Logged-in users, load, uptime.

**vpn-switch** (1)
:   State, interface and peers of vpn-switch. Expect: `base` (the
    database, unset). Needs wg(8).

**zfreight** (30)
:   The stamps of the zfreight(8) run. Expect: `status`
    (`/var/spool/zfreight/jobs/status`).

**zfs** (15), **zpool** (5), **zrepl** (15)
:   Datasets with usage; pools, vdevs, error counters, last scrub; zrepl
    jobs and replication state.

Analyses, with the interval, the modules they run after and their expect
defaults:

**disk-health** (1, after disk)
:   Latency, load and ARC hit rate against thresholds. `latency_ms` 50,
    `busy_pct` 95, `arc_hit_pct` 80.

**trend-arc** (15, after disk)
:   The ARC hit rate now against the mean of the history. `drop_pct` 10,
    `min_samples` 20.

**zpool-state** (5, after zpool)
:   A pool that is not ONLINE, error counters, a scrub that runs or is
    old. `scrub_max_days` 35.

**nagios-state** (1)
:   The verdicts of the Nagios checks as findings.

**services-state** (5, after services)
:   Expected services that do not run. `services` `[cron, devd, syslogd]`.

**pf-drops** (1, after pf)
:   Dropped packets of the last 15 minutes against a threshold.
    `threshold_15m` 500.

**unbound-blocks** (1, after unbound)
:   Blocklist hits against a threshold, the cache hit rate.
    `threshold_day` 500, `hit_pct` 20.

**net-pressure** (5, after pf and unbound)
:   Addresses that pf drops and that resolve blocked names at the same
    time.

**security-findings** (60, after security-log)
:   Vulnerable packages, login failures, checksums, setuid, the age of the
    log. `max_age_hours` 30.

**efi-state** (60, after efi)
:   Network boot entries in the boot order, Secure Boot off, Setup Mode
    on. `forbidden` (a regular expression), `fixed` `[]`, `secure_boot`
    `true`.

**tpm-state** (15, after tpm)
:   Changes of the TPM against the previous run and against the expected
    handles. `persistent` `[]`, `nv` `[]`, `max_failed_tries` 0.

**elvboot-state** (15, after elvboot)
:   Failed claims or a broken chain in the latest boot, a standing freeze
    mark, missing witnesses.

**vpn-state** (1, after vpn-switch)
:   The VPN is not connected, or no handshake for too long. `required`
    `true`, `max_handshake_s` 3600.

**zfreight-age** (30, after zfreight)
:   The age of the last completed zfreight run, runs broken off since.
    `max_hours` 30, `grace_hours` 2.

**stale** (1)
:   Modules with an error, without a result, or silent for more than two
    intervals.

**sysdiag available** prints the list of the installed version.

# FILES

`/usr/local/sbin/sysdiag`
:   The runner.

`/usr/local/libexec/sysdiag/`
:   The wrappers the shipped sources call, and `common`.

`/usr/local/share/sysdiag/modules/`, `/usr/local/share/sysdiag/views/`
:   The shipped modules and views.

`/usr/local/share/examples/sysdiag/`
:   `cron.d.sample` and `newsyslog.conf.sample`, read by **setup**.

`/usr/local/share/doc/sysdiag/`
:   README.md and MODULES.md.

`/usr/local/etc/sysdiag/modules/`
:   The modules of this host: links to shipped modules, own files.

`/usr/local/etc/sysdiag/views/`
:   The views of this host.

`/usr/local/etc/sysdiag/expect.yml`
:   The expect values of this host.

`/usr/local/etc/sysdiag/events`
:   Where events go: the path of a syslog socket, or host and port of a
    syslog receiver.

`/usr/local/etc/cron.d/sysdiag`
:   The tick every minute, `periodic security` at 03:31 into
    `/var/log/daily-security.log`, the view `mail` at 06:00.

`/usr/local/etc/newsyslog.conf.d/sysdiag.conf`
:   Rotation of the history files: daily at midnight, seven files,
    compressed.

`/var/db/sysdiag/`
:   `report.json`, `modules/`*name*`.json`, `history/`*name*`.ndjson`.
    Mode 0750, the files 0640.

`/var/spool/sysdiag/`
:   `jobs/`*name* (the stamps), `lock`, the generated `Makefile`,
    `modules.json` (a cache of the module files), `tmp/` (the working
    directories of running modules).

# ENVIRONMENT

Every path can be set from the environment; the defaults are given.

`SYSDIAG_PREFIX`
:   `/usr/local`. The following defaults derive from it.

`SYSDIAG_ETC`
:   `${SYSDIAG_PREFIX}/etc/sysdiag`.

`SYSDIAG_MODULE_DIR`
:   `${SYSDIAG_ETC}/modules`.

`SYSDIAG_VIEW_DIR`
:   `${SYSDIAG_ETC}/views`.

`SYSDIAG_EXPECT_FILE`
:   `${SYSDIAG_ETC}/expect.yml`.

`SYSDIAG_EVENTS_FILE`
:   `${SYSDIAG_ETC}/events`.

`SYSDIAG_SHARE`
:   `${SYSDIAG_PREFIX}/share/sysdiag`.

`SYSDIAG_EXAMPLES`
:   `${SYSDIAG_PREFIX}/share/examples/sysdiag`.

`SYSDIAG_LIBEXEC`
:   `${SYSDIAG_PREFIX}/libexec/sysdiag`.

`SYSDIAG_DB`
:   `/var/db/sysdiag`.

`SYSDIAG_SPOOL`
:   `/var/spool/sysdiag`.

**sysdiag** exports these variables to the commands of the sources and
sets `PATH` to the system directories and `/usr/local/sbin:/usr/local/bin`.
A source command also gets:

`SYSDIAG_EXPECT`
:   The effective expect block of the module as JSON.

`TMPDIR`, `LC_ALL`
:   The working directory of the run, and `C`.

The shipped wrappers read further variables from the environment of the
runner: `NAGIOS_PLUGINS` (`/usr/local/libexec/nagios`), `PFLOG`
(`/var/log/pflog`), `SECURITY_LOG` (`/var/log/daily-security.log`),
`UNBOUND_CONTROL` (`local-unbound-control`), `UNBOUND_LOG`
(`/var/unbound/log/unbound.log`) and `TPM2TOOLS_TCTI`
(`device:/dev/tpm0`).

# EXIT STATUS

**sysdiag** exits 0 on success and 1 with a message on standard error
after a usage error, an unknown command, a missing or invalid module, a
missing view or report, or a command that needs root and is called without
it.

The result of a module does not show in the exit status: **run** and
**check** exit 0 when the module ran, whatever its status, and **run all**
exits 0 even if a module could not be run. **tick** exits 0 when another
tick holds the lock, otherwise with the status of make(1). **view** exits
with the status of jq(1).

# EXAMPLES

Set up a host, enable three modules, run them and read the mail view:

    sysdiag setup mailto=you@example.org
    sysdiag available
    sysdiag enable zpool-state disk-health stale
    sysdiag run all
    sysdiag view mail

What the mail view prints on a host where two sources lack their tool and
two expected services are down (the first line carries the worst status, a
module that is ok takes no line):

    sysdiag myhost 2026-11-28T16:46:06Z: crit

    [error] df: /usr/local/libexec/nagios/check_disk missing
    [error] load: /usr/local/libexec/nagios/check_load missing
    [crit] services-state: service cron is not running; service syslogd is not running
        crit down: service cron is not running
        crit down: service syslogd is not running
    [warn] stale: df: missing-tool: /usr/local/libexec/nagios/check_disk missing; load: missing-tool: /usr/local/libexec/nagios/check_load missing
        warn error: df: missing-tool: /usr/local/libexec/nagios/check_disk missing
        warn error: load: missing-tool: /usr/local/libexec/nagios/check_load missing

Values of this host:

    sysdiag expect services-state 'services=["pf","devd","sshd"]'
    sysdiag expect smart 'devices=["/dev/nvme0"]'
    sysdiag expect services-state

Try a module of this host before the tick runs it:

    sysdiag check mymodule
    sysdiag describe mymodule

One detail from the report, and the last five runs of a module:

    sysdiag view json | jq '.modules.zpool.result.data.pools'
    sysdiag history disk 5

Write every run to the syslog socket of the host, and end that again:

    sysdiag setup events=/var/run/log
    sysdiag setup events=none

# SEE ALSO

cron(8), jq(1), logger(1), make(1), newsyslog(8), periodic(8), zfreight(8)

`/usr/local/share/doc/sysdiag/MODULES.md`

# AUTHORS

johannes-bruegmann
