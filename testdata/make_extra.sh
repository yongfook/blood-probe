#!/bin/sh
# Extra samples for edge cases (tags, 24-bit WAV, CBR MP3, FLAC in Ogg, fragmented MP4, MPEG-TS).
# Needs ffmpeg only to make the files. Writes them to testdata/extra.
cd "$(dirname "$0")" && mkdir -p extra && cd extra || exit 1
Q="-hide_banner -loglevel error -y"
ffmpeg $Q -f lavfi -i "sine=f=440:d=2" -ac 2 -c:a pcm_s24le -metadata title=T -metadata artist=A s24.wav
ffmpeg $Q -f lavfi -i "sine=f=440:d=2" -c:a libmp3lame -b:a 128k -write_xing 0 -id3v2_version 3 -metadata title=Old -metadata album=Alb -metadata track=3 cbr.mp3
ffmpeg $Q -f lavfi -i "sine=f=440:d=2" -c:a flac flac.oga
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -f lavfi -i "sine=d=2" -c:v libx264 -pix_fmt yuv420p -c:a aac -metadata title="My Movie" -metadata comment="hello" -metadata:s:a language=fra -metadata:s:v title=Vid -shortest tagged.mkv
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -f lavfi -i "sine=d=2" -c:v libx264 -pix_fmt yuv420p -c:a aac -metadata title="Meta Title" -metadata artist="Me" -metadata date=2024 -metadata comment=c -movflags +faststart -shortest tagged.mp4
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -c:v libx264 -pix_fmt yuv420p -movflags +frag_keyframe+empty_moov frag.mp4
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -c:v libx264 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range pc bt709.mkv
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -f lavfi -i "sine=d=2" -c:v libx264 -c:a aac -shortest ts.ts
ffmpeg $Q -i ts.ts -c copy -f mpegts -mpegts_m2ts_mode 1 m2.m2ts
ffmpeg $Q -f lavfi -i "sine=d=2" -c:a vorbis -strict -2 -ac 2 -metadata title=VV vorbis.ogg
ffmpeg $Q -f lavfi -i "sine=d=1" -c:a libopus -metadata title=OT -metadata artist=AR opus_tags.ogg
ffmpeg $Q -f lavfi -i "sine=d=2" -c:a libmp3lame -id3v2_version 4 -metadata title="Ünïcode" -metadata artist=Artist id3v24.mp3
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -f lavfi -i "sine=d=2" -c:v libx265 -c:a ac3 -shortest hevc_ac3.ts
ffmpeg $Q -f lavfi -i testsrc=d=2:s=320x240:r=25 -c:v libx265 -pix_fmt yuv420p hevc420.ts
ffmpeg $Q -i hevc420.ts -c copy hevc420.mp4
