# look.sh <name> [distance]: background as png, png@2x and tiff
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/dmg/out"; cd "$here/../../.build/dmg"; ./draw/draw out/$1.png 1 $2 && ./draw/draw out/$1@2x.png 2 $2 && tiffutil -cathidpicheck out/$1.png out/$1@2x.png -out out/$1.tiff
