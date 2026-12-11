# GDAL base image (`sudoke/osgeogdal`)

Base Docker image with system GDAL, pinned Python packages, and a non-root user. It holds everything that rarely changes and is slow to build, so an application image only needs to copy its code on top of it.

| Item | Value |
|----|----|
| Image name | `sudoke/osgeogdal:ubuntu-small-3.9.3` |
| Parent image | `ghcr.io/osgeo/gdal:ubuntu-small-3.9.3` (GDAL 3.9.3, Ubuntu 24.04, Python 3.12) |
| Python packages | `rasterio==1.4.3` (built from source against the system GDAL), `numpy==1.26.4`, `requests==2.34.2` |
| User | `1000:1000`, non-root |
| Platform | `linux/amd64` (x86 hosts such as AWS Fargate; an `arm64` image will not run there) |
| Size | about 470 MB |

GDAL 3.9.3 is the version the applications on this image were validated with. Do not change the GDAL version without repeating that validation (see "When to rebuild").

## Prerequisites

1. **Docker** 24 or later (Docker Desktop, OrbStack, or Docker Engine). Check: `docker version`.
2. **Disk**: at least 5 GB free for layers and build cache.
3. **Network**: HTTPS access to `ghcr.io` (parent image, public, no login), Ubuntu apt mirrors, and `pypi.org`.
4. **Build time**: about 1 to 2 minutes on an x86 machine. On Apple Silicon the `linux/amd64` build runs under emulation and takes about 6 to 7 minutes (rasterio is compiled), which is normal. Later builds reuse the cache.
5. **Apple Silicon only**: the Docker runtime must be able to run `amd64` images (Rosetta or QEMU). Docker Desktop and OrbStack do this by default. Always pass `--platform linux/amd64`; an `arm64` image will not run on Fargate.
6. **Files in this folder** (all are the build context, nothing else is needed):
   - `Dockerfile`
   - `requirements.txt` (the pinned Python packages)

## Build

Run from this folder:

```bash
docker build --platform linux/amd64 -t sudoke/osgeogdal:ubuntu-small-3.9.3 .
```

## Verify

```bash
# GDAL command line tools exist, version 3.9.3
docker run --rm --platform linux/amd64 --entrypoint gdalinfo sudoke/osgeogdal:ubuntu-small-3.9.3 --version

# rasterio is linked to GDAL 3.9.3 (expected: 1.4.3 3.9.3 1.26.4 2.34.2)
docker run --rm --platform linux/amd64 --entrypoint python3 sudoke/osgeogdal:ubuntu-small-3.9.3 \
  -c "import rasterio,numpy,requests;print(rasterio.__version__,rasterio.__gdal_version__,numpy.__version__,requests.__version__)"

# runs as 1000:1000
docker run --rm --platform linux/amd64 --entrypoint id sudoke/osgeogdal:ubuntu-small-3.9.3
```

If `rasterio` fails with `libgdal.so.<n>: cannot open shared object file`, rasterio was built against a different GDAL than the one in the image. Do not add `libgdal-dev` from apt; the parent image already ships the matching headers.

## Use it

An application Dockerfile starts with `FROM sudoke/osgeogdal:ubuntu-small-3.9.3`. The base must exist on the machine that builds the application image:

- **Local build**: build the base first (above).
- **Another machine or CI**: it cannot see your local image. Push the base to a registry that machine can read (see below), or build it there too.

## Publishing the base (optional)

Only needed if another machine must pull it. The name `sudoke/...` is a Docker Hub style namespace.

- Push to a **private** repository only. The image contains no secrets, but it is internal build infrastructure.
- Do not make the repository public.
- Use `docker login` with an access token typed at the prompt; never put the token on the command line or in a file in git.

```bash
docker login
docker push sudoke/osgeogdal:ubuntu-small-3.9.3
```

The final application image is pushed to the deployment registry (for example Amazon ECR). The runtime pulls from there only, so the base is needed at build time, not at run time.

## When to rebuild

| Change | Action |
|----|----|
| Edit `requirements.txt` here (new version, security fix) | Rebuild the base, then rebuild the application image. The application image does not install these packages itself, so a version change in the application's own `requirements.txt` alone has no effect on the image. Keep both files identical. |
| New GDAL version | Change the tag in `FROM` and in the image name, rebuild, then rerun the application's validation. |
| Security update of Ubuntu or the parent image | Rebuild with `--pull --no-cache`, then rerun the application's validation. |

## Security notes

- Parent image tag is pinned (no `latest`).
- Runs as non-root. Compilers (`build-essential`, `python3-dev`) are removed in the same layer after rasterio is built.
- Check Python packages for known vulnerabilities before changing a pin: `pip-audit -r requirements.txt`.
- No credentials or secrets are baked into the image.
