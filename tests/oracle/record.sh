#!/bin/sh
# record.sh tar|zip|store PROGRAM FOLDER: how tests/oracle/src/Stored.ob was made. Only needed to record other archives.
#   tar     on Linux: GNU tar packs the seeded folders 0 to 23 as FOLDER/N.tar
#   zip     on macOS: zip packs the seeded folders 24 to 47 as FOLDER/N.zip
#   store   print Stored.ob from a FOLDER with both. Every archive must hold what its seed says
set -eu
program=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); cd "$3"
[ "$1" != store ] || exec "$program" store .
export TZ=UTC; "$program" trees .
if [ "$1" = tar ]; then
  tar --version | grep -q '(GNU tar)'
  at() { touch -h -d "@$1" "$2"; }
  i=0
  while [ $i -lt 24 ]; do
    case $((i % 4)) in 0) format=gnu ;; 1) format=pax ;; 2) format=ustar ;; 3) format=v7 ;; esac
    (cd $i && . ../$i.sh && tar --format=$format --owner=user:1000 --group=user:1000 --no-recursion --null --verbatim-files-from \
      -cf ../$i.tar -T ../$i.names)
    i=$((i + 1))
  done
else
  at() { touch -h -d "$(date -u -r "$1" +%Y-%m-%dT%H:%M:%SZ)" "$2"; }
  i=24
  while [ $i -lt 48 ]; do
    (cd $i && . ../$i.sh && case $((i % 6)) in
      0) zip -qy ../$i.zip -@ <../$i.names ;;
      1) zip -qy -fz ../$i.zip -@ <../$i.names ;;
      2) zip -qy -fd ../$i.zip -@ <../$i.names ;;
      3) zip -qyX ../$i.zip -@ <../$i.names ;;
      4) zip -qy0 ../$i.zip -@ <../$i.names ;;
      5) zip -qy9 ../$i.zip -@ <../$i.names ;;
    esac)
    i=$((i + 1))
  done
fi
