#!/bin/sh
# Makes the sample media files for the tests. Needs ffmpeg (only for tests, not for blood-probe).
set -eu
cd "$(dirname "$0")"
F="ffmpeg -hide_banner -loglevel error -y"
$F -f lavfi -i testsrc2=size=640x360:rate=25 -f lavfi -i sine=frequency=440:sample_rate=48000 -t 4 \
   -c:v libx264 -g 25 -bf 2 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
   -c:a aac -b:a 128k -metadata title="Test Clip" -metadata artist="Blood Probe" -metadata:s:a:0 language=eng h264_aac.mp4
$F -display_rotation 90 -i h264_aac.mp4 -c copy rotated.mp4
$F -f lavfi -i testsrc2=size=320x240:rate=30000/1001 -t 2 -c:v libx265 -x265-params log-level=error \
   -pix_fmt yuv420p10le -tag:v hvc1 hevc10.mp4
$F -f lavfi -i testsrc2=size=320x240:rate=24 -f lavfi -i sine=sample_rate=48000 -t 3 \
   -c:v libvpx-vp9 -b:v 300k -c:a libopus -metadata title="WebM Test" vp9_opus.webm
$F -f lavfi -i testsrc2=size=640x480:rate=30 -f lavfi -i sine=sample_rate=44100 -t 3 \
   -c:v libx264 -g 30 -c:a ac3 -metadata title="MKV Test" h264_ac3.mkv
$F -f lavfi -i testsrc2=size=320x240:rate=24 -t 2 -c:v libsvtav1 -svtav1-params loglevel=0 av1.mp4
$F -f lavfi -i testsrc2=size=320x240:rate=24 -t 2 -c:v prores_ks -profile:v 3 prores.mov
$F -f lavfi -i sine=sample_rate=44100 -t 3 -c:a pcm_s16le tone.wav
$F -f lavfi -i sine=sample_rate=44100 -t 3 -c:a libmp3lame -b:a 192k -metadata title="Sine" -metadata artist="Blood" tone.mp3
$F -f lavfi -i sine=sample_rate=48000 -t 3 -c:a flac -metadata title="Flac Sine" tone.flac
$F -f lavfi -i sine=sample_rate=48000 -t 3 -c:a libopus tone.ogg
ls -la
