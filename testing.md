# PRNGD testing

The Solaris 7 SPARC package installed over the existing package in
an emulated SPARCstation 4. Package checks passed for the executable,
configuration, manual page, and service script. The executable passed
relocation checks and served a 16-byte EGD request on a separate Unix
socket using its in-memory pool. Its seed file is writable runtime
state and is excluded from the distributed package.
