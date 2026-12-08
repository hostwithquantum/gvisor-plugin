IMAGE ?= r.planetary-quantum.com/runway-public/k0s-gvisor-plugin
GVISOR_VERSION := $(shell sed -n 's/^ARG GVISOR_VERSION=//p' Dockerfile)
# Image tag used in the release manifest.
VERSION ?= $(GVISOR_VERSION)

LINT = docker run --rm -v "$(CURDIR):/src" -w /src

.PHONY: build test lint run-dev gvisor-version release-manifest

build:
	docker build -t $(IMAGE):dev .

test: build
	./test/install_test.sh $(IMAGE):dev $(GVISOR_VERSION)

lint:
	$(LINT) koalaman/shellcheck:stable install.sh test/install_test.sh
	$(LINT) hadolint/hadolint hadolint Dockerfile
	$(LINT) rhysd/actionlint:latest -color

# Runs the installer against local folders in .dev/ so you can look at the result.
# The installer asks containerd for its version, so a fake one is put in place.
run-dev: build
	mkdir -p .dev/bin .dev/containerd.d
	printf '#!/bin/sh\necho "containerd dev v2.2.1 dev"\n' > .dev/bin/containerd
	chmod +x .dev/bin/containerd
	docker run --rm \
		--user "$$(id -u):$$(id -g)" \
		-v "$(CURDIR)/.dev/bin:/var/lib/k0s/bin" \
		-v "$(CURDIR)/.dev/containerd.d:/etc/k0s/containerd.d" \
		$(IMAGE):dev
	ls -lR .dev

gvisor-version:
	@echo $(GVISOR_VERSION)

# Writes dist/manifest.yaml with the image pinned to VERSION.
release-manifest:
	mkdir -p dist
	sed 's|\(image: $(IMAGE)\):.*|\1:$(VERSION)|' manifests/manifest.yaml > dist/manifest.yaml
	grep -q 'image: $(IMAGE):$(VERSION)$$' dist/manifest.yaml
