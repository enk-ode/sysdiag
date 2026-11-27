# sysdiag Makefile (BSD make).
#
#   make check      syntax-check the runner and the wrappers (sh -n), compile
#                   every view, compare every module name with its file
#   make package    pkg/sysdiag-<version>.pkg: the runner in sbin, the wrappers
#                   in libexec/sysdiag, modules and views in share/sysdiag,
#                   the cron and newsyslog samples in share/examples/sysdiag,
#                   all owned by root -- 'pkg add' installs it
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
PKGCOMMIT!=	git rev-parse --short HEAD 2>/dev/null || echo unknown
P=		${PKGSTAGE}${PKGPREFIX}

.MAIN: help
.PHONY: help check stage package package-clean

help:
	@sed -n '2,13s/^# \{0,1\}//p' ${.CURDIR}/Makefile

check:
	@sh -n sbin/sysdiag
	@for f in libexec/*; do case $$f in *.jq|*/common) ;; *) sh -n "$$f" || exit 1 ;; esac; done
	@for f in share/views/*.jq; do jq -n "def rank: 0; $$(cat $$f) | empty" >/dev/null 2>&1 || [ $$? -ne 3 ] || { echo "check: $$f does not compile"; exit 1; }; done
	@for f in share/modules/*.yml; do n=$$(basename $$f .yml); grep -q "^name: $$n$$" $$f || { echo "check: $$f: name differs from file"; exit 1; }; done
	@echo "check: ok"

stage:
	@mkdir -p ${P}/sbin ${P}/libexec/sysdiag ${P}/share/sysdiag/modules ${P}/share/sysdiag/views \
	    ${P}/share/examples/sysdiag ${P}/share/doc/sysdiag
	@sed 's|^VERSION=.*|VERSION="${PKGVERSION} ${PKGCOMMIT}"|' sbin/sysdiag > ${P}/sbin/sysdiag && chmod 0555 ${P}/sbin/sysdiag
	@install -m 0555 libexec/* ${P}/libexec/sysdiag/
	@chmod 0444 ${P}/libexec/sysdiag/common ${P}/libexec/sysdiag/*.jq
	@install -m 0444 share/modules/*.yml ${P}/share/sysdiag/modules/
	@install -m 0444 share/views/*.jq ${P}/share/sysdiag/views/
	@install -m 0444 share/examples/* ${P}/share/examples/sysdiag/
	@install -m 0444 README.md LICENSE docs/*.md ${P}/share/doc/sysdiag/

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
