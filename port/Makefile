# The FreeBSD port of sysdiag. The checkout is the source: elebake stage
# rescue tool package writes the distfile as a git archive of the checkout
# (<name>-<version>.tar.gz into DISTDIR, VERSION substituted on the way
# out) and runs 'make makesum package' here with ELEBAKE_DISTVERSION in the
# environment, DISTDIR, WRKDIRPREFIX and PACKAGES of the stage. On the way
# to the ports tree the same file takes MASTER_SITES (or USE_GITHUB) and a
# committed distinfo.
PORTNAME=	sysdiag
DISTVERSION=	${ELEBAKE_DISTVERSION:U0.0.0}	# from the environment: a command-line variable would travel in MAKEFLAGS into the dependency ports
CATEGORIES=	sysutils
MASTER_SITES=	# the distfile is placed into DISTDIR by the build

MAINTAINER=	dr.johannes.bruegmann@gmail.com
COMMENT=	Modular health checks: YAML modules, JSON report with history, jq views
WWW=		https://github.com/enk-ode/sysdiag

LICENSE=	BSD2CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

RUN_DEPENDS=	yq:textproc/go-yq \
		jq:textproc/jq

NO_BUILD=	yes
NO_ARCH=	yes

# The checkout's own Makefile knows the layout ('make stage': sbin, libexec, the modules, the views, the
# manual, the completion); the plist is read from what it staged. The archive
# is no checkout: the version comes from here, the commit from VERSION.
do-install:
	@cd ${WRKSRC} && ${MAKE} stage PKGSTAGE=${STAGEDIR} PKGPREFIX=${PREFIX} PKGVERSION=${DISTVERSION}

post-install:
	@cd ${STAGEDIR}${PREFIX} && ${FIND} . \( -type f -o -type l \) | ${SED} -e 's|^\./||' -e 's|^\(share/man/man[1-9]/.*\.[1-9]\)$$|\1.gz|' | ${SORT} >> ${TMPPLIST}

.include <bsd.port.mk>
