# The first loose wall should not replay every accent halfway through the job

**Scope.** Only the ordinary miner's continuous soft-wall contact has new PCM. The approach, hard rock and vehicles, one-shot fracture, scheduler, and all bus gains are untouched. A longer performance is not a new game speed or a retail sound reconstruction.

**Baseline and controls.** M01 from Campaign on two separate empty profiles, no settings file: default medium, music 75, effects 75, machines 100; 1×. Real Godot 4.8 X11 window (Linux/llvmpipe), identical menu selection and player order on loose wall (4,4) at (425.6004,159.7526). After the click, the PCM-only harness skips drawing to prevent software raster time consuming the experiment; ordinary simulation, camera position, sound event dispatch and mixing remain live. Taps: motor.wav is the game's isolated drill players BEFORE their parent machine/effects gain, master.wav is the complete post-mix stereo, including independent music. AudioServer actual 44100 Hz; ceiling 30 render/process frames/s, not a time multiplier. The two takes are not sample-locked.

| M01 observation | Before | After |
|---|---:|---:|
| Game tick of cleared wall | 235 | 235 |
| Drill active, measured capture buffers | 8.266 s | 8.173 s |
| Best correlation across 2 s starting 0.5 s after contact, second window 5 s ±2000 samples later, **isolated drill bus, left channel** | 1.000 at 5.000 s | 0.049 at 4.981 s |
| Full stereo master during contact (RMS dBFS / peak dBFS) | −40.10 / −24.65 | −39.84 / −26.77 |
| Maximum absolute motor PCM sample before approach / after release tail | 0 / 0 | 0 / 0 |

**Listening artifact.** AB-master.wav (18.247 s stereo) uses only master.wav, aligned to each take's first active drill buffer, starting 0.25 s before that buffer. Both clips have the same length (shorter observed active period + 0.65 s). 0.6 s digital silence separates A (old) and B (new); no gain matching, normalization or overlay. Subsecond onset differences are capture-buffer quantization and scheduling, not evidence of a balance change. The correlation is not a measurement of the master, nor of retail.

**Material.** New performance is 12 continuous seconds rather than one five-second hammer excerpt repeated. Same public CC0 recordings: [HonorHunter, jackhammer](https://freesound.org/people/HonorHunter/sounds/271662/) and [Félix Blume, underground rock drill](https://freesound.org/people/felix.blume/sounds/639019/). Source PCM RMS stayed 0.0860 both times. Endpoint crossfade and two guard samples remain. The regression test rejects a nominally 12 s file containing the same five seconds twice.

**Original and current-video boundary.** [Ringtail PC Driller Night, 55:07](https://youtu.be/2jQ93-cdJeY?t=3307), [PC tutorial 7, 44:18](https://youtu.be/2jQ93-cdJeY?t=2658) and [PRG PC M01, 1:48](https://youtu.be/WtiAT-22jh0?t=108) provide visual context only; see field-tempo-m01.md for storyboard intervals and buffering. No clean or subjectively auditioned retail recording was obtainable; no retail bytes used. The existing v332 T07 released MP4 was decoded unchanged (48 kHz stereo); 0.5 s master windows at 4,12,20,30 s have RMS −33.37, −31.80, −32.02, −36.47 dBFS. These mixed windows are not isolated tools. The hardware/speaker listening verdict and native Windows remain open.

## Reproduce

1. Preserve the baseline WAV and generation checkout. In the new checkout obtain the two lawful CC0 MP3 previews above as 271662.mp3 and 639019.mp3. Run:
   `python3 tools/build_drill_contact_v218.py path/to/recordings game/audio/field contact`, followed by `godot --headless --import` and `godot --headless --script res://tests/machine_audio_loop_test.gd`.
2. Run the same recording harness on each checkout using a fresh XDG_DATA_HOME and a real private X11 desktop. Create a separate absolute output directory for each. `godot --max-fps 30 --rendering-method gl_compatibility --resolution 800x480 --audio-driver Dummy --script res://tests/m01_hand_drill_record.gd -- /absolute/output > /absolute/output/play 2>&1`. Copy the recording harness to the older checkout for the baseline. Do not pass --headless for the capture: the game deliberately disables spatial audio there.
3. `python3 docs/evidence/hand-drill/compare.py /absolute/before /absolute/after` writes AB-master.wav in the working directory. Second run can vary a few audio buffers; retain the raw logs/takes.

Independent integrated release-PCK retest (v335): M01 at the same ordinary clicked wall. The strongest 2 s dry-channel match near the five-second lag was 0.057 versus 1.000 in the retained old control. The mixed recording remained unnormalised. The older source-run measurement of 0.049 above is not a master-mix or native Windows measurement.
