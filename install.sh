#!/bin/sh
set -eu

IMPORTS_DIR="/etc/k0s/containerd.d"
BIN_DIR="/var/lib/k0s/bin"

# Copy to a temp name, then rename.
# Writing over a running binary fails ("text file busy"), a rename does not.
install_file() {
    src="$1"
    dst="$2"
    cp "${src}" "${dst}.new"
    mv -f "${dst}.new" "${dst}"
}

# Only containerd 2 (k0s 1.36 and newer) is supported.
# The config is version 3, containerd 1 cannot read it. So stop before anything is written.
containerd_version="$("${BIN_DIR}/containerd" --version | awk '{print $3}')"
case "${containerd_version}" in
    v2.*) ;;
    *)
        echo "unsupported containerd version '${containerd_version}', need 2.x (k0s 1.36 or newer)" >&2
        exit 1
        ;;
esac

echo "Installing gVisor binaries to ${BIN_DIR}"

# runsc looks for its sidecar binaries in gvisor-bin/ next to itself.
rm -rf "${BIN_DIR}/gvisor-bin.new" "${BIN_DIR}/gvisor-bin.old"
cp -R /artifacts/gvisor-bin "${BIN_DIR}/gvisor-bin.new"
if [ -d "${BIN_DIR}/gvisor-bin" ]; then
    mv "${BIN_DIR}/gvisor-bin" "${BIN_DIR}/gvisor-bin.old"
fi
mv "${BIN_DIR}/gvisor-bin.new" "${BIN_DIR}/gvisor-bin"
rm -rf "${BIN_DIR}/gvisor-bin.old"

install_file /artifacts/runsc "${BIN_DIR}/runsc"
install_file /artifacts/containerd-shim-runsc-v1 "${BIN_DIR}/containerd-shim-runsc-v1"

echo "Installing containerd config to ${IMPORTS_DIR}"
# The temp name must not end in .toml, or containerd may load it too.
install_file /artifacts/gvisor.toml "${IMPORTS_DIR}/gvisor_runtime.toml"
