# Player-facing changes and evidence: the training field

The eight numbered entries under **Обучение** are the base training campaign; optional practices are different entries and do not count as passing these lessons. Each was started through its menu and won via ordinary input and game rules. T01–T03 were completed successively from an empty profile; the others started on separate empty profiles. These are route-informed tests that use normal game input and a controlled simulation clock, not a human blind run.

| Lesson | What to try | What actually makes the difference |
|---|---|---|
| T01 | Select a miner, order movement, then haul the crystal | An order is not an arrival. |
| T02 | Fetch the next tool at the depot; drill, clear, and haul | Waiting for the tool and having the tool now give different instructions. |
| T03 | Improve the depot, build and power the pad and station, then upgrade the station | During construction the HUD distinguishes actual materials on site from loads in transit. |
| T04 | Deliver 3 with a truck, reach the far water using the boat, fly across lava and land | The marker points to the dock/pad before a vehicle is ready, not to an unreachable destination. |
| T05 | Improve the depot, train, open the passage, and bring the crystal back | A clear tunnel with zero stored crystals is not a win. |
| T06 | Place a powered path, build a generator and connect the air station | Workers really bring materials. A foundation is not a commissioned building. |
| T07 | Drill and switch between three rigs, park and return the crystal | HUD separates work ordered from the rig actually drilling. |
| T08 | Build and power the fence, then wait for the monster to leave | A powered fence alone is not victory. |

**Field interaction.** The top-view normal tool puts a small action label next to the cursor. Hover cannot reveal hidden ground, and setting a destination is not a guarantee of connectivity. An impossible command leaves an existing walk intact. The optional camera cannot expose hidden contents through an isolated cell surrounded by surveyed water: a low opaque rock is drawn identically over every possible concealed kind. On the M12 scout route, switching all three views leaves the same 292 surveyed cells.

**Sound.** The mixer can be captured with `tests/m01_live_drill_capture.gd` (pass an existing writable output directory as the final argument). A 1× M01 sample on Linux measured one contact and one stop. A single contact in that sample peaked at −27.68 dBFS on the **full** mix, and after the wall fell the environment continued. This is not a retail sound match or a measurement on physical Windows speakers. A separate heel-contact fix prevents visual frame-rate easing from suppressing the first audible contact after resuming walking. The same M01 route now makes 27 earth and 1 metal contacts at each of 5, 30 and 60 render updates/sec. No walk sound is added on idle, pause or teleport.

**Original references and limits.** [Ringtail PC recording](https://youtu.be/2jQ93-cdJeY) includes the eight lessons; exact chapter references, route files and other original sources are in [T01–03](first-three-field-lessons.md), [T04–05](vehicle-and-tunnel-school-field-routes.md), [T06–08](base-training-power-and-drilling.md) and [pointer](tactical-mouse-feedback.md). We compared visible teaching cues and staging, not original code, masks, win predicates or isolated studio audio. This release's route coverage (25 main plus 8 base training) does not mean exact reproduction of all maps/mechanics. Native Windows input, GPU mixing and speakers remain unverified.
