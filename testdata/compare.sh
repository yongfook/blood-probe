#!/bin/sh
# Compares blood-probe with ffprobe, byte for byte, on every sample and in many modes.
# ffprobe is used only as the reference; blood-probe never calls it.
# Usage: sh testdata/compare.sh            (from the project folder, after `blood build -o blood-probe`)
cd "$(dirname "$0")" || exit 1
BP=../blood-probe
command -v ffprobe >/dev/null 2>&1 || { echo "ffprobe is not installed: nothing to compare with"; exit 1; }
[ -x "$BP" ] || { echo "build first: blood build -o blood-probe"; exit 1; }
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
pass=0
fail=0

check() {
    f=$1
    shift
    ffprobe -v quiet "$@" "$f" > "$TMP/ref" 2>&1
    "$BP" -v quiet "$@" "$f" > "$TMP/out" 2>&1
    if cmp -s "$TMP/ref" "$TMP/out"; then
        pass=$((pass + 1))
    else
        fail=$((fail + 1))
        echo "DIFF: $f $*"
        diff "$TMP/ref" "$TMP/out" | head -6
    fi
}

for f in *.mp4 *.mov *.mkv *.webm *.wav *.mp3 *.flac *.ogg extra/*; do
    [ -f "$f" ] || continue
    check "$f" -of json -show_format -show_streams -show_programs
    check "$f" -show_format -show_streams
    check "$f" -of compact -show_packets
    check "$f" -of flat -show_streams
    check "$f" -of csv -show_format
    check "$f" -of json -count_frames -count_packets -show_entries stream=nb_read_frames,nb_read_packets
    check "$f" -of csv=p=0 -select_streams v -show_entries packet=pts_time,flags
    check "$f" -of default=nw=1:nk=1 -show_entries stream=codec_name,width,height:format=duration
done
echo "passed: $pass  failed: $fail"
[ "$fail" -eq 0 ]
