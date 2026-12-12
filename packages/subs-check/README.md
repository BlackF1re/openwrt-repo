# Experimental subs-check on OpenWrt

This branch is a compile-only prototype for MikroTik RB750Gr3 (MT7621, MIPS little endian).
Upstream: https://github.com/beck-8/subs-check, v1.6.6 (910c90d29a1fa7b4e82eb4c23934f5a12548798f), GPL-3.0.
The corresponding source is the pinned upstream tree plus the patches in this directory.
Do not deploy to the production feed until compile, QEMU, resource and network-isolation tests pass.

## Build
Run `bash packages/subs-check/build.sh /absolute/output` on Linux with Go, Git and file.
No Node.js or embedded Sub-Store bundle is included. Sub-Store is disabled at config load.
Only the upstream navigation strings have been translated so far; no full Russian translation is claimed.

## Limits
The upstream exporter only generates base64.txt/mihomo.yaml using Sub-Store. With it disabled,
all.yaml is the input for server-side conversion. The upstream binary retains its other dependencies.
No package, service, firewall rule, automatic scanner or publication is enabled by this experiment.
Before a real test, verify APK architecture naming, use a controlled test source, isolate local and
special-use destination networks, enforce a memory budget and verify stable routing under load.
The production Beszel workflow is deliberately unchanged.
