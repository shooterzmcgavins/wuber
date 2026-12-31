#!/usr/bin/env bash
# tools/sound-packs/generate.sh: writes Wuber/Media/sound/<pack>/<name>.ogg for every file W.SOUND names
# (Core/Runtime.lua), for each pack in W.SOUND_PACKS. Every file is a tone computed from a formula (sine
# waves mixed and shaped), never a sample or a recording. Needs ffmpeg on PATH. Safe to run again: it
# always writes the same bytes for the same inputs.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=Wuber/Media/sound

# name -> position (1-based), the same order as W.SOUND's own files (Core/Runtime.lua)
NAMES=(ride_request driver_yes summon_ready paid tap food_on_way food_arrived baller_mode wuber_hour chat_lead payment_ready milestone)

tone() {
	# filter out_file
	ffmpeg -y -loglevel error -f lavfi -i "$1" -ac 2 -ar 44100 -c:a libvorbis -qscale:a 3 "$2"
}

mkdir -p "$OUT/calm" "$OUT/varied" "$OUT/fantasy"

i=0
for name in "${NAMES[@]}"; do
	i=$((i + 1))
	step=$((i - 1))

	# calm: one soft sine, a touch lower for each later moment, long fade
	calm_hz=$((392 - step * 6))
	tone "sine=frequency=${calm_hz}:duration=0.6,afade=t=out:st=0.4:d=0.2" "$OUT/calm/${name}.ogg"

	# varied: a distinct short tone per moment (frequency spread by position), quick and punchy
	varied_hz=$((523 + step * 37))
	tone "sine=frequency=${varied_hz}:duration=0.35,afade=t=out:st=0.2:d=0.15" "$OUT/varied/${name}.ogg"

	# fantasy: a fundamental plus its third and fifth (a simple chord, lute/horn-like), longer decay
	f0=$((220 + step * 11))
	f1=$((f0 * 5 / 4))
	f2=$((f0 * 3 / 2))
	tone "sine=frequency=${f0}:duration=0.8,afade=t=out:st=0.5:d=0.3[a];sine=frequency=${f1}:duration=0.8,afade=t=out:st=0.5:d=0.3[b];sine=frequency=${f2}:duration=0.8,afade=t=out:st=0.5:d=0.3[c];[a][b][c]amix=inputs=3:duration=longest" "$OUT/fantasy/${name}.ogg"
done

echo "Wrote ${#NAMES[@]} files to each of $OUT/calm, $OUT/varied, $OUT/fantasy."
