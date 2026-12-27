#!/bin/sh
set -eu

# Use the distro interpreter, except where the default falls below 3.9
# or a rolling release has moved past the newest supported Python.
python=python3
case "$BASE" in
    */archlinux:*)
        pacman-key --init
        pacman-key --populate
        pacman -Sy --noconfirm --disable-sandbox archlinux-keyring
        pacman -Syu --noconfirm --disable-sandbox python python-pip
        pacman -Scc --noconfirm
        ;;
    */debian:*|*/ubuntu:*)
        if [ "$BASE" = docker.io/library/ubuntu:20.04 ]; then
            python=python3.9
        fi
        apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install --yes --no-install-recommends \
            ca-certificates "$python" "$python-venv"
        rm -rf /var/lib/apt/lists/*
        ;;
    */fedora:*)
        python=python3.14
        dnf --assumeyes install --nodocs "$python" python3-pip
        dnf clean all
        ;;
    */photon:*)
        tdnf install --assumeyes python3 python3-pip python3-xml
        tdnf clean all
        ;;
    */ubi:*)
        case "$BASE" in
            */ubi8/*) python=python3.9 ;;
        esac
        dnf --assumeyes install --nodocs "$python" "$python-pip"
        dnf clean all
        ;;
    */bci-base:*|*/leap:*|*/tumbleweed:*)
        case "$BASE" in
            */bci-base:15.*) python=python3.11 ;;
            */tumbleweed:*) python=python3.14 ;;
            *) python=python3.13 ;;
        esac
        package=$(echo "$python" | tr -d .)
        zypper --non-interactive install --no-recommends "$package" "$package-pip"
        zypper clean --all
        ;;
    *)
        echo "No fixture bootstrap for $BASE" >&2
        exit 1
        ;;
esac

"$python" -m venv /opt/venv
export PATH="/opt/venv/bin:$PATH"
python3 --version
version=$(python3 -c 'import sys; print("py%d%d" % sys.version_info[:2])')
# Older distributions ship pip without support for current manylinux wheels.
# Reuse the Python 3.9-compatible bootstrap lock used by tools/update-lockfiles.
if [ "$version" = py39 ]; then
    python3 -m pip install --no-cache-dir --require-hashes --requirement /opt/pip-tools.txt
fi
python3 -m pip install --no-cache-dir --require-hashes --requirement "/opt/lockfiles/$version/requirements.txt"
