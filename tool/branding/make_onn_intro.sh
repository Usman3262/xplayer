#!/bin/sh
# Onn Player start animation (13.6, 2026-12-30) — made with ffmpeg.
# Layers (from the mark SVG, packages/design_system/assets/branding/xplayer_mark.svg):
#   ring.png  420×420  red power ring      play.png 420×420 white play triangle
#   word.png  420×110  "ONN PLAYER"
# Timeline (2.4 s, 30 fps, transparent background):
#   0.0–0.7 s  ring spins in (−90° → 0°), grows 60 % → 100 % (zoompan), fades in
#   0.5–0.9 s  play triangle pops in (50 % → 100 %)
#   1.0–1.5 s  wordmark fades in and rises 30 px
#   1.5–2.4 s  hold
# Output: animated WebP played once by the splash (AppAssets.introAnimation).
# ffmpeg renders the frames (PNG with alpha); img2webp (brew install webp)
# packs them, because Homebrew's ffmpeg has no libwebp encoder.
# Usage: sh tool/branding/make_onn_intro.sh
set -e
cd "$(dirname "$0")"
L=onn_intro_layers
OUT=../../packages/design_system/assets/branding/onn_intro.webp
FR=$(mktemp -d)
trap 'rm -rf "$FR"' EXIT
ffmpeg -y -hide_banner -loglevel error \
  -f lavfi -i "color=c=black@0.0:s=600x600:r=30:d=2.4,format=rgba" \
  -loop 1 -framerate 30 -t 2.4 -i $L/ring.png \
  -loop 1 -framerate 30 -t 2.4 -i $L/play.png \
  -loop 1 -framerate 30 -t 2.4 -i $L/word.png \
  -filter_complex "
    [1:v]format=rgba,fade=in:st=0:d=0.5:alpha=1,
         rotate=a='-PI/2*pow(1-min(t/0.7\,1)\,2)':c=none:ow=420:oh=420,
         pad=700:700:140:140:color=black@0,
         zoompan=z='1+0.6667*min(on/21\,1)':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=1:s=420x420:fps=30[ring];
    [2:v]format=rgba,fade=in:st=0.5:d=0.3:alpha=1,
         pad=840:840:210:210:color=black@0,
         zoompan=z='1+min(max((on-15)/12\,0)\,1)':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=1:s=420x420:fps=30[play];
    [3:v]format=rgba,fade=in:st=1.0:d=0.5:alpha=1[word];
    [0:v][ring]overlay=x=90:y=30[a];
    [a][play]overlay=x=90:y=30[b];
    [b][word]overlay=x=90:y='450+30*(1-min(max((t-1)/0.5\,0)\,1))':eval=frame,format=rgba[v]" \
  -map "[v]" -an "$FR/f%03d.png"
# 30 fps = 33 ms per frame; -loop 1 = play once.
img2webp -loop 1 -lossy -q 82 -m 6 -d 33 "$FR"/f*.png -o "$OUT" >/dev/null
echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
