# blood-probe

![blood-probe: ffprobe, rewritten in Blood. Up to 18x faster, zero FFmpeg.](docs/launch.jpg)

https://github.com/user-attachments/assets/b707eda4-3c22-4a17-bbb2-0ad45f334651

`blood-probe` is a port of `ffprobe` written entirely in [Blood](https://blood-lang.org/).
It reads media files directly: it does not use FFmpeg or its libraries.
On the test samples, its output is byte-for-byte the same as `ffprobe` 9.0
(208 checks: 26 files, 8 option sets, see [Tests](#tests)).

## What it shows

| Information | Where to look |
| --- | --- |
| Duration, resolution, frame rate | `format.duration`, `stream.width`/`height`, `r_frame_rate`, `avg_frame_rate` |
| Audio and video codecs | `codec_name`, `profile`, `level`, `pix_fmt`, `sample_rate`, `channel_layout`, ... |
| Bit rate and colour | `bit_rate`, `color_range`, `color_space`, `color_transfer`, `color_primaries`, `chroma_location` |
| Rotation and orientation | the stream `side_data_list` "Display Matrix" with `rotation` |
| Keyframe positions | packets with the `K` flag (`-show_packets`) |
| Embedded metadata | `tags` of format, streams and programs (iTunes/QuickTime, Matroska, ID3v1/v2, Vorbis comments, RIFF INFO, DVB SDT) |
| JSON output | `-of json`, and also `default`, `compact`, `csv` and `flat` |

## Formats

| Container | Notes |
| --- | --- |
| MP4 / MOV / M4A / 3GP | edit lists, fragmented MP4 (`moof`), display matrix, `colr`/`pasp`/`btrt`, iTunes and `mdta` metadata |
| Matroska / WebM | lacing, BlockGroups, DiscardPadding, CodecDelay, Tags, projection roll |
| MPEG-TS / M2TS | PAT/PMT/SDT, programs, registration descriptors, PES timing, ADTS/AC-3/MPEG audio framing |
| WAV / RF64 | `WAVE_FORMAT_EXTENSIBLE`, LIST INFO tags |
| MP3 / MP2 | ID3v2 and ID3v1, Xing/Info/LAME gapless data, VBRI, CBR estimate |
| FLAC | STREAMINFO, Vorbis comments, frame scan |
| Ogg | Opus, Vorbis, FLAC (Theora: headers only) |

Codec headers that are parsed: H.264 SPS, HEVC VPS/SPS, AV1 sequence header, VP9 frame header,
AAC AudioSpecificConfig and ADTS, AC-3/E-AC-3, MPEG audio, FLAC, Opus, Vorbis, ProRes, PCM.

## Build

Install the Blood toolchain (see https://blood-lang.org/), then:

```bash
blood build -o blood-probe
```

## Use

The options are the ffprobe options:

```bash
./blood-probe -v quiet -of json -show_format -show_streams video.mp4
```

```bash
./blood-probe -v quiet -of csv=p=0 -select_streams v -show_entries packet=pts_time,flags video.mp4
```

```bash
./blood-probe -v quiet -of default=nw=1:nk=1 -show_entries format=duration video.mkv
```

Supported options: `-show_format`, `-show_streams`, `-show_programs`, `-show_packets`, `-show_entries`,
`-select_streams`, `-count_packets`, `-count_frames`, `-skip_frame nokey`, `-of`/`-print_format`
(with `nk`, `nw`, `p` writer options), `-show_error`, `-v`/`-loglevel`, `-hide_banner`, `-i`.
Without `-v quiet`, the "Input #0" summary goes to stderr as with ffprobe.

## Limits

`blood-probe` has no decoders. So:

- `-show_frames` is not available. Use `-show_packets`: the `K` flag marks keyframes.
- `nb_read_frames` (`-count_frames`) is computed from packets, not by decoding.
- The stderr summary does not show the decoder name (such as `libdav1d`), because there is no decoder.
- For MPEG-TS, the AAC `bit_rate` follows ffprobe's probe limits (5 MB or 5 s of one stream); very unusual files can differ.

## Exit codes and fallback to ffprobe

| Code | Meaning |
| --- | --- |
| 0 | Complete output |
| 1 | The input cannot be read: missing file, unknown container (for example AVI, FLV, MPEG-PS, AIFF, images), stdin or URL input, or a bad option |
| 3 | The output is written, but it can be different from ffprobe's output: a selected stream was not fully parsed (for example MPEG-2 video in MPEG-TS), or an option was ignored (`-f`, `-read_intervals`, `-probesize`, `-analyzeduration`) |

With `-v warning` or higher, code 3 also writes the reason to stderr. A wrapper that must always
match ffprobe can run ffprobe when the code is not 0:

```sh
blood-probe "$@" || exec ffprobe "$@"
```

Code 0 does not cover all small field gaps. For example, `extradata_size` of `mov_text`
subtitles in MP4 is not shown.

## Benchmarks

`bench/make_media.sh` makes 27 files (9 formats, 10 s / 2 min / 20 min, up to 644 MB) in `bench/media`.
`python3 bench/benchmark.py` times both tools (1 warm-up, then 10 runs, median) and checks that the
outputs are identical. Results go to `bench/results/results.csv`.

On an Apple M5 (ffprobe 9.0.2), all 54 outputs are identical:

| Task | Small | Medium | Large | All files |
| --- | --- | --- | --- | --- |
| `-show_format -show_streams` | 8.0x faster | 6.5x | 4.9x | 6.3x (1.3x to 18.8x) |
| `-show_packets` | 7.7x | 5.2x | 3.7x | 5.3x (1.7x to 18.0x) |

blood-probe memory-maps the file. With `-show_packets` on large files it touches more pages
than ffprobe's streamed reads (up to the file size for Matroska and MPEG-TS).

## Tests

```bash
blood test
```

`testdata/compare.sh` compares `blood-probe` with `ffprobe` byte for byte on every sample
in eight option sets. It needs `ffprobe` only as a reference. The samples cover H.264, HEVC
(8/10-bit, 4:2:0/4:4:4 GBR), AV1, VP9, ProRes, AAC, AC-3, Opus, Vorbis, FLAC, MP3 (VBR with
LAME tag, CBR, ID3v2.3/2.4), PCM 16/24-bit, rotation, colour tags, fragmented MP4 and metadata.
Features without a sample (for example RF64, VBRI, Theora, Matroska projection) are parsed
but not checked against ffprobe. To make the samples again:

```bash
sh testdata/make_samples.sh && sh testdata/make_extra.sh
```

```bash
sh testdata/compare.sh
```

## Source layout

| File | Contents |
| --- | --- |
| `src/main.blood` | command line, errors, entry point |
| `src/probe.blood` | format detection |
| `src/report.blood` | ffprobe sections and the stderr summary |
| `src/emit.blood` | the five output writers and `-show_entries` filtering |
| `src/model.blood` | streams, packets, programs, time and number helpers |
| `src/mp4.blood`, `src/mkv.blood`, `src/mpegts.blood`, `src/audiofmt.blood` | containers |
| `src/h264.blood`, `src/video.blood`, `src/aac.blood`, `src/audio.blood`, `src/names.blood` | codec headers and names |
| `src/bytes.blood` | bounds-safe byte and bit readers |
