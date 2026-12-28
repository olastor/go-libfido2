#!/usr/bin/env bash
# Cross-compiles the vendored libcbor.a files. Needs git, cmake and zig 0.17.1.
set -euo pipefail

commit=159421e6d116eec67e0eb7150940c27767298f37 # v0.15.2
root="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone -q https://github.com/PJK/libcbor.git "$work/src"
git -C "$work/src" checkout -q "$commit"

printf '#!/bin/sh\nexec zig ar "$@"\n' > "$work/ar"
printf '#!/bin/sh\nexec zig ranlib "$@"\n' > "$work/ranlib"
chmod +x "$work/ar" "$work/ranlib"

for target in amd64:x86_64 arm64:aarch64; do
	arch="${target%%:*}"
	cmake -S "$work/src" -B "$work/$arch" \
		-DCMAKE_SYSTEM_NAME=Generic \
		-DCMAKE_C_COMPILER="zig;cc;-target;${target#*:}-macos.11.0" \
		-DCMAKE_AR="$work/ar" \
		-DCMAKE_RANLIB="$work/ranlib" \
		-DCMAKE_C_FLAGS="-g0 -ffile-prefix-map=$work=." \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
		-DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF \
		-DBUILD_SHARED_LIBS=OFF \
		-DWITH_EXAMPLES=OFF
	cmake --build "$work/$arch" --target cbor
	cp "$(find "$work/$arch" -name libcbor.a)" "$root/$arch/lib/libcbor.a"
done
