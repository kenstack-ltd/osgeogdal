# Base image GDAL he thong 3.9.3 + Python deps da pin + user non-root.
# GDAL he thong cho gdalwarp, gdal_translate. Pin 3.9.3, doi version thi phai validate lai app.
# Build: xem README.md  ->  docker build --platform linux/amd64 -t sudoke/osgeogdal:ubuntu-small-3.9.3 .
FROM ghcr.io/osgeo/gdal:ubuntu-small-3.9.3

# PYTHONDONTWRITEBYTECODE: root filesystem chi doc, khong ghi .pyc
# HOME / CPL_TMPDIR tro vao /tmp (volume ghi duoc)
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_BREAK_SYSTEM_PACKAGES=1 \
    HOME=/tmp \
    CPL_TMPDIR=/tmp

# Compiler chi can luc build rasterio tu source (khop GDAL 3.9.3 cua base image, header co san), xoa sau khi cai xong
# Khong cai libgdal-dev cua apt: no keo GDAL khac ban
WORKDIR /app
COPY requirements.txt .
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3-pip python3-dev build-essential \
    && pip install --no-binary rasterio -r requirements.txt \
    && apt-get purge -y --auto-remove python3-dev build-essential \
    && rm -rf /var/lib/apt/lists/*

# Non-root 1000:1000 (khop POSIX user khi mount volume ngoai)
RUN groupadd -g 1000 app 2>/dev/null || true; useradd -u 1000 -g 1000 -M -s /usr/sbin/nologin app 2>/dev/null || true

USER 1000:1000
