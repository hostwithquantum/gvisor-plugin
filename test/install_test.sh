#!/bin/sh
# Runs the installer image against folders in .dev/test and checks the result.
# Usage: install_test.sh <image> <gvisor-version>
set -eu

IMAGE="$1"
GVISOR_VERSION="$2"

fail() {
    echo "FAIL: $1" >&2
    exit 1
}

# Run from the repo root (make does). All files stay in .dev/test, ignored by git.
WORK="$(pwd)/.dev/test"
mkdir -p "${WORK}/bin" "${WORK}/containerd.d"

# Runs as the current user, so the files in .dev/test are not owned by root.
run_installer() {
    docker run --rm \
        --user "$(id -u):$(id -g)" \
        -v "${WORK}/bin:/var/lib/k0s/bin" \
        -v "${WORK}/containerd.d:/etc/k0s/containerd.d" \
        "${IMAGE}"
}

config="${WORK}/containerd.d/gvisor_runtime.toml"

# Puts a fake containerd into the bin dir, it only prints the given version line.
fake_containerd() {
    printf '#!/bin/sh\necho "%s"\n' "$1" > "${WORK}/bin/containerd"
    chmod +x "${WORK}/bin/containerd"
}

echo "== install twice on containerd 2 (second run is an upgrade)"
fake_containerd "containerd github.com/containerd/containerd/v2 v2.2.1 dea7da59"
run_installer
run_installer
grep -q '^version = 3$' "${config}" || fail "config is not version 3"
grep -q 'io.containerd.cri.v1.runtime' "${config}" || fail "config does not use the containerd 2 plugin name"

echo "== check installed files"
for f in runsc containerd-shim-runsc-v1 gvisor-bin/gvisor_sentry; do
    [ -x "${WORK}/bin/${f}" ] || fail "${f} is missing or not executable"
done

leftovers="$(find "${WORK}" -name '*.new' -o -name '*.old')"
[ -z "${leftovers}" ] || fail "temp files left behind: ${leftovers}"

echo "== check gVisor version"
version="$(docker run --rm "${IMAGE}" /artifacts/runsc --version)"
echo "${version}" | grep -q "release-${GVISOR_VERSION}" ||
    fail "want release-${GVISOR_VERSION}, got: ${version}"

echo "== check manifest"
grep -q "k0s-gvisor-plugin:${GVISOR_VERSION}\$" manifests/manifest.yaml ||
    fail "manifests/manifest.yaml does not use image tag ${GVISOR_VERSION}"

echo "PASS"
