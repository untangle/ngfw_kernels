# Trixie Linux 6.12.118 candidate

This is an isolated, local evaluation candidate based on Debian Security Linux
`6.12.118-1`, prepared on branch `NGFW-16174` from `NGFW-16109`. It has been
built and boot-tested in a VM. Mirror publication and full product
qualification remain pending.

## Separate worktrees

- Kernel source and build integration: this clone (`..` from this candidate
  directory).
- `untangle-linux-config` dependency:
  `../../ngfw_pkgs-6.12.118/untangle-linux-config/debian/control`
- ISO and installer ABI selectors: `../../ngfw_imgtools-6.12.118`

The kernel clone starts at NGFW-16109 commit
`024955391f4168d85b8202203438c034de28e62d`. The package and image-tools
changes are uncommitted in their own local clones. None of the original
worktrees were edited for this candidate.

## Candidate package identity

- Debian source: `6.12.118-1`
- Candidate package version: `6.12.118-1+untangle1trixie`
- Expected generated kernel ABI: `6.12.118.1`
- Expected kernel release: `6.12.118.1-untangle-amd64`

The ABI is calculated from the assembled Debian changelog by `gencontrol.py`.
There is one Debian `6.12.118-1` entry and one downstream `current` entry for
this upstream version, so `.1` is expected. Confirm the generated `debian/control`
and actual `.deb`/`.udeb` names in your build before using the package and ISO
changes. The ABI is independent of the `untangle1` Debian package revision.

## Build and test status

- Build completed on `aws-build-03` for `6.12.118-1+untangle1trixie`; the
  generated image and installer udebs were retained locally.
- `Module.symvers` CRCs matched the packaged `ext4`, `wmi`, and `e1000` modules.
- The Untangle image installed and booted in the Arista VM as
  `6.12.118.1-untangle-amd64`. Gateway and internet pings passed; no unknown
  symbol, version disagreement, or invalid module format errors appeared.
- The build has not been published to the Trixie mirror.

See [LOCAL-BUILD-NOTES.md](LOCAL-BUILD-NOTES.md) for the direct, non-uploading
Docker build command and the prior `.115` pitfalls. Jenkins uses the regular
pkgtools build and `UPLOAD=scp` path for mirror publication.

## Review state

- Debian source archive SHA256 values were checked against the `.dsc`.
- The `.dsc` signature could not be verified because the Debian archive
  keyring was not available in the preparation environment.
- Candidate patches applied with zero fuzz; some applied at line offsets.
- Source checks confirmed PPPoE deletes the exact socket pointer and TCP MSS
  uses the route's IPv4/IPv6 MTU helpers.
- Full Trivy/Debsecan CVE delta review, ISO build, and broader network and
  product regression qualification remain pending.

See [PORT-AUDIT.md](PORT-AUDIT.md) for the carried product patches and the
behavioral review points.
