#!/bin/bash
# Draws the patrol car stripe and lettering used by shaders/car_district.gdshader.
# R = blue stripe, G = red stripe, B = lettering, 2.5 mm per pixel.
# The words stand clear of the door handles and the boot emblem.
# Row 1: left side, row 2: lettering of the right side, row 3: boot lid.
# Usage: bash tools/patrol_livery.sh   (needs ffmpeg with drawtext)
set -e
cd "$(dirname "$0")/.."
out=assets/district_cars/street_livery.png
font="C\\:/Windows/Fonts/arialbd.ttf"
edge="(0.750-0.100*X/2160)"
thick="(0.095-0.060*X/2160)"
y="(1.10-Y*0.0025)"
band="lt(Y,320)*between(X,40,2040)"
t="drawtext=fontfile='$font':fontcolor=white"
ffmpeg -v error -y -f lavfi -i "color=black:s=2160x960,format=gray" -filter_complex "
[0]split=3[p][q][r];
[p]geq=lum='255*$band*lt($y,$edge)*gt($y,$edge-$thick)'[blue];
[q]geq=lum='255*$band*lt($y,$edge-$thick-0.012)*gt($y,$edge-$thick-0.034)'[red];
[r]$t:fontsize=34:text='YORK REGIONAL':x=886-tw/2:y=104-th/2,
$t:fontsize=64:text='POLICE':x=1326-tw/2:y=104-th/2,
$t:fontsize=34:text='9-1-1':x=330-tw/2:y=96-th/2,
$t:fontsize=24:text='428':x=1790-tw/2:y=96-th/2,
$t:fontsize=34:text='YORK REGIONAL':x=1274-tw/2:y=424-th/2,
$t:fontsize=64:text='POLICE':x=834-tw/2:y=424-th/2,
$t:fontsize=34:text='9-1-1':x=1830-tw/2:y=416-th/2,
$t:fontsize=24:text='428':x=370-tw/2:y=416-th/2,
$t:fontsize=24:text='YORK REGIONAL':x=238-tw/2:y=700-th/2,
$t:fontsize=30:text='POLICE':x=540-tw/2:y=700-th/2[text];
[red][text][blue]mergeplanes=0x001020:gbrp,format=rgb24" -frames:v 1 "$out"
echo "$out"
