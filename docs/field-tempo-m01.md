# M01: field tempo evidence (v330)

**Decision: leave all timing constants unchanged.** An independently documented ratio and an actual equal-path test agree; there is no verified absolute Normal-speed PC recording proving a change is needed.

## Real-clock M01 on the current game

Fresh profile → Campaign → first mission → click the opening Loose Rock → click the three revealed mineral hosts. No save injection, direct world orders, forced work, clock calls, movie mode or acceleration. A read-only observer samples each worker after normal game frames, including a monotonic timestamp; time zero is the first player order. Engine time scale = 1, speed control = 1, project base = 0.8 (NOT 0.8× selected by the operator). The displayed game uses 30 simulation ticks per game second; on a healthy 1× wall clock it advances 24 ticks/s.

| Evidence | Endpoints or length | Observed frames | Wall-clock timestamps (s) | Result | Confidence |
|---|---|---:|---|---|---|
| 1280×720 no-draw control; M01 worker 2 empty, clear ground | (4,3) → (7,3), straight 3 cells | 535 → 674 | 18.012 → 22.645 | 4.633 s, 0.6475 cells/s | High: normal engine process, exact endpoints, no slide/obstacle/road |
| Same worker, same ground with 1 crystal | (7,3) → (4,3), straight 3 cells | 935 → 1213 | 31.345 → 40.612 | 9.267 s, 0.3237 cells/s | High; observed speed ratio **0.5000** |
| Same run, worker 0 working alone on M01 opening Loose Rock at (4,4) | Prior frame / first positive drill progress; last rock / first opening | 43/44, 282/283 | start 1.444–1.478, end 9.432–9.646 | duration **7.95–8.20 s** | High for bracket, not for individual video pixels. No walking or collection included |
| Actual X11 800×480 GL Compatibility, same opening face, software GPU | Prior frame / first active drill; last rock / opened | 10/11, 70/71 | start 3.612–4.779, end 17.252–19.204 | **12.47–15.59 s** by wall clock | Low for comparing gameplay speed: only 204 draws/55.18 s; 653 simulation ticks. The no-draw control took 1,646 frames/55.01 s and 1,321 ticks. Native Windows FPS and timing are not established |

Rendered and no-draw runs are reported separately: sustained low frame rate changes observed real-world duration on this machine. The slower run is not evidence that the game should be sped up, and the headless counter is not presented as an on-screen Windows measurement. The unmatched first no-draw pilot reached the first wall but did not complete the mineral orders; it is not included in the paired result. CSV evidence retained outside game assets.

## Original Windows sources and exclusions

| Source | Segment/cadence | Verified | What cannot be timed |
|---|---|---|---|
| [Ringtail, Windows M01](https://youtu.be/2jQ93-cdJeY?t=3307), [M02](https://youtu.be/2jQ93-cdJeY?t=3527) | M01 starts 55:07; M02 starts 58:47; public storyboard spacing 10 s | Author describes 60 fps Fraps, scaling 640×480 → 720p and edits at mission briefings | Capture FPS is not the in-game speed setting. Ten seconds can hide an entire drilling or walking event. No exact frame numbers, distances or timing inferred |
| [PRG, original Windows Driller Night](https://youtu.be/WtiAT-22jh0?t=108) | 2 s between 160×90 storyboard frames; inspected 00:00–00:48, 01:40–03:18 | Shows the crew, collection area and movement. Public player loaded but timed display stayed at 1:48 while buffering | No single positively identified out-and-back actor, same ground, clean contact start/end, or verified speed menu. Do not equate any fixed spacing with a completed action |
| [Reconstruction of Windows movement routine, address 00446610](https://github.com/robbert229/lrr-portable/blob/13f24d4/src/game/legoobject_unit.c#L7683-L7737), [object flags](https://github.com/trigger-segfault/OpenLRR/blob/main/src/openlrr/game/object/Object.h#L104) | Same non-vehicle on same ground, normal walking vs carrying; not a video | Carry flag 0x400 halves route speed for non-vehicles, before terrain modifiers. Consistent with matched M01 ratio | Does not set absolute cells/s by itself, and does not prove a specific video uses Normal |
| [OpenLRR terrain drilling update](https://github.com/trigger-segfault/OpenLRR/blob/2f6743cfabd40d43024e5d32737c9ff55a05030f/src/openlrr/game/object/Object.cpp#L2319-L2326) | Terrain type read for the active job; one assisting object affects duration | Confirms why one operator and identified terrain should be controlled | Not a measurement of a specific tile or stock Loose Rock duration |

**Next conclusive comparison:** record stock Windows M01 with the in-game speed menu before and after the sample, 1× playback, fixed overhead camera, no edits, one identified miner and type label on the face. Mark departure/arrival at the *same* two tile centres in both directions and first sustained tool contact / first wall-open frame, excluding pickup and unload. Repeat with three undisturbed examples; report contact intervals and uncertainty, not a universal multiplier. If game speed is unknown, only use *ratios from one continuous take* with otherwise matched terrain/route.
