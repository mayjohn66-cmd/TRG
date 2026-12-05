# 1.4 action sound mastering

The initial 52 clips in `v140_polish_events.json` were original CC0-1.0 project synthesis: 22 newly authored cues and 30 exported fallback waveforms. **Twelve events have since been replaced with recorded foley**: see `v140_recorded_recipe.json`. The synth master now preserves these recorded replacements. Unused legacy pumpkin gather/burst cues remain unused.

## Recorded replacements (2026-12-05)

11 Freesound recordings/public HQ MP3 previews, CC0-1.0, are trimmed/layered into 18 clips for 12 events. Croc plastic clicks/bite; fukubiki ratchet + internal rattle, small ball drop and handbell; soda liquid shake/open/fizz burst; punch impact/electrical crackle; plastic wrapper and yacht dice cup. The digital card/magic cues and karaoke's short original musical cues remain separately authored synthesis; this change does not claim every sound is a field recording.

`python tools/audio/master_v140_recorded.py <cache folder> <ffmpeg> --download` downloads public previews from pinned URLs and verifies SHA-256 before processing. Original authenticated Freesound downloads are not used. The large raw MP3 cache stays outside the exported project. `v140_recorded_recipe.json` records exact source/author/license/URL/hash, cut points, layers and gains; the curated manifest records each final file hash and processing. The handbell's upstream recordings by Zott820 and radwoc are credited too.

Runtime outputs: mono 24 kHz Vorbis q2; 18 clips, **96,981 bytes**, replacing 12 prior single synthetic clips. Gentle high/low pass, tiny edge fades, matched level and retained material transients. Multiple recorded takes vary repeated clicks, cranks, ball hits, shakes and wrappers. Result timers wait for the longest actual variant without consuming RNG or changing the last-played variant.

## Historical fallback export

Run from the project root in PowerShell, substituting installed executable paths:

```powershell
$env:V140_SYNTH_OUT = 'C:/absolute/output/wav'
$env:V140_AUDIO_POLISH = '1'
& $godot --headless --audio-driver Dummy --path . --script tools/audio/export_v140_synth.gd
$events = Get-Content tools/audio/v140_polish_events.json -Raw | ConvertFrom-Json
& $python tools/audio/master_v140_synth.py $env:V140_SYNTH_OUT $ffmpeg @events
& $godot --headless --audio-driver Dummy --path . --editor --import
```

Mastering uses mono 24 kHz Vorbis q1, target RMS −23 dBFS with peak ceiling 0.55. Clips shorter than 160 ms receive silent padding for stable Godot OGG import. Source/result hashes are stored in the curated manifest. Playback pitch rises with croc presses/soda shakes, independently of gameplay RNG. Scene-owned cues cancel on skip/hide; manual crank feedback only triggers after rotation thresholds. Fast presentations wait for the last cue's real audio tail.

Focused silent checks: `ui_v140_sfx_audit.gd`, `sfx_assets_test.gd`, `ui_v140_audio_interaction_test.gd`, `ui_v140_direct_control_test.gd`, `ui_v140_card_motion_test.gd`, `ui_v140_cutin_test.gd`, `ui_tool_audio_test.gd`.
