# k0s gVisor Plugin

This repo provides a plugin "installer" for k0s to setup [gVisor runtime](https://gvisor.dev/).

It leverages the new k0s containerd plugin "framework" to dynamically configure k0s managed containerd.

## Requirements

- k0s 1.36 or newer (containerd 2, config `version = 3`)
- Linux 5.6 or newer on the nodes

## Running the installer

Apply the manifest from the latest release:

```sh
kubectl apply -f https://github.com/hostwithquantum/gvisor-plugin/releases/latest/download/manifest.yaml
```

The manifest in [manifests/](manifests/) is the template for it.

Essentially it runs as a `DaemonSet` and does the following:

- Drops gVisor binaries (`runsc`, `containerd-shim-runsc-v1`, `gvisor-bin/`) into k0s bin dir at `/var/lib/k0s/bin`
- Drops gVisor CRI plugin configuration into `/etc/k0s/containerd.d/`

Once k0s sees the drop-in configuration it will automatically reload the containerd configuration.

The installer checks the node's `containerd --version` first.
On containerd 1 (k0s 1.35 and older) it stops with an error and writes nothing.
If your cluster has such nodes, keep the installer off them with a `nodeSelector`.

If you do not wish to install gVisor on all worker nodes you can customize the manifest with your own `nodeSelector`.

## Running a pod using gVisor

You can simply create a pod using the newly installed gVisor runtime:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-gvisor
spec:
  runtimeClassName: gvisor
  containers:
  - name: nginx
    image: docker.io/nginx:1-alpine
```

The key here is `runtimeClassName: gvisor` which instructs containerD to use gVisor (`runsc`) runtime when it creates the container.

Once the pod is running exec into the pod and check that gVisor is being used:

```sh
$ kubectl exec -it  nginx-gvisor -- dmesg
[   0.000000] Starting gVisor...
```

Vóila, now your Nginx is executed using gVisor.


## Releases

The gVisor version is pinned in the [Dockerfile](Dockerfile) (`GVISOR_VERSION`).
To update gVisor, change it there and in [manifests/manifest.yaml](manifests/manifest.yaml).

Each merge to `main` pushes these images to `r.planetary-quantum.com/runway-public/k0s-gvisor-plugin`:

- `<gvisor version>-<run number>` (fixed, used by the release manifest)
- `<gvisor version>` and `latest` (moving)

It also creates a GitHub release with the pinned `manifest.yaml` attached.

## Development

```sh
make build    # build the image
make test     # run the installer against .dev/test
make lint     # shellcheck, hadolint, actionlint (via docker)
make run-dev  # run the installer into .dev/
```

## Supported archs

Currently gVisor supports `amd64` and `arm64` architectures and thus this installer also supports those.

