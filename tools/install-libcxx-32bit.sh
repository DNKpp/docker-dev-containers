#!/usr/bin/env bash
# Installs the 32-bit libc++ next to the already installed 64-bit version.
#
# The amd64 and i386 packages can't be installed side by side, because both own the same files below
# /usr/lib/llvm-<version>/lib. Thus, the i386 packages are just unpacked and their libraries moved to /usr/lib32,
# which "clang -m32" and the 32-bit loader search by default. The headers are shared with the 64-bit version.
#
# usage: install-libcxx-32bit.sh <llvm-major-version>
set -euo pipefail

VERSION="$1"
TARGET_DIR="/usr/lib32"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

dpkg --add-architecture i386
apt-get update -y

# The names of the runtime packages differ between the releases, so let apt resolve them.
mapfile -t PACKAGES < <(
    apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances \
        "libc++-${VERSION}-dev:i386" "libc++abi-${VERSION}-dev:i386" \
    | grep -E '^(libc\+\+|libunwind).*:i386$' \
    | sort -u
)
echo "Unpacking ${PACKAGES[*]}"

chmod 755 "${WORK_DIR}"
cd "${WORK_DIR}"
apt-get download "${PACKAGES[@]}"
for package in *.deb; do
    dpkg -x "${package}" root
done

# Depending on the release, the actual files are located in either of these directories, with symlinks in the other.
# The multiarch directory must take precedence, because only its libc++.so is the proper linker script on all releases.
SOURCE_DIRS=("root/usr/lib/i386-linux-gnu" "root/usr/lib/llvm-${VERSION}/lib")
mkdir -p "${TARGET_DIR}"
for dir in "${SOURCE_DIRS[@]}"; do
    for file in "${dir}"/libc++.so "${dir}"/lib*.so.1 "${dir}"/lib*.a; do
        target="${TARGET_DIR}/$(basename "${file}")"
        if [ -e "${file}" ] && [ ! -e "${target}" ]; then
            cp -L "${file}" "${target}"
        fi
    done
done

for library in libc++abi libunwind; do
    if [ -e "${TARGET_DIR}/${library}.so.1" ]; then
        ln -sf "${library}.so.1" "${TARGET_DIR}/${library}.so"
    fi
done
ldconfig

# Don't leave the foreign architecture enabled for the users of the image.
dpkg --remove-architecture i386
apt-get clean
rm -rf /var/lib/apt/lists/*
