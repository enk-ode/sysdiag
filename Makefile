# sysdiag Makefile (BSD make).
#
#   make check      syntax-check the runner and the wrappers (sh -n), compile
#                   every view, compare every module name with its file,
#                   lint the manual page (mandoc)
#   make manpage    docs/sysdiag.8 (pandoc) from docs/sysdiag.8.md, the source,
#                   and docs/sysdiag.html, index.html (mandoc) -- the GitHub
#                   Pages site is served from /docs
#   make package    pkg/sysdiag-<version>.pkg: the runner in sbin, the wrappers
#                   in libexec/sysdiag, modules and views in share/sysdiag,
#                   the cron and newsyslog samples in share/examples/sysdiag,
#                   the manual page in share/man/man8, all owned by root --
#                   'pkg add' installs it
#
# The package carries nothing of a host. After 'pkg add':
#   sysdiag setup mailto=<address>     directories, cron, newsyslog
#   sysdiag enable <module>...         links into etc/sysdiag/modules
#   sysdiag expect <module> key=value  values of this host

PKGNAME=	sysdiag
PKGVERSION!=	printf '0.0.%s' "$$(git rev-list --count HEAD 2>/dev/null || echo 0)"
PKGDIR?=	${.CURDIR}/pkg
PKGSTAGE?=	${.CURDIR}/pkgstage
PKGPREFIX?=	/usr/local
PKGABI!=	pkg config ABI 2>/dev/null || echo unknown
# a package built from a git archive carries its commit in VERSION (export-subst); a checkout asks git
PKGCOMMIT!=	grep -E '^[0-9a-f]{7,}$$' ${.CURDIR}/VERSION 2>/dev/null || git -C ${.CURDIR} rev-parse --short HEAD 2>/dev/null || echo unknown
P=		${PKGSTAGE}${PKGPREFIX}

.MAIN: help
.PHONY: help check manpage stage package package-clean

help:
	@sed -n '2,18s/^# \{0,1\}//p' ${.CURDIR}/Makefile

check:
	@sh -n sbin/sysdiag
	@bash -n completion/sysdiag.bash
	@for f in libexec/*; do case $$f in *.jq|*/common) ;; *) sh -n "$$f" || exit 1 ;; esac; done
	@for f in share/views/*.jq; do jq -n "def rank: 0; $$(cat $$f) | empty" >/dev/null 2>&1 || [ $$? -ne 3 ] || { echo "check: $$f does not compile"; exit 1; }; done
	@for f in share/modules/*.yml; do n=$$(basename $$f .yml); grep -q "^name: $$n$$" $$f || { echo "check: $$f: name differs from file"; exit 1; }; done
	@mandoc -T lint docs/sysdiag.8
	@echo "check: ok"

manpage:
	@command -v pandoc > /dev/null 2>&1 || { echo "manpage: pandoc not found (pkg install hs-pandoc)"; exit 1; }
	@command -v mandoc > /dev/null 2>&1 || { echo "manpage: mandoc not found"; exit 1; }
	@pandoc -f markdown-tex_math_dollars-raw_tex -s -t man docs/sysdiag.8.md -o docs/sysdiag.8
	@mandoc -T lint docs/sysdiag.8
	@mandoc -T html -O style=man.css docs/sysdiag.8 > docs/sysdiag.html
	@cp docs/sysdiag.html docs/index.html
	@echo "manpage: docs/sysdiag.8 docs/sysdiag.html docs/index.html"

stage:
	@mkdir -p ${P}/sbin ${P}/libexec/sysdiag ${P}/share/sysdiag/modules ${P}/share/sysdiag/views \
	    ${P}/share/examples/sysdiag ${P}/share/doc/sysdiag ${P}/share/man/man8 \
	    ${P}/share/bash-completion/completions
	@sed 's|^VERSION=.*|VERSION="${PKGVERSION} ${PKGCOMMIT}"|' sbin/sysdiag > ${P}/sbin/sysdiag && chmod 0555 ${P}/sbin/sysdiag
	@install -m 0555 libexec/* ${P}/libexec/sysdiag/
	@chmod 0444 ${P}/libexec/sysdiag/common ${P}/libexec/sysdiag/*.jq
	@install -m 0444 share/modules/*.yml ${P}/share/sysdiag/modules/
	@install -m 0444 share/views/*.jq ${P}/share/sysdiag/views/
	@install -m 0444 share/examples/* ${P}/share/examples/sysdiag/
	@install -m 0444 README.md LICENSE docs/MODULES.md ${P}/share/doc/sysdiag/
	@install -m 0444 docs/sysdiag.8 ${P}/share/man/man8/
	@install -m 0444 completion/sysdiag.bash ${P}/share/bash-completion/completions/sysdiag

package: package-clean stage
	@mkdir -p ${PKGDIR}
	@printf 'name: "%s"\nversion: "%s"\norigin: "sysutils/%s"\ncomment: "modular health checks: YAML modules, JSON report with history, jq views"\n' \
	    '${PKGNAME}' '${PKGVERSION}' '${PKGNAME}' > ${PKGSTAGE}/+MANIFEST
	@printf 'desc: "sysdiag runs modules from cron: sources measure, analyses judge, the result is one JSON report with a history per module, read through jq views (mail, conky). Needs go-yq and jq. BSD-2-Clause."\n' >> ${PKGSTAGE}/+MANIFEST
	@printf 'maintainer: "dr.johannes.bruegmann@gmail.com"\nwww: "https://github.com/enk-ode/sysdiag"\nprefix: "%s"\narch: "%s"\nlicenselogic: "single"\nlicenses: ["BSD2CLAUSE"]\n' \
	    '${PKGPREFIX}' '${PKGABI}' >> ${PKGSTAGE}/+MANIFEST
	@printf 'rm -f /var/spool/sysdiag/modules.json\n' > ${PKGSTAGE}/+POST_INSTALL
	@(cd ${P} && find . \( -type f -o -type l \) | sed 's|^\./||' | sort) > ${PKGSTAGE}/plist
	@pkg create -r ${PKGSTAGE} -m ${PKGSTAGE} -p ${PKGSTAGE}/plist -o ${PKGDIR}
	@echo "package: ${PKGDIR}/${PKGNAME}-${PKGVERSION}.pkg ($$(wc -l < ${PKGSTAGE}/plist | tr -d ' ') files)"

package-clean:
	@test ! -d ${PKGSTAGE} || chmod -R u+w ${PKGSTAGE}; rm -rf ${PKGSTAGE}
