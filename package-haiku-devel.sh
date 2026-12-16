#!/bin/sh
# Repackages a haiku_devel built by the RENKU arm64 system build for the
# "RENKU Apps" repository, which rust_bin (and gcc) depend on: the arm64
# image ships no haiku_devel of its own.
#
#   ./package-haiku-devel.sh <haiku_devel-...-arm64.hpkg> [<output dir>]
#
# A haiku_devel from the Haiku build system requires exactly its own haiku
# (haiku == <version>). The arm64 image is rebuilt for every release and its
# haiku version changes each time (r1~beta6_hrev60072_578_dirty, then
# ..._2419_dirty, ...), so a pinned haiku_devel stops installing, and with it
# rust_bin and gcc, as soon as a new image is out. The contents do not need
# the pin to link programs: develop/lib's shared libraries are symlinks to
# the running system's own (lib/libroot.so, ...), and the start-up objects,
# static glue and headers change little between builds. So the repackaged
# one requires haiku >= the version it was built for; files and attributes
# stay as they are, only .PackageInfo changes (revision +1, vendor and
# packager RENKU). Compression: zlib, as the original.
#
#   CONTAINER  default haiku-builder
#   GEN        default /root/renku-arm64-work/generated.arm64 (package tool)
#   LIBS       copy of GEN's objects/linux/lib whose libroot_build.so keeps
#              attributes in STORE instead of GEN's shared store (made here if
#              missing), default /root/haiku-devel-lib
#   REVISION   default: the original's + 1
set -e
IN="${1:?haiku_devel hpkg}"
OUTDIR="${2:-$(pwd)}"
CONTAINER="${CONTAINER:-haiku-builder}"
GEN="${GEN:-/root/renku-arm64-work/generated.arm64}"
LIBS="${LIBS:-/root/haiku-devel-lib}"
ORIGSTORE="$GEN/attributes"
# same length as ORIGSTORE, so the path can be patched in place
STORE="$(printf '%s' /root/haiku-devel-attrs/ \
	| awk -v n=${#ORIGSTORE} '{ s = $0; while (length(s) < n) s = s "0"; print s }')"
P="$GEN/objects/linux/arm64/release/tools/package/package"
W=/tmp/haiku-devel-$$

docker exec -i "$CONTAINER" sh -c "rm -rf $W; mkdir -p $W/s; cat > $W/in.hpkg" < "$IN"
trap 'docker exec "$CONTAINER" rm -rf "$W" "$STORE"' EXIT

INFO="$(docker exec "$CONTAINER" sh -c "
	set -e
	if [ ! -f $LIBS/libroot_build.so ]; then
		rm -rf $LIBS; cp -R $GEN/objects/linux/lib $LIBS
		perl -pi -e 's{\Q$ORIGSTORE\E}{$STORE}g' $LIBS/libroot_build.so
		grep -q '$STORE' $LIBS/libroot_build.so
	fi
	export LD_LIBRARY_PATH=$LIBS
	rm -rf $STORE; mkdir -p $STORE
	$P extract -C $W/s $W/in.hpkg >&2
	cat $W/s/.PackageInfo")"

NAME="$(printf '%s\n' "$INFO" | awk '$1 == "name" { print $2 }')"
ARCH="$(printf '%s\n' "$INFO" | awk '$1 == "architecture" { print $2 }')"
FULL="$(printf '%s\n' "$INFO" | awk '$1 == "version" { print $2 }')"
[ "$NAME" = haiku_devel ] || { echo "not a haiku_devel package: $NAME" >&2; exit 1; }
VER="${FULL%-*}"
REVISION="${REVISION:-$(( ${FULL##*-} + 1 ))}"
OUT="$NAME-$VER-$REVISION-$ARCH.hpkg"

cat <<INFO | docker exec -i "$CONTAINER" sh -c "cat > $W/s/.PackageInfo"
name			haiku_devel
version			$VER-$REVISION
architecture	$ARCH
summary			"The Haiku base system development files"
description		"The headers, start-up objects, static glue code and library symlinks needed to build software for the Haiku base system (RENKU arm64 system build $VER). Repackaged by RENKU to require that haiku version or later instead of exactly it, so that gcc and rust_bin keep installing on newer RENKU arm64 images, which ship no haiku_devel of their own."
packager		"RENKU <renku@localhost>"
vendor			"RENKU"
copyrights		{ "2001-2026 Haiku, Inc. et al" }
licenses		{ "MIT" }
urls			{ "https://www.haiku-os.org" }
provides		{ haiku_devel = $VER compat >= r1~alpha1 }
requires		{ haiku >= $VER base }
INFO

docker exec "$CONTAINER" sh -c "
	set -e
	export LD_LIBRARY_PATH=$LIBS
	$P create -z zlib -C $W/s $W/out.hpkg >&2"
docker exec "$CONTAINER" cat "$W/out.hpkg" > "$OUTDIR/$OUT"
ls -la "$OUTDIR/$OUT"
