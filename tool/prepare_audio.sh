#!/usr/bin/env sh
# Converts art_src/sfx-raw/*.wav into game-ready MP3s in assets/audio (R-025).
# Music: stereo 44.1 kHz, trailing silence cut to 0.25 s. SFX: mono, silence
# trimmed, peak-normalised; the grease drip is baked into pitch variants
# (-10..+10 %) because Web <audio> keeps pitch when playbackRate changes.
set -eu
SRC=art_src/sfx-raw
OUT=assets/audio
mkdir -p "$OUT"

mono='pan=mono|c0=0.5*c0+0.5*c1'
lead='silenceremove=start_periods=1:start_threshold=-50dB'

# Start of the last silence in $1 (the tail that runs to the end), or its
# duration when it ends on sound.
tail_start() {
  t=$(ffmpeg -hide_banner -nostats -i "$1" -af silencedetect=n=-50dB:d=0.1 -f null - 2>&1 |
    sed -n 's/.*silence_start: \([0-9.]*\).*/\1/p' | tail -1)
  echo "${t:-$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1")}"
}

# Gain that brings the mono mix of $1 to a peak of $2 dBFS.
gain_for() {
  peak=$(ffmpeg -hide_banner -nostats -i "$1" -af "$mono,volumedetect" -f null - 2>&1 |
    sed -n 's/.*max_volume: \(-\?[0-9.]*\) dB.*/\1/p')
  python -c "print(round($2 - ($peak), 2))"
}

music() {
  end=$(python -c "print(float('$(tail_start "$SRC/$1")') + 0.25)")
  ffmpeg -y -hide_banner -loglevel error -i "$SRC/$1" -af "atrim=end=$end" \
    -ar 44100 -ac 2 -c:a libmp3lame -b:a 128k "$OUT/$2"
}

sfx() { # src dst peakDb [extra filter]
  g=$(gain_for "$SRC/$1" "$3")
  end=$(python -c "print(float('$(tail_start "$SRC/$1")') + 0.03)")
  ffmpeg -y -hide_banner -loglevel error -i "$SRC/$1" \
    -af "$mono,atrim=end=$end,$lead,volume=${g}dB${4:+,$4}" \
    -ar 44100 -ac 1 -c:a libmp3lame -q:a 4 "$OUT/$2"
}

music audio-main-1.wav music_1.mp3
music audio-main-2.wav music_2.mp3
sfx heat-fire-starts.wav fire_start.mp3 -3
sfx sausage-catch-on-fire.wav sausage_ignite.mp3 -3
sfx score-ding-1.wav pack_ding.mp3 -3

i=0
for rate in 0.90 0.95 1.00 1.05 1.10; do
  sfx sizzling-fat-drip-single.wav "grease_drip_$i.mp3" -6 \
    "asetrate=48000*$rate,aresample=48000"
  i=$((i + 1))
done
ls -l "$OUT"
