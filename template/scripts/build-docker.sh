#!/bin/sh
# Builds Linux x86_64 and Windows x86_64 release binaries in Docker (works from a Mac).
# Output: target/docker/{x86_64-unknown-linux-gnu,x86_64-pc-windows-gnu}/release/
#
# BUNDLE_LINUX_LIBS: shared libraries the app loads at run time (e.g.
# "libmpv.so.2"), with LINUX_PACKAGES naming the Debian packages that provide
# them (e.g. "libmpv2"). They are copied
# with their dependencies into target/docker/linux-libs/ for scripts/package.sh,
# except the base system every desktop has (glibc, X11/Wayland, GL, audio
# servers, fontconfig, D-Bus), which must come from the user's system.
BUNDLE_LINUX_LIBS="${BUNDLE_LINUX_LIBS:-}"
set -e
cd "$(dirname "$0")/.."
docker build --platform linux/amd64 --build-arg EXTRA_PACKAGES="${LINUX_PACKAGES:-}" -t __CRATE__-build docker
REG="$HOME/.cargo/registry"
mkdir -p "$REG"
run() {
  docker run --rm --platform linux/amd64 \
    -v "$PWD":/src -v "$REG":/usr/local/cargo/registry \
    -e CARGO_TARGET_DIR=/src/target/docker \
    __CRATE__-build "$@"
}
run cargo build --release --target x86_64-unknown-linux-gnu
run cargo build --release --target x86_64-pc-windows-gnu
rm -rf target/docker/linux-libs
if [ -n "$BUNDLE_LINUX_LIBS" ]; then
  run sh -c '
    set -e
    out=/src/target/docker/linux-libs
    mkdir -p "$out"
    skip="^(linux-vdso|ld-linux|libc\.|libm\.|libdl\.|libpthread\.|librt\.|libgcc_s|libstdc\+\+|libX|libxcb|libwayland|libGL|libEGL|libGLX|libGLdispatch|libdrm|libgbm|libvulkan|libasound|libpulse|libpipewire|libjack|libdbus|libsystemd|libudev|libfontconfig|libfreetype|libexpat|libz\.)"
    for name in '"$BUNDLE_LINUX_LIBS"'; do
      path=$(ldconfig -p | awk -v n="$name" "\$1==n {print \$NF; exit}")
      [ -n "$path" ] || { echo "error: $name not in the image (add its package to docker/Dockerfile)"; exit 1; }
      cp -L "$path" "$out/$name"
      ldd "$path" | awk "/=> \// {print \$1, \$3}" | while read -r so p; do
        echo "$so" | grep -Eq "$skip" || cp -Ln "$p" "$out/$so"
      done
    done
    echo "Collected $(ls "$out" | wc -l) Linux libraries."
  '
fi
