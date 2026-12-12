# Windows source audit laboratory (experimental)

This branch does not publish OpenWrt packages. Run only in an isolated test environment, with an independent configuration and no production secrets.

Set SUB_CHECK_AUDIT_DIR to a private directory before launching the executable. Each completed or interrupted round writes sources.csv, nodes.csv, memberships.csv and status.json in a new run directory. A configuration is credited to every source containing the same ConfigID. A failed fetch is distinct from an empty source. Query strings and URL userinfo are omitted from reports. Reports do not contain node credentials, but server addresses are included and should remain local.

The audit-only subscription limit is 32 MiB and the candidate spool limit is 2 GiB. Configure no success limit, no filters, no history, and local output only. For speed checks, download-mb is the exact expected payload in MiB and speed-test-url must be HTTPS. Only HTTP 200 with the complete expected payload counts; speed is measured in KiB/s including setup. Failure does not remove a live node. The provisional fast criterion is >=250 KiB/s and <=1500 ms initial HTTPS latency.

The fast label is not a stability test. Do not treat incomplete reports, transient fetch failures or a single poor run as evidence for deleting a source. Source provenance is by exact normalized config hash, not necessarily by physical server. Report files do not contain raw credentials; the normal all.yaml output does and must stay private.
