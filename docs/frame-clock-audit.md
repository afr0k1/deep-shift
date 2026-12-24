# M01: when does 1× actually slow down?

**Decision: keep the gameplay clock and the default Godot cap.** Healthy 10–60 FPS maintained 1×. A stable 5 FPS did not. This is a per-frame budget; isolated stalls can also lose time when average FPS is higher. Speeding up game logic to compensate would also speed up healthy machines and could unfairly advance queued work or oxygen after a window stall.

**Test.** On unmodified v331 gameplay code (main, simulation, PC tempo and project settings match the archived v331 bytes), one fresh process used ordinary title → M01 and clicked the opening wall. A post-process observer recorded OS monotonic timestamps, actual Node process delta, the campaign scheduler’s elapsed ticks and worker state. No direct ticking, time scaling or movie mode. The same process changed the real engine FPS cap and sampled roughly five seconds per plateau, excluding five transition frames. A separate 1.25 s imposed main-thread sleep simulated a single hitch, first active and then behind the actual Escape pause menu. The tests below use the no-draw backend to isolate timing, **not** to claim native Windows rendering performance.

| Requested FPS | Observed FPS | Wall s | Engine delta sum s | Actual sim ticks | Game time / normal |
|---:|---:|---:|---:|---:|---:|
| 30 | 29.85 | 4.991 | 4.985 | 120 | 100.2% |
| 60 | 59.21 | 4.999 | 4.999 | 120 | 100.0% |
| 15 | 15.00 | 5.000 | 5.016 | 121 | 100.8% |
| 10 | 10.00 | 4.998 | 5.004 | 120 | 100.0% |
| 5 | 5.00 | 4.800 | 3.200 | 76 | 66.0% |
| back to 30 | 30.00 | 5.000 | 4.992 | 120 | 100.0% |

Normal equals 24 game sim ticks per real second: 30 Hz fixed campaign scheduler × 0.8 authored clock rate. A boundary tick is ~0.8% of a 5 s window; the 15 FPS +0.8% is not evidence that the game runs faster. At 5 Hz each elapsed 200 ms supplied ~133.3 ms game-engine delta before the authored scale. No missing backlog returned on recovery. Behind pause the entire 1.620 s sample, including the deliberate stall, advanced **zero ticks**; resuming gave 15 ticks in 0.633 s, with no individual resume frame exceeding one tick. In the active hitch interval (1.624 s), the bounded delta sum was 0.500 s, or 12 campaign ticks in total, instead of making up 1.25 s. A deliberately introduced sleep happens after the engine has computed the current frame delta, so its adjustment appears on the following frame, not at the same observer timestamp.

**Cause.** The game’s main loop passes its received delta times the selected speed and 0.8 baseline to the fixed-step simulation. The scheduler then consumes its accumulator in 1/30 s steps; the gameplay path has no additional frame-delta clamp. Godot 4.8 runtime reported 60 physics Hz and max 8 physics steps per rendered frame, giving a stable-rate crossover around **7.5 FPS**. Godot’s [engine settings](https://docs.godotengine.org/en/stable/classes/class_engine.html#class-engine-property-max-physics-steps-per-frame) document that sustained FPS below this bound slows the project; the [engine's iteration loop](https://github.com/godotengine/godot/blob/master/main/main.cpp) also reduces the delta delivered to ordinary process callbacks for skipped physics steps. The engine can keep a fractional remainder and smooth frame timing; 8/60 is not an exact ceiling for every isolated process delta. No simulation speed constant was changed.

**Not just startup.** In the preceding real X11/llvmpipe 800×480 M01 recording, wall-clock windows 5–15, 15–25, 25–35, 35–45, and 45–55 s sustained 4.63, 3.51, 3.91, 3.44, and 3.53 FPS respectively; their tick progression was 62%, 46%, 52%, 46%, and 47% of intended. This explains the stand’s long apparent drilling times. It does not show that native Windows or a GPU with healthy frame pacing has the same slowdown. Absolute original-game timing remains independently unverified; this audit only controls the remaster clock.

**Reproduce on an empty profile:** Godot 4.8, no movie capture, `godot --headless --max-fps 30 --path . --script res://tests/frameclock_audit.gd -- /absolute/writable/clock.csv`. The output is a diagnostic trace, not a timing-sensitive gate for CI. Next actionable work is frame-time/performance profiling or a Windows-frametime capture if players actually see sustained sub-8 FPS; changing a walking multiplier is not a remedy for this case.
