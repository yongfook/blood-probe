#!/bin/sh
# Makes the benchmark files in bench/media (not in git). Needs ffmpeg only to make the files.
# Sizes: small = 10 s, medium = 2 min, large = 20 min. Video: 640x360, 30 fps, about 4 Mb/s.
set -eu
cd "$(dirname "$0")"
mkdir -p media
cd media
Q="-hide_banner -loglevel error -y"
for spec in small:10 medium:120 large:1200; do
    name=${spec%%:*}
    secs=${spec##*:}
    [ -f "video_$name.mp4" ] || ffmpeg $Q -f lavfi -i "testsrc2=size=640x360:rate=30" -f lavfi -i "sine=frequency=440:sample_rate=48000" \
        -t "$secs" -c:v libx264 -preset ultrafast -b:v 4M -g 60 -c:a aac -b:a 128k -ac 2 "video_$name.mp4"
    ffmpeg $Q -i "video_$name.mp4" -c copy "video_$name.mkv"
    ffmpeg $Q -i "video_$name.mp4" -c copy "video_$name.ts"
    ffmpeg $Q -i "video_$name.mp4" -c copy -movflags +frag_keyframe+empty_moov "video_frag_$name.mp4"
    ffmpeg $Q -f lavfi -i "sine=frequency=440:sample_rate=48000" -t "$secs" -ac 2 -c:a pcm_s16le "audio_$name.wav"
    ffmpeg $Q -i "audio_$name.wav" -c:a libmp3lame -b:a 192k "audio_$name.mp3"
    ffmpeg $Q -i "audio_$name.wav" -c:a flac "audio_$name.flac"
    ffmpeg $Q -i "audio_$name.wav" -c:a libopus -b:a 128k "audio_$name.ogg"
    ffmpeg $Q -i "audio_$name.wav" -c:a aac -b:a 128k "audio_$name.m4a"
done
ls -la
