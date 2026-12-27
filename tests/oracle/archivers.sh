#!/bin/sh
# archivers.sh PROGRAM FOLDER: bsdtar and unzip unpack what the library wrote; bsdtar, zip and ditto pack it again for the library.
# ditto comes with macOS only, so this test runs there. Without a tool it says so and fails: nothing was compared.
missing=
for tool in bsdtar unzip zip ditto; do command -v $tool >/dev/null || missing="$missing $tool"; done
[ -z "$missing" ] || { echo "not available here:$missing" >&2; exit 1; }
export TZ=UTC COPYFILE_DISABLE=1 LC_ALL=en_US.UTF-8
"$1" write "$2" || exit 1
i=0
while [ $i -lt 24 ]; do
  t=$2/$i.t z=$2/$i.z u=$2/$i.u; mkdir "$t" "$z" "$u" || exit 1
  bsdtar -xf "$2/$i.tar" -C "$t" && bsdtar -xf "$2/$i.zip" -C "$z" && unzip -tq "$2/$i.zip" >/dev/null && diff -r "$t" "$z" || exit 1
  bsdtar --no-xattrs --format pax -cf "$2/$i.pax" -C "$t" . && bsdtar --no-xattrs --format gnutar -cf "$2/$i.gnutar" -C "$t" . || exit 1
  [ $((i % 2)) = 1 ] || bsdtar --no-xattrs --format ustar -cf "$2/$i.ustar" -C "$t" . || exit 1
  bsdtar --no-xattrs --format zip -cf "$2/$i.bsdzip" -C "$z" . || exit 1
  (cd "$z" && zip -qyXr - .) >"$2/$i.infozip" && ditto -ck --norsrc --noextattr "$z" "$2/$i.ditto" || exit 1
  i=$((i + 1))
done
"$1" read "$2"
