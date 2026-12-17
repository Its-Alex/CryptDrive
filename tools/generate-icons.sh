#!/usr/bin/env bash
# Regenerates every platform's app icon from the two masters in tools/icon:
# rounded.png (the tile on a transparent canvas) and square.png (the same
# artwork edge to edge, for platforms that cut their own shape).
# Needs ImageMagick 7 (magick).
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
app="$repo/app"
rounded="$repo/tools/icon/rounded.png"
square="$repo/tools/icon/square.png"
background='#0D1426'

resize() { magick "$1" -filter Lanczos -resize "$2x$2" -strip "$3"; }

android="$app/android/app/src/main/res"
while read -r density legacy foreground; do
	mkdir -p "$android/mipmap-$density"
	resize "$rounded" "$legacy" "$android/mipmap-$density/ic_launcher.png"
	# Launchers cut their shape out of the middle 72 of the 108 dp layer and guarantee
	# only a 66 dp circle: at 68 % the lock and the drive stay inside that circle.
	magick "$square" -filter Lanczos -resize 68% -background none -gravity center -extent 1024x1024 \
		-resize "${foreground}x${foreground}" -strip "$android/mipmap-$density/ic_launcher_foreground.png"
done <<'DENSITIES'
mdpi 48 108
hdpi 72 162
xhdpi 96 216
xxhdpi 144 324
xxxhdpi 192 432
DENSITIES
mkdir -p "$android/mipmap-anydpi-v26"
cat >"$android/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
XML
cat >"$android/values/ic_launcher_background.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">$background</color>
</resources>
XML

# iOS rejects an app icon with an alpha channel and rounds the corners itself.
ios="$app/ios/Runner/Assets.xcassets/AppIcon.appiconset"
for file in "$ios"/Icon-App-*.png; do
	[[ "$(basename "$file")" =~ ^Icon-App-([0-9.]+)x[0-9.]+@([0-9])x\.png$ ]]
	pixels="$(awk "BEGIN { print ${BASH_REMATCH[1]} * ${BASH_REMATCH[2]} }")"
	magick "$square" -filter Lanczos -resize "${pixels}x${pixels}" -alpha off -strip "$file"
done

# macOS draws the icon as given: the tile keeps the margin of Apple's icon grid (824 of 1024).
macos="$app/macos/Runner/Assets.xcassets/AppIcon.appiconset"
for size in 16 32 64 128 256 512 1024; do
	magick "$rounded" -filter Lanczos -resize 824x824 -background none -gravity center -extent 1024x1024 \
		-resize "${size}x${size}" -strip "$macos/app_icon_$size.png"
done

magick "$rounded" -define icon:auto-resize=256,128,64,48,32,24,16 "$app/windows/runner/resources/app_icon.ico"

resize "$rounded" 512 "$app/linux/cryptdrive.png"

resize "$rounded" 32 "$app/web/favicon.png"
for size in 192 512; do
	resize "$rounded" "$size" "$app/web/icons/Icon-$size.png"
	magick "$square" -filter Lanczos -resize "${size}x${size}" -alpha off -strip "$app/web/icons/Icon-maskable-$size.png"
done
