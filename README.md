# blood-probe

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
- For MPEG-TS, the AAC `bit_rate` uses the same 5 MB probe limit as ffprobe; very unusual files can differ.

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
