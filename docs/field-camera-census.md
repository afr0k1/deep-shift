# Actual first-screen camera census

Baseline: v334 production-content PCK (SHA c6f36910e08bef40daea93c0af6c52aa5f9b6bcd0cd9e9b1bbdc26bb56530d12), using an earned profile, return to title and actual campaign launch for every row, default top camera, no progress writes. 25/25 at **both** 1280×720 and 800×480 with all 50 screen images. Small-window coverage combines two captured runs (M01–M15 and M16–M25) after the first process was cut short. The half-width pair is not one uninterrupted play-through. No claim to gaming hardware frame rates.

The projected 0.83 vertical marker near an actual miner is a stable comparison ruler, **not** the real bounding height of his particular mesh/pose. The sparse 12-point cursor probes test whether the opening affords a direct hit on each current miner without scrolling, including HUD filtering and ordinary scene occlusion. Zero successful probes does **not** establish that the object is invisible or impossible to select. Known floor includes water/lava centres for comparing strategic spread; neither the screenshot nor the test reveals unknown map content to the player. Do not copy a single numerical zoom to every mission: some openings genuinely need both shores or divided teams.

| Mission | Projected marker px, 720p / 480p | Crew hit by samples, 720p / 480p | Known floor centres |
| --- | ---: | --- | ---: |
| M01 | 23.5 / 15.7 | 2/3 / 2/3 | 65 |
| M02 | 35.9 / 21.5 | 2/3 / 3/3 | 72 |
| M03 | 24.7 / 16.4 | 3/3 / 3/3 | 71 |
| M04 | 27.1 / 18.0 | 2/2 / 2/2 | 60 |
| M05 | 19.6 / 13.1 | 3/3 / 3/3 | 95 |
| M06 | 36.1 / 24.1 | 2/2 / 2/2 | 15 |
| M07 | 32.7 / 21.8 | 3/3 / 3/3 | 17 |
| M08 | 19.5 / 13.0 | 3/3 / 3/3 | 90 |
| M09 | 18.6 / 12.4 | 3/3 / 3/3 | 111 |
| M10 | 18.2 / 12.1 | 3/3 / 3/3 | 121 |
| M11 | 24.6 / 14.9 | 3/3 / 3/3 | 122 |
| M12 | 17.9 / 11.9 | 3/3 / 3/3 | 120 |
| M13 | 18.7 / 12.4 | 5/5 / 5/5 | 100 |
| M14 | 23.4 / 15.3 | 5/5 / 5/5 | 101 |
| M15 | 15.6 / 10.4 | 3/3 / 3/3 | 171 |
| M16 | 12.7 / 8.5 | 5/6 / 5/6 | 304 |
| M17 | 16.0 / 10.7 | 6/7 / 6/7 | 149 |
| M18 | 16.5 / 11.0 | 8/8 / 8/8 | 116 |
| M19 | 17.3 / 11.5 | 6/6 / 6/6 | 136 |
| M20 | 24.2 / 16.1 | 0/1 / 0/1 | 56 |
| M21 | 16.7 / 11.1 | 7/7 / 7/7 | 116 |
| M22 | 10.9 / 7.3 | 6/6 / 5/6 | 443 |
| M23 | 16.0 / 10.7 | 9/9 / 9/9 | 124 |
| M24 | 14.9 / 9.9 | 7/9 / 7/9 | 167 |
| M25 | 15.9 / 10.6 | 6/6 / 6/6 | 110 |
 
Targeted v335 retests: [M12 and M13 actual work camera](m12-m13-starting-work-camera.md). Their higher default scales do not change manual zoom, clip targets behind unexplored walls or change running speeds. The smallest untouched openings at baseline, M16 / M22, need strategic-vs-local trials rather than untested global changes. 

Reproduce: tests/expedition_opening_camera_audit.gd with an earned profile copy and an output path. Add small for 800×480 and first=N last=N to capture a batch. All screenshot frames and JSON were saved in the run output. The executable and source work on independently verified packages; this was a Linux X11 Godot 4.8 screen test, not a native Windows run.

The census above remains the v334 comparison, not the current configuration. Follow-up packaged tests exercise the [first M12/M13 working view](m12-m13-starting-work-camera.md), [both crews and two working faces in M16](m16-split-opening.md), and [M22's reachable crew and still-visible crossings](lake-of-fire-field-route.md). The last two test alternate routes and manual zoom across a saved game; opening screenshots alone do not prove completion.
