# make.sh <hero|mood> <period> <end> <fade> <first> <out.gif>
# The hero in the README: make.sh hero 168 2340 42 84 out/hero.gif
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$here/../../.build/gifs/out"; cd "$here/../../.build/gifs"; export SWIFT_DETERMINISTIC_HASHING=1; T=tmp-$1; mkdir -p $T
./gifs make $1 $2 $3 $4 $5 $T
ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 16x16 -i $T/$1.pal -frames:v 1 $T/pal.png
ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s $(cat $T/$1.size) -framerate 12 -i $T/$1.rgba -i $T/pal.png -lavfi "[0][1]paletteuse=dither=none:alpha_threshold=128" -loop 0 $6
python3 -I "$here/corners.py" $6 $([ $1 = hero ] && echo --clear)
ffmpeg -v error -y -i $6 -fps_mode passthrough -f rawvideo -pix_fmt rgba $T/back.rgba
echo "$1: $(./gifs same $T/$1.rgba $T/back.rgba), $(stat -f %z $6) bytes"
