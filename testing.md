# PRNGD testing

The Solaris 7 SPARC package installed over the existing package in
an emulated SPARCstation 4. Package checks passed for the executable,
configuration, manual page, and service script. The executable passed
relocation checks and served a 16-byte EGD request on a separate Unix
socket using its in-memory pool. Its seed file is writable runtime
state and is excluded from the distributed package.

## Minimal Solaris 7 service startup

On an emulated SPARCstation 4 with the core Solaris 7 packages, the
0.9.29-1 SVR4 package passed a clean install and an in-place upgrade.
Both installations passed `pkgchk SSTprngd`.
The installed service started with the base system's `/usr/bin/id`
and created `/var/run/egd-pool` without the optional XPG4 utilities.

A second start kept the same daemon. A non-root stop failed. Restart
and stop left a separate PRNGD instance on another socket running.
Starting with a missing configuration file returned an error. After
restoring the configuration and starting the service, OpenSSL 3.5.9
wrote the requested 16 bytes with `openssl rand`.
