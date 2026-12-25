# Vehicle engine continuity at irregular display rates

The original PC game has distinct motor, drill and machinery cues; this project uses the existing credited recordings and spatial engine pools, not the original game's audio files. No audio assets, music, gain settings, vehicle speeds, route logic or resource costs are changed here.

The prior audio planner classified a vehicle as moving only when its position changed by less than .55 cells between render samples, except for a special Hover Scout bound. Ordinary actual motion at slow displays or 2x could exceed that threshold, making a visibly moving boat or aircraft silent. Increasing the arbitrary threshold would also mistake relocation/teleport poses for powered movement.

Now the simulation reports an engine-motion contact only after its existing fixed-step route code actually changes a vehicle's position. Audio planning consumes those contacts once per audio update, keeping the prior voice budget, spatial localization, age/release and work-loop behavior. Paused/menu/muted audio cleanup clears pending contacts alongside existing voices. Unchanged idle, stowed or evacuated vehicles cannot create a route-motion event; boarding, carrier reposition, world teleport and loaded snapshots are not motor movement. No new fields are added to saved simulation state.

## Verification

- Same cold M11 actual paid Rapid Rider already moving on its rescue route, actual 2x HUD control, 4 Hz sampled gameplay: before 0/12 existing engine voice samples for actual travel .58–.625 tiles; after 12/12. Actual local eye camera; stopped craft releases voice, pause leaves simulation position and pending contacts unchanged, existing audio cleanup stops voice.
- Same actual paid M21 Tunnel Scout slot and genuine surveyed flight command: original planner 0/13 samples for actual travel up to 1.77 tiles at 2x/5 Hz; new planner 13/13. At ordinary 1x/5 Hz actual flight 19/19, max .967. Cold selected vessel before next fixed tick is not assigned a motor, and completed movement becomes silent.
- Actual independent M12 Hover Scout physical driver training/boarding emits no phantom vehicle motion; ordinary low-rate flight 19/19 and 2x 11/11 existing engine voice samples, final step still audible and stopped craft quiet. This preserves the earlier Scout-only fix without a separate heuristic.
- Real M11 Cargo Carrier with actual loaded truck and miner: only carrier emits motor-route contacts during movement, not the stowed truck or passenger. Ordinary ramp, twin propeller wash, saved crossing and beach unload tests remain.
- Focused physics fixture verifies actual movement event for all 11 engine vehicle kinds and absence for idle/stowed position changes.
- 33/33 internal mission scenarios, 48/48 archived saves, 36 vehicle rail cases, 18 responsive HUD cases, native cue/resource event, sound-bank and existing recorded-loop integrity, watercraft motion tests pass. Tests ran real Godot headless; active existing AudioStreamPlayer2D state, assigned owner and gain were observed through the offline planning entry, not actual PCM/listening output or native Windows. No new sound/music generated.
