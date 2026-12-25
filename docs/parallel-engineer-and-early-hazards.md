# Parallel engineers, early hazard balance retained

Original Windows PC manual, pp.25/27/29 (tool pickup and trained maintenance): https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf. The game already has multiple workers and independent job marks; the new field-equipped dispatch no longer treats a wrench errand as one global lock. Distinct reachable pending orders can request different free qualified engineers; the existing physical depot pickup, skills, belt capacity, job priority/pause, save validation and previous strict non-field route are retained. Automatic training still starts only when no engineer is already qualified. No new resource, route length or timing rule is imposed.

## Actual A/B and Continue

- M24: two genuine structures were built by ordinary placement, two engineers learned through the workshop, and the original timed landslide damaged both structures to 30. Both repair orders were issued via the actual inspection, with the service category paused. One was cancelled and then reissued. On resume the untouched previous source dispatched one wrench errand only; this source dispatched two and no third. Cold process Continue preserved both jobs. Two qualified workers physically arrived at the depot and received exactly one wrench each, repaired the two distinct buildings simultaneously, and restored both to 100 and powered. A separately reproduced branch cancels the second order and resumes only one: one wrench is collected, the other structure stays 30, no additional dispatch.
- Existing single automatic repair, service priority/pause, full belt, training and physical tool pickup all pass. Actual inspection layouts (12 workshop and 12 damage-inspector cases) coexist with the generic responsive HUD and service desk (12 each); 33/33 campaign simulations and 48/48 archived saves pass.

## Why two missions remain on their prior tools mode

A clean A/B experiment changed only the three field-equipment flags on M05 and M09. At the actual fresh mission entry, the same projected visible initial wall was marked with H. No resources, positions or event timings were altered.

| Mission | Previous brace | Experimental physical hammer | Original authored early event outcome |
|---|---:|---:|---|
| M05, (6,6) | 5.967 s | hammer 1.633 s, brace 10.000 s | Prior prevents ceiling at 7.000 s; new loses that branch (2 layers from ceiling). Both stop later wall falls. |
| M09, (8,12) | 5.967 s | hammer 1.633 s, brace 11.367 s | Prior permits 1 layer; new receives all 3 at 3.2, 6.7 and 10.2 s. |

These are Deep Shift authored times, not an asserted retail timing. The original PC manual supports physical tools, but exact original event deadlines and starting equipment in those mission layouts are unverified. Therefore the production flags and deadlines are unchanged for M05 and M09. The new early-route tests explicitly verify the retained brace strategies. 23/25 new campaign missions remain on the verified physical equipment system. No changes were made to historical save state.

Linux Godot 4.8 headless actual frontend inputs and scene state only; no raster frame, Windows hardware run, or audio generation.
