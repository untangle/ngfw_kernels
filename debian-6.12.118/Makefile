.DEFAULT_GOAL := help
.NOTPARALLEL:

# Generic Makefile for building an Untangle kernel based on a Debian one
#
# Nothing should have to change in this file; instead,
# version-specific settings and variables can be defined in
# kernel.conf

include $(shell dirname $(MAKEFILE_LIST))/kernel.conf

UNTANGLE_MIRROR := https://downloads.edge.arista.com/public/kernels
DEBIAN_MIRROR := https://deb.debian.org/debian/pool/main/l/linux
DEBIAN_SECURITY_MIRROR := https://deb.debian.org/debian-security/pool/updates/main/l/linux

ORIG_TARBALL := linux_$(UPSTREAM_VERSION).orig.tar.xz
DEBIAN_TARBALL := linux_$(UPSTREAM_VERSION)-$(DEBIAN_VERSION).debian.tar.xz
KDSC := linux_$(UPSTREAM_VERSION)-$(DEBIAN_VERSION).dsc
UNTANGLE_PATCH_SERIES := patches/untangle/series
DEBIAN_PATCH_SERIES := patches/debian/series

KERNEL_DIR := linux-$(UPSTREAM_VERSION)
UNTANGLE_BUILD_PROFILES_FILE=$(KERNEL_DIR)/debian/untangle-build-profiles

ARCH ?= $(shell dpkg-architecture -qDEB_BUILD_ARCH_CPU)

ifeq ($(ARCH),armhf)
  PARALLEL_JOBS ?= 1
else
  PARALLEL_JOBS ?= $(shell echo "$$((1+`nproc`))")
endif

export CONCURRENCY_LEVEL=$(PARALLEL_JOBS)
export DEBIAN_KERNEL_JOBS=$(PARALLEL_JOBS)
export DEB_BUILD_OPTIONS="parallel=$(PARALLEL_JOBS)"
export AUTOBUILD=1

all:	pkgs

download: $(KDSC) $(ORIG_TARBALL) $(DEBIAN_TARBALL)
$(KDSC):
	curl -f -O $(UNTANGLE_MIRROR)/$(KDSC) 2>/dev/null || \
	curl -f -O $(DEBIAN_SECURITY_MIRROR)/$(KDSC) 2>/dev/null || \
	curl -f -O $(DEBIAN_MIRROR)/$(KDSC)
$(ORIG_TARBALL):
	curl -f -O $(UNTANGLE_MIRROR)/$(ORIG_TARBALL) 2>/dev/null || \
	curl -f -O $(DEBIAN_SECURITY_MIRROR)/$(ORIG_TARBALL) 2>/dev/null || \
	curl -f -O $(DEBIAN_MIRROR)/$(ORIG_TARBALL)
$(DEBIAN_TARBALL):
	curl -f -O $(UNTANGLE_MIRROR)/$(DEBIAN_TARBALL) 2>/dev/null || \
	curl -f -O $(DEBIAN_SECURITY_MIRROR)/$(DEBIAN_TARBALL) 2>/dev/null || \
	curl -f -O $(DEBIAN_MIRROR)/$(DEBIAN_TARBALL)

extract: extract-stamp
extract-stamp: $(KDSC) $(ORIG_TARBALL) $(DEBIAN_TARBALL) verify-source.py
	python3 verify-source.py $(KDSC)
	dpkg-source -x $(KDSC)
	touch $@

patch-debian: patch-debian-stamp
patch-debian-stamp: extract-stamp patches/debian/*
	while read patch ; do \
	  echo "Applying $$patch" ; \
	  patch --batch --forward --fuzz=0 -d $(KERNEL_DIR) -p1 < patches/debian/$$patch || exit 1 ; \
	done < $(DEBIAN_PATCH_SERIES)
	touch $@

patch-untangle: patch-untangle-stamp
patch-untangle-stamp: extract-stamp patches/untangle/*
	while read patch ; do \
	  echo "Applying untangle patch: $$patch" ; \
	  patch --batch --forward --fuzz=0 -d $(KERNEL_DIR) -p1 < patches/untangle/$$patch || exit 1 ; \
	done < $(UNTANGLE_PATCH_SERIES)
	mkdir -p $(KERNEL_DIR)/debian/patches-untangle
	touch $(KERNEL_DIR)/debian/patches-untangle/series
	touch $@

version: version-stamp
version-stamp: changelog
	cat  changelog $(KERNEL_DIR)/debian/changelog > $(KERNEL_DIR)/debian/changelog.ngfw-tmp
	mv $(KERNEL_DIR)/debian/changelog.ngfw-tmp $(KERNEL_DIR)/debian/changelog
	touch $@

patch: patch-debian patch-untangle version

pkgs:	kpkg-arch kpkg-indep

deps:	force control-real
	cd $(KERNEL_DIR) && apt build-dep -y --build-profiles $(shell cat $(UNTANGLE_BUILD_PROFILES_FILE)) --host-architecture $(ARCH) .

kpkg-arch: control-real force
	DEB_BUILD_PROFILES="$(shell sed -e 's/,/ /g' $(UNTANGLE_BUILD_PROFILES_FILE))" fakeroot make -C $(KERNEL_DIR) -j $(PARALLEL_JOBS) -f debian/rules.gen binary-arch_$(ARCH)_untangle
kpkg-indep: control-real force
	DEB_BUILD_PROFILES="$(shell sed -e 's/,/ /g' $(UNTANGLE_BUILD_PROFILES_FILE))" fakeroot make -C $(KERNEL_DIR) -j $(PARALLEL_JOBS) -f debian/rules binary-indep

kern:   ${KERNEL_DIR} kpkg-arch

src: 	${KERNEL_DIR} control-real force
	DEB_BUILD_PROFILES="$(shell sed -e 's/,/ /g' $(UNTANGLE_BUILD_PROFILES_FILE))" fakeroot make -C $(KERNEL_DIR) -f debian/rules.gen source_untangle setup_$(ARCH)_untangle

# Run this in a Trixie build environment with Debian build dependencies installed.
# Debian intentionally exits nonzero after regenerating control; accept only
# when the complete generated control checksum set validates.
control-real: ${KERNEL_DIR}/debian/control-real
${KERNEL_DIR}/debian/control-real: force patch
	# pkgtools runs this before installing the generated Build-Depends.
	python3 -c 'import sys; assert sys.version_info >= (3, 11), "Use the Trixie build environment (Python >= 3.11)"'
	command -v kernel-wedge >/dev/null || apt install -y kernel-wedge
	python3 -c 'import jinja2' 2>/dev/null || apt install -y python3-jinja2
	python3 -c 'import dacite' 2>/dev/null || apt install -y python3-dacite
	cd ${KERNEL_DIR} && $(MAKE) -f debian/rules debian/control-real || { test -s debian/control && test -s debian/rules.gen && test -s debian/control.md5sum && md5sum --check debian/control.md5sum --status; }

clean::
	rm -rf ${KERNEL_DIR} *stamp
	rm -f *.deb modules/*.deb
	rm -f *.udeb modules/*.udeb

force:

.PHONY: help all download extract patch patch-debian patch-untangle version pkgs deps control-real force
help:
	@echo '6.12.118 evaluation proposal; no build runs by default.'
	@echo 'make patch: assemble verified source and NGFW patches'
	@echo 'make control-real: generate package metadata in a prepared Trixie environment'
	@echo 'make pkgs ARCH=amd64 PARALLEL_JOBS=4: explicitly build packages'
	@echo 'No upload/publication/promotion target is configured here.'
