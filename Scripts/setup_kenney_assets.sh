#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

SRC="Assets-source/kenney-ui/PNG"
CAT="aplikacjadonauki/aplikacjadonauki/Assets.xcassets"

add() {
    local name="$1"
    local color="$2"
    local file="$3"
    local dir="$CAT/$name.imageset"

    mkdir -p "$dir"
    cp "$SRC/$color/Default/$file.png" "$dir/$name.png"
    cp "$SRC/$color/Double/$file.png" "$dir/$name@2x.png"

    cat > "$dir/Contents.json" <<JSON
{
  "images" : [
    { "idiom" : "universal", "filename" : "$name.png", "scale" : "1x" },
    { "idiom" : "universal", "filename" : "$name@2x.png", "scale" : "2x" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
}

add kenneyPanel          Grey    button_rectangle_depth_gradient
add kenneyButtonGreen    Green   button_round_depth_gradient
add kenneyButtonBlue     Blue    button_round_depth_gradient
add kenneyButtonSquare   Blue    button_square_depth_gradient
add kenneyCheckboxOff    Grey    check_round_grey
add kenneyCheckboxOn     Green   check_round_color
add kenneyCheckmark      Green   icon_checkmark
add kenneyCross          Red     icon_cross
add kenneyStar           Yellow  star
add kenneyStarOutline    Grey    star_outline
add kenneyBarTrack       Grey    slide_horizontal_grey
add kenneyBarFill        Yellow  slide_horizontal_color

printf 'Gotowe. Dodano assetów: 12\n'
printf 'Jeśli Xcode ich nie widzi: Product > Clean Build Folder i uruchom ponownie.\n'
