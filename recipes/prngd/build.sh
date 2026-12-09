PKG_CODE="SSTprngd"
VERSION="0.9.29"
SOURCE_COMMIT="8e851ac35e93ddbce19f005906ec52df8e33d35b"
URL="https://github.com/Sunstorm-Project/prngd/archive/${SOURCE_COMMIT}.tar.gz"
SHA256="6e9c776ff22b992977300e89c7aafb1698161180ab3d6217407c5fcf42374a46"

build_prngd() {
    banner "Building: prngd ${VERSION}"
    local dest="${STAGING}/prngd"
    rm -rf "$dest" "${WORK}/prngd-${SOURCE_COMMIT}"

    download "${URL}" "${SOURCES}/prngd-${SOURCE_COMMIT}.tar.gz"
    verify_sha256 "${SOURCES}/prngd-${SOURCE_COMMIT}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/prngd-${SOURCE_COMMIT}.tar.gz"
    cd "${WORK}/prngd-${SOURCE_COMMIT}"

    # prngd has no configure; build via make with overrides (like bzip2).
    # CPPFLAGS folded into CFLAGS because make has no separate CPPFLAGS concept.
    # Override default config/seed file paths to live under /opt/sst/etc
    local prngd_defs='-DRANDSAVENAME=\"/opt/sst/etc/prngd-seed\" -DCONFIGFILE=\"/opt/sst/etc/prngd.conf\"'

    log "  Building prngd..."
    logged_make "${LOGS}/prngd-make.log" \
        CC="${CC}" \
        CFLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS} -DSOLARIS" \
        LDFLAGS="${COMMON_LDFLAGS}" \
        SYSLIBS="${COMMON_LIBS}" \
        "DEFS=${prngd_defs}" \
        -j"${NPROC}" \
        prngd

    log "  Installing prngd..."
    mkdir -p "${dest}${PREFIX}/sbin" "${dest}${PREFIX}/etc" \
             "${dest}${PREFIX}/share/man/man1"
    cp prngd "${dest}${PREFIX}/sbin/"
    cp prngd.man "${dest}${PREFIX}/share/man/man1/prngd.1"

    # Install Solaris 7 entropy gatherer config
    cp contrib/Solaris-7/prngd.conf.solaris-7 "${dest}${PREFIX}/etc/prngd.conf"

    # Install init script and RC symlinks
    mkdir -p "${dest}/etc/init.d" "${dest}/etc/rc0.d" "${dest}/etc/rc1.d" \
             "${dest}/etc/rc2.d" "${dest}/etc/rcS.d"

    cat > "${dest}/etc/init.d/sst_prngd" <<'INITEOF'
#!/bin/sh
# Sunstorm prngd init script - EGD-compatible entropy daemon
# Provides /var/run/egd-pool socket for OpenSSL/OpenSSH
PRNGD=/opt/sst/sbin/prngd
CONF=/opt/sst/etc/prngd.conf
ECHO=/usr/bin/echo
SOCKET=/var/run/egd-pool

check_run_dir() {
    if [ ! -d /var/run ]; then
        mkdir -p /var/run
        chown root:sys /var/run
        chmod 755 /var/run
    fi
}
kill_prngd() {
    prngd_pid=`pgrep -x prngd 2>/dev/null`
    if [ -n "$prngd_pid" ]; then
        /usr/bin/kill -15 $prngd_pid
        sleep 1
    fi
    rm -f $SOCKET
}
mode=$1
set `/usr/xpg4/bin/id -u`
if [ $1 = "0" ]; then
    case $mode in
        start)
            kill_prngd
            if test -x $PRNGD; then
                check_run_dir
                $ECHO "Starting prngd:\c"
                LD_LIBRARY_PATH=/opt/sst/lib; export LD_LIBRARY_PATH
                $PRNGD -c $CONF $SOCKET
                $ECHO "."
            fi
            ;;
        stop)
            kill_prngd
            exit 0
            ;;
        restart)
            $0 start
            ;;
        *)
            echo "Usage: $0 {start|stop|restart}"
            ;;
    esac
else
    echo "$0: this script must be run as root... fatal error"
fi
INITEOF
    chmod 755 "${dest}/etc/init.d/sst_prngd"

    # RC symlinks -- prngd must start before sshd (S95 vs S98)
    ln -sf ../init.d/sst_prngd "${dest}/etc/rc0.d/K01sst_prngd"
    ln -sf ../init.d/sst_prngd "${dest}/etc/rc1.d/K01sst_prngd"
    ln -sf ../init.d/sst_prngd "${dest}/etc/rcS.d/K01sst_prngd"
    ln -sf ../init.d/sst_prngd "${dest}/etc/rc2.d/S95sst_prngd"

    pkg_staging "${PKG_CODE}" "${VERSION}" "${dest}" "${PACKAGES_DIR}/prngd"
}
