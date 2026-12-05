# 1.4 action sound mastering

All 52 clips in `v140_polish_events.json` are original CC0-1.0 project synthesis, with no external recordings. 22 newly authored cues replace mismatched generic feedback; 30 preserve existing fallback waveforms. Unused legacy pumpkin gather/burst cues remain unused.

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
