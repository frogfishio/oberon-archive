#!/bin/sh
# unpack.sh PROGRAM FOLDER: the program of examples/unpack with archives that zip makes. It needs macOS, whose file system
# takes two spellings of one name for the same. FOLDER is empty.
program=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); cd "$2" || exit 1
fail() { echo "unpack.sh: $1"; exit 1; }

# Nothing beside the new folder is touched, whatever it is called, and neither is a folder that is there.
mkdir in; echo tide >in/tide.txt; mkdir in/deep; echo low >in/deep/low.txt; mkdir in/empty; : >in/nothing
head -c 40000 /dev/zero >in/zeros; (cd in && zip -qr ../plain.zip .)
for name in new-part new-probe new-probe-1; do echo mine >$name; done
[ "$("$program" plain.zip new)" = done ] || fail 'plain.zip'
diff -r in new || fail 'the content differs'
for name in new-part new-probe new-probe-1; do [ "$(cat $name)" = mine ] || fail "$name was changed"; done
"$program" plain.zip new && fail 'it unpacked into a folder that was there'
diff -r in new || fail 'a folder that was there was changed'

# A link is named and left out.
mkdir with; echo a >with/a; ln -s a with/link; (cd with && zip -qry ../link.zip a link)
[ "$("$program" link.zip linked)" = "link is a link and was left out
done" ] || fail 'link.zip'
[ "$(ls linked)" = a ] || fail 'the link was made'

# An unsafe entry stops the program, which names it. zip makes it with a name of the same length, which is then changed.
mkdir bad; echo a >bad/first; echo b >bad/xx_out; (cd bad && zip -qX ../bad.zip first xx_out)
LC_ALL=C sed 's#xx_out#../out#g' bad.zip >unsafe.zip
[ "$("$program" unsafe.zip refused)" = "stopped: ../out: the name leads to a parent folder" ] || fail 'unsafe.zip'
[ ! -e out ] && [ "$(ls refused)" = first ] || fail 'the unsafe entry left something'
LC_ALL=C sed "s#xx_out#xx$(printf '\033')out#g" bad.zip >control.zip
[ "$("$program" control.zip control)" = "stopped: xx?out: the name contains a control character" ] || fail 'control.zip'

# Two spellings of one name: both are named, the first file stays, and the folder that was made to find out is gone, although
# the archive has files with its names.
small=$(printf 'é'); large=$(printf 'É')
mkdir one two; for name in probe-1 probe-2 $small.txt; do echo first >one/$name; done; echo second >two/$large.txt
(cd one && zip -qX ../pair.zip probe-1 probe-2 $small.txt); (cd two && zip -qX ../pair.zip $large.txt)
[ "$("$program" pair.zip pair)" = "stopped: /$large.txt and /$small.txt are one name on this system" ] || fail 'pair.zip'
[ "$(cat pair/$large.txt)" = first ] && [ "$(ls pair | wc -l | tr -d ' ')" = 3 ] || fail 'the pair left something else'

# Links are the reason to stop: both entries of this archive are safe by their text, but on this system the second goes through the first.
mkdir -p way/a/b/$small; ln -s ../../.. way/a/b/$small/s; (cd way && zip -qry ../second.zip a/b/$small/s)
rm -r way; mkdir -p way/a/b; ln -s ../.. way/a/b/$small; (cd way && zip -qry ../way.zip a/b/$small)
[ "$("$program" way.zip links)" = "a/b/$small is a link and was left out
done" ] || fail 'way.zip'
[ "$("$program" second.zip links2)" = "a/b/$small/s is a link and was left out
done" ] || fail 'second.zip'

# Twice the folders take about twice the time, not four times.
mkdir many; i=0; while [ $i -lt 8000 ]; do echo many/deep/d$i/f; i=$((i + 1)); done >names
sed 's#/f$##' names | xargs mkdir -p; xargs touch <names
sed -n 1,2000p names | zip -q -@ some.zip; zip -q -@ all.zip <names
spent() { /usr/bin/time -p "$program" $1 $2 2>&1 | awk '/^user|^sys/ { n += $2 } END { print int(n * 100) + 1 }'; }
some=$(spent some.zip some); all=$(spent all.zip all)
[ "$(find all -type f | wc -l | tr -d ' ')" = 8000 ] || fail 'all.zip'
[ "$all" -le $((some * 8 + 20)) ] || fail "2000 folders took $some and 8000 took $all hundredths of a second"

# Names that somebody chose take as long as others. Each of these is made of twelve pieces, Aa or BB. A number that is made from a name one
# character after the other, times 31, is the same for all of them, so a table that is ordered by such a number would be one long list.
words() { awk -v a=$1 -v b=$2 'BEGIN { for (i = 0; i < 4096; i++) { n = i; w = ""; for (k = 0; k < 12; k++) { w = w (n % 2 ? a : b); n = int(n / 2) } print "d/" w "/f" } }'; }
for kind in chosen usual; do
  mkdir $kind; if [ $kind = chosen ]; then words Aa BB; else words Aa Cb; fi >names
  (cd $kind && sed 's#/f$##' ../names | xargs mkdir -p && xargs touch <../names && zip -q -@ ../$kind.zip <../names)
done
usual=$(spent usual.zip usual-out); chosen=$(spent chosen.zip chosen-out)
[ "$(find chosen-out -type f | wc -l | tr -d ' ')" = 4096 ] || fail 'chosen.zip'
[ "$chosen" -le $((usual * 2 + 20)) ] || fail "4096 usual folders took $usual and 4096 with chosen names $chosen hundredths of a second"
