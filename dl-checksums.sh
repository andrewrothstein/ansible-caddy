#!/usr/bin/env sh
set -e
APP=caddy
GHUSER=caddyserver
MIRROR=https://github.com/${GHUSER}/${APP}/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl() {
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local archive_type="${5:-tar.gz}"
    local platform="${os}_${arch}"
    local file="${APP}_${ver}_${platform}.${archive_type}"
    local url="${MIRROR}/v${ver}/${file}"
    local shasum
    shasum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if [ -z "$shasum" ]; then
        echo "ERROR: $file not found in checksums for $ver" >&2
        exit 1
    fi
    # upstream publishes sha512 sums
    if ! printf '%s' "$shasum" | grep -Eq '^[0-9a-f]{128}$'; then
        echo "ERROR: invalid sha512 '$shasum' for $file in $ver" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha512:%s\n" "$platform" "$shasum"
}

dl_ver() {
    local ver="$1"
    local url="${MIRROR}/v${ver}/${APP}_${ver}_checksums.txt"
    local lchecksums="${DIR}/${APP}_${ver}_checksums.txt"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"; then
        echo "ERROR: failed to download $url" >&2
        exit 1
    fi

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" freebsd amd64
    dl "$ver" "$lchecksums" freebsd arm64
    dl "$ver" "$lchecksums" freebsd armv6
    dl "$ver" "$lchecksums" freebsd armv7
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" linux armv5
    dl "$ver" "$lchecksums" linux armv6
    dl "$ver" "$lchecksums" linux armv7
    dl "$ver" "$lchecksums" linux ppc64le
    dl "$ver" "$lchecksums" linux s390x
    dl "$ver" "$lchecksums" mac amd64
    dl "$ver" "$lchecksums" mac arm64
    dl "$ver" "$lchecksums" windows amd64 zip
    dl "$ver" "$lchecksums" windows arm64 zip
}

for v in "${@:-2.11.9}"; do
    dl_ver "$v"
done
