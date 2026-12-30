#!/bin/sh
# Onn Player start animation (13.6, 2026-12-30) — made with ffmpeg.
# Layers (from the mark SVG, packages/design_system/assets/branding/xplayer_mark.svg):
#   ring.png  420×420  red power ring      play.png 420×420 white play triangle
#   word.png  420×110  "ONN PLAYER"
# Timeline (2.4 s, 30 fps, transparent background):
#   0.0–0.7 s  ring spins in (−90° → 0°), grows 60 % → 100 %, fades in
#   0.5–0.9 s  play triangle pops in (50 % → 100 %)
#   1.0–1.5 s  wordmark fades in and rises 30 px
#   1.5–2.4 s  hold
# Output: animated WebP played once by the splash (AppAssets.introAnimation).
# Usage: sh tool/branding/make_onn_intro.sh
set -e
cd "$(dirname "$0")"
L=onn_intro_layers
OUT=../../packages/design_system/assets/branding/onn_intro.webp
ffmpeg -y -hide_banner -loglevel error \
  -f lavfi -i "color=c=black@0.0:s=600x600:r=30:d=2.4,format=rgba" \
  -loop 1 -framerate 30 -t 2.4 -i $L/ring.png \
  -loop 1 -framerate 30 -t 2.4 -i $L/play.png \
  -loop 1 -framerate 30 -t 2.4 -i $L/word.png \
  -filter_complex "
    [1:v]format=rgba,rotate=a='-PI/2*pow(1-min(t/0.7\,1)\,2)':c=none:ow=420:oh=420,
         scale=w='trunc(420*(0.6+0.4*min(t/0.7\,1))/2)*2':h=-2:eval=frame,
         fade=in:st=0:d=0.5:alpha=1[ring];
    [2:v]format=rgba,scale=w='trunc(420*(0.5+0.5*min(max((t-0.5)/0.4\,0)\,1))/2)*2+2':h=-2:eval=frame,
         fade=in:st=0.5:d=0.3:alpha=1[play];
    [3:v]format=rgba,fade=in:st=1.0:d=0.5:alpha=1[word];
    [0:v][ring]overlay=x='(W-w)/2':y='(H-h)/2-60':eval=frame[a];
    [a][play]overlay=x='(W-w)/2':y='(H-h)/2-60':eval=frame[b];
    [b][word]overlay=x='(W-w)/2':y='H-150+30*(1-min(max((t-1)/0.5\,0)\,1))':eval=frame,format=yuva420p[v]" \
  -map "[v]" -c:v libwebp -quality 82 -compression_level 6 -loop 1 -an "$OUT"
echo "wrote $OUT ($(du -h "$OUT" | cut -f1))"
