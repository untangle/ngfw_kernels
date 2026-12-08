# Local build and `.115` lessons

## Kernel packages

Build from the isolated kernel clone at
`/home/rohit/Arista-Workspace/Bookworm-Assemble/trixie/ngfw_kernels-6.12.118`.
The Trixie kernel job is amd64-only. From that repository root, run:

```bash
set -o pipefail
REPOSITORY=trixie ARCHITECTURE=amd64 UPLOAD= \
  docker-compose -f docker-compose.build.yml run --entrypoint /bin/sh build \
  -ec 'cd /opt/untangle/build/debian-6.12.118 && make deps pkgs ARCH=amd64' \
  2>&1 | tee "$HOME/Downloads/kernel-6.12.118-build.log"
```

This uses the Trixie build image, installs build dependencies in the container,
then calls the candidate Makefile directly. It does not call
`ngfw_pkgtools/build.sh` and does not upload packages. Output packages remain
under `debian-6.12.118/` in the mounted clone. Confirm this directory has
`linux-image-6.12.118.1-untangle-amd64`, matching headers, the image meta
package, and the expected `*-amd64-di` udebs. Inspect package `Version` fields
with `dpkg-deb -f <package.deb> Package Version` before using them.

### ABI check before proceeding

`make deps` runs `control-real`, which generates package metadata. Before the
long compile, inspect `debian-6.12.118/linux-6.12.118/debian/control` and
`rules.gen` for ABI `6.12.118.1` and the Untangle amd64 flavour. If they produce
a different ABI, stop and update the dependency in
`../../ngfw_pkgs-6.12.118/untangle-linux-config/debian/control` and the three
selectors in `../../ngfw_imgtools-6.12.118` before building or making an ISO.

Keep `enable_signed = false` and the Trixie build-profile changes. On the first
Trixie kernel attempt, no installer udebs were emitted because the build was
still on the signed-package path. The `.85` fix switched to the unsigned path;
the `.115` build emitted the installer udebs used by the ISO. Check that the
`.118` outputs include the ABI-matched udebs before moving on.

## Build and ISO gotchas from `.115`

- An initial `.115` attempt invoked the generic build container before the
  pkgtools container had mounted `/opt/untangle/ngfw_pkgtools`, so it failed
  with “No such file or directory.” The `NGFW-16174` Jenkins path runs the
  pkgtools setup first, then the standard build and `UPLOAD=scp` publication
  path. Use the direct `make deps pkgs` command above when local package files
  need to remain available for inspection.
- `NO_CLEAN=1` did not guarantee that `.deb` and `.udeb` outputs survived the
  pkgtools build wrapper. The wrapper performed post-build cleanup. Avoid it
  for this evaluation; also avoid `make clean`, which removes package outputs.
- The first `.115` ISO attempt failed at `No local kernel udebs found for ABI
  6.12.115.3` even though the package mirror already indexed the matching
  udebs. The then-current `localudebs` check was obsolete and was removed in
  the pushed `ngfw_imgtools` branch. Do not reintroduce that gate or rely on
  the stale `6.1.0-43` cache.
- A fresh clone avoids stale generated installer files. In an existing build
  directory, generated d-i package caches, indexes, and build files must be
  refreshed when changing ABI; do not trust an old `.2` cache for `.3` or
  `.118.1`.
- The image-tools clone selects ABI `.118.1`, but that does not make a locally
  built kernel visible to its mirror-only package resolution. Before building
  an ISO from local packages, make the matching image, headers, meta package,
  and installer udebs available through an isolated local test mirror or a
  deliberate local staging path. Do not expect packages to appear in the
  production mirror automatically.
- On `.115`, the first downstream changelog revision produced ABI `.2`; adding
  another matching upstream-version changelog entry produced ABI `.3`. ABI
  count and Debian revision suffix (`untangle1`, `untangle2`) are distinct.
  For `.118`, the current source has one `6.12.118-1` Debian entry plus the
  one new downstream `current` entry, so `.118.1` is expected. Confirm the
  generated package metadata before trusting this prediction.
- The source checksums match the `.dsc`, but its signature was not verified
  because an archive keyring was unavailable. Resolve that before publication.

## Candidate checkout map

- Kernel: `/home/rohit/Arista-Workspace/Bookworm-Assemble/trixie/ngfw_kernels-6.12.118`
- Packages: `/home/rohit/Arista-Workspace/Bookworm-Assemble/trixie/ngfw_pkgs-6.12.118`
- Image tools: `/home/rohit/Arista-Workspace/Bookworm-Assemble/trixie/ngfw_imgtools-6.12.118`

All three candidate trees are separate from the existing worktrees. Their
changes are local and uncommitted.
