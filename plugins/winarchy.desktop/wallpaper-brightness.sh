#!/bin/bash
# How bright the wallpaper is behind the desktop icons, 0 to 1, for
# Desktop.qml: wallpaper-brightness.sh picture
# The wallpaper fills the screen centred (cover); this measures the strip of
# it where the icon columns are. Prints nothing for what it will not open.
#
# Checked before it is decoded: a regular file of at most 100 MB, one of the
# picture types below, and from its header at most 16384 pixels a side and 50
# megapixels. Decoded with 1 GB of memory at most, nothing on disk, 2 threads
# and 10 seconds.
picture=$(readlink -f -- "$1") || exit 1
[[ -f $picture && $(stat -c %s -- "$picture") -le 104857600 ]] || exit 1
case $(timeout 2 file -b --mime-type -- "$picture") in
  image/png) type=png ;;
  image/jpeg) type=jpeg ;;
  image/webp) type=webp ;;
  image/gif) type=gif ;;
  image/avif) type=avif ;;
  image/jxl) type=jxl ;;
  image/bmp) type=bmp ;;
  *) exit 1 ;;
esac
limits=(-limit memory 1GiB -limit map 1GiB -limit disk 0 -limit area 50MP
        -limit width 16KP -limit height 16KP -limit thread 2 -limit time 8)
# Named with its type, so ImageMagick does not pick another reader by name.
size=$(timeout -k 1 3 magick identify "${limits[@]}" -ping -format '%w %h\n' "$type:$picture[0]" 2>/dev/null | head -n 1)
read -r width height <<<"$size"
[[ $width =~ ^[0-9]{1,5}$ && $height =~ ^[0-9]{1,5}$ ]] || exit 1
(( width > 0 && height > 0 && width <= 16384 && height <= 16384 && width * height <= 50000000 )) || exit 1
# A JPEG is read at a smaller size to begin with.
timeout -k 1 10 nice magick "${limits[@]}" -define jpeg:size=960x600 "$type:$picture[0]" \
  -resize '480x300^' -gravity center -extent 480x300 \
  -gravity northwest -crop 64x300+0+0 +repage -colorspace Gray -format '%[fx:mean]' info: 2>/dev/null | head -c 64
