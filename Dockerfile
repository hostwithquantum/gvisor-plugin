# The build stage only downloads files, so it runs on the build platform (no QEMU needed).
FROM --platform=$BUILDPLATFORM alpine:3.25 AS build

# gVisor release, see https://gvisor.dev/docs/user_guide/install/#specific-release
# This is the single source for the version (Makefile and CI read it from here).
ARG GVISOR_VERSION=20261130.0
ARG TARGETARCH

WORKDIR /artifacts

# The tarball holds runsc, containerd-shim-runsc-v1 and gvisor-bin/ (sidecar binaries).
RUN case "${TARGETARCH}" in \
      amd64) ARCH="x86_64" ;; \
      arm64) ARCH="aarch64" ;; \
      *) echo "unsupported arch: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    URL="https://storage.googleapis.com/gvisor/releases/release/${GVISOR_VERSION}/${ARCH}" && \
    wget -q "${URL}/gvisor.tar.bz2" "${URL}/gvisor.tar.bz2.sha512" && \
    sha512sum -c gvisor.tar.bz2.sha512 && \
    tar -xjf gvisor.tar.bz2 && \
    rm -f gvisor.tar.bz2 gvisor.tar.bz2.sha512 && \
    chmod -R a+rX .

COPY gvisor.toml /artifacts/gvisor.toml


FROM alpine:3.25
COPY --from=build /artifacts /artifacts
COPY --chmod=755 install.sh /bin/install.sh

CMD ["/bin/install.sh"]
