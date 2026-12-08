# Linux 6.12.118 port audit

## Source and carried changes

Candidate source is Debian Security Linux `6.12.118-1` for Trixie. The
downstream changelog creates package version `6.12.118-1+untangle1trixie`.
The candidate carries all nine Untangle patches from NGFW-16109 base
`024955391f4168d85b8202203438c034de28e62d`; their patch contents match the
reference branch. It also carries the XFRM device-lifetime fix from the prior
evaluation series, which is not present in Debian 6.12.118-1.

The series keeps these product behaviors/configurations:

- Untangle kernel featureset and amd64 flavour.
- Existing Untangle networking patches, including bridge behavior, custom
  extensions, IPsec policy bypass, socket matching, MAC-byte matching,
  NFQUEUE drop-mark handling, and physdev support.
- `enable_signed = false`, required for the unsigned NGFW packaging path and
  installer udebs.
- `CONFIG_PPPOE=m` in the Debian kernel configuration.
- Debian's source retains the shared-frag marker fixes; its changelog records
  the propagation and coalescing fixes for CVE-2026-46300.
- The separate XFRM lifetime backport
  `0010-cve-2026-98364-xfrm-device-lifetime.patch`; it still applies to the
  `.118` source and was not found in the Debian `.118` source.

The nine patches carried from `NGFW-16109` were compared by SHA256 and match
the reference branch byte-for-byte. In particular, `0005` retains the
`skb_mac_header_was_set()` and `skb_mac_header_len() >= ETH_HLEN` checks before
reading the MAC header, and `0009` adds `br_nf_get_outdev()` to resolve the
bridge egress port through the route neighbour and bridge FDB. The required
6.12.118 APIs (`nf_bridge_info_get()`, `nf_bridge_alloc()`, and
`br_fdb_find_rcu()`) are present; this source built successfully. The VM's
basic connectivity checks did not exercise bridge physdev-out matching.

`0002` retains `IP_SADDR` and `IP_SENDNFMARK`; `0004` restores the socket
mark's upper 16 bits with `pskb->mark |= (sk->sk_mark & 0xFFFF0000)`, keeping
the required OR behavior.

No `ngfw_src` kernel-version change is planned: its Trixie reboot handling
already accepts the `6.12.x` kernel series, including this candidate.

The source archive verifier checked the `.orig` and Debian tarball sizes and
hashes against the `.dsc`. The detached `.dsc` signature remains unverified
because the Debian archive keyring was unavailable; verify it before mirror
publication.

## Reviewed `.118` networking behavior

### PPPoE socket cleanup

In `drivers/net/ppp/pppoe.c`, `__delete_item()` walks the hash bucket and
removes an entry only when `ret == po`. A socket closing therefore removes
that exact socket, instead of another session that happens to share address,
session, or interface fields. The expected impact is more reliable cleanup
when a PPPoE session ends or reconnects. PPPoE remains built as a module.

### TCP MSS and PMTU

The IPv4 default MSS helper uses `ipv4_mtu(dst)` and IPv6 uses `dst6_mtu(dst)`.
Debian's `.118` changelog also records the revert of advertising MSS from the
configured MTU instead of the learned PMTU. This keeps default MSS calculation
aware of the route MTU learned by PMTU discovery. It can change TCP segment
sizes on routes where the learned PMTU is below interface MTU; validate IPv4,
IPv6, tunnel paths, and existing MSS-clamping rules.

## Build and VM results

- The `6.12.118-1+untangle1trixie` build completed on `aws-build-03`, including
  the installer udebs.
- The packaged `ext4`, `wmi`, and `e1000` module symbol CRCs matched the
  generated `Module.symvers`.
- The image installed and booted in the Arista VM as
  `6.12.118.1-untangle-amd64`; gateway and internet pings succeeded. No unknown
  symbol, version disagreement, or invalid module format errors appeared.
- The VM reported one failed service (`radvd`); this was also present on the
  older kernel. Broader feature testing is still required.

## Remaining qualification

1. Verify the Debian `.dsc` signature using the archive keyring before
   publication to the Trixie mirror.
2. Run bridge/FDB, custom UDP extensions, XFRM bypass, socket mark restoration,
   xt_mac, NFQUEUE drop, and physdev regression checks on the built kernel.
3. Exercise PPPoE reconnect and IPv4/IPv6 TCP over reduced-PMTU and tunnel
   routes, including existing MSS-clamping behavior.
4. Re-run the kernel CVE inventory against the exact `.118` source and
   packages; the `.115` ledger is only a baseline.
5. Build and boot a Trixie ISO using the matching `.118.1` packages.
