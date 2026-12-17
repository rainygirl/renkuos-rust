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
# The Linux build of `package` keeps file attributes in its build tree's
# attribute emulation, <GEN>/attributes/<inode>/, which never forgets a
# deleted file's: an extracted file that gets a reused inode would carry a
# stranger's attributes into the package. So the tool runs with a private
# copy of its libraries, made for each run, whose emulation uses an empty
# directory of the run (the path built into libroot_build.so swapped for one
# of the same length); the shared database is neither read nor changed. The
# script fails unless the new package has exactly the original's attributes.
#
#   CONTAINER  default haiku-builder
#   GEN        default /root/renku-arm64-work/generated.arm64 (package tool)
#   REVISION   default: the original's + 1
set -e
IN="${1:?haiku_devel hpkg}"
OUTDIR="${2:-$(pwd)}"
CONTAINER="${CONTAINER:-haiku-builder}"
GEN="${GEN:-/root/renku-arm64-work/generated.arm64}"
P="$GEN/objects/linux/arm64/release/tools/package/package"
W=/tmp/haiku-devel-$$

docker exec -i "$CONTAINER" sh -c "rm -rf $W; mkdir -p $W/s; cat > $W/in.hpkg" < "$IN"
trap 'docker exec "$CONTAINER" rm -rf "$W"' EXIT

docker exec -i "$CONTAINER" sh -s "$GEN/objects/linux/lib" "$W" <<'EOS'
set -e
mkdir -p "$2/lib" && cp "$1"/*.so "$2/lib/"
old=$(grep -ao '/[[:alnum:]/._-]*/attributes' "$2/lib/libroot_build.so" | head -1)
new="$2/a"; while [ ${#new} -lt ${#old} ]; do new="${new}a"; done
[ -n "$old" ] && [ ${#new} -eq ${#old} ] || { echo "cannot redirect $old" >&2; exit 1; }
OLD=$old NEW=$new perl -0777 -pi -e 's/\Q$ENV{OLD}\E\0/$ENV{NEW}\0/' "$2/lib/libroot_build.so"
grep -q "$new" "$2/lib/libroot_build.so" && mkdir "$new"
EOS

INFO="$(docker exec "$CONTAINER" sh -c "
	set -e
	export LD_LIBRARY_PATH=$W/lib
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

# the original's file attributes, no others: entry name, attribute name,
# size and type of each, compared as sorted lists
docker exec "$CONTAINER" sh -c "
	set -e
	export LD_LIBRARY_PATH=$W/lib
	$P create -z zlib -C $W/s $W/out.hpkg >&2
	for p in in out; do
		$P list -a $W/\$p.hpkg |
			awk '/^ *</ { print e \" \" \$0; next } { e = \$0; sub(/ +[0-9].*/, \"\", e) }' |
			LC_ALL=C sort > $W/\$p.attrs
	done
	cmp -s $W/in.attrs $W/out.attrs || {
		echo 'the new package has other file attributes than the original:' >&2
		diff $W/in.attrs $W/out.attrs | head -20 >&2; exit 1; }"
docker exec "$CONTAINER" cat "$W/out.hpkg" > "$OUTDIR/$OUT"
ls -la "$OUTDIR/$OUT"
