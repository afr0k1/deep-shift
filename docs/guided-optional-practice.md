# Guided optional practice (stage 175)

Reference: PC Windows manual pp. 33–35 describes advanced facilities and prerequisites; the original PC tutorial 6 is "Constructing Advanced Buildings" ([Windows longplay at 32:16](https://youtu.be/2jQ93-cdJeY?t=1936)). The existing authored T06 wins upon completion of a powered Support Station. The two existing exercises T09 (advanced Super Teleport) and T10 (stationary Mining Laser) cover the further branches without replacing the main lesson, reproducing the original maps, or adding mandatory tutorial gates.

After a successful main lesson with optional practices, the report's training-list action selects that lesson's card. It explicitly recommends optional practice and gives an independent next-lesson action (selects the card, does not launch it). A practice report returns to its parent lesson even if the player entered an optional practice before finishing the lesson. The main eight lessons and twenty-five campaign missions remain unchanged.

| Parent | Existing independent optional exercises |
|---|---|
| T02 | Tool belt |
| T03 | Power station, power reserve |
| T04 | Cargo ferry |
| T06 | Super Teleport (T09), Mining Laser (T10) |
| T07 | Chrome Crusher, drill relay |
| T08 | Slug repellent |

Status in the active campaign position:
- Not passed: no known success, no checkpoint.
- Checkpoint: existing independent F5, not proof of success.
- Passed: earned via a real active attempt (fresh or an unfinished restored checkpoint); replay starts fresh without erasing the success. An existing F5 is explicitly accessible as a separate action, and may predate the successful attempt.
- Legacy profiles without the earned-status key have no inferred practice records. Loading a terminal historical checkpoint, losing, opening a card, or reading an old save never credits a practice.
- Profile key `campaign/completed_practices` is an array of unique known practice IDs only; unknown/malformed entries ignored. Not part of the mandatory completion array, scores, best times, last mission results, or veteran assignments. Each of the five positions has independent earned status, old F5 paths unchanged; save error uses existing retry protection.
- No changes to practice maps, prerequisites, equipment, clock, or audio.

Validation: see native guided-practice test (actual main T06 construction, actual advanced/laser exercises, cold continuation and explicit optional skip) and profile contract test (synthetic legacy terminal/checkpoint only to test non-credit, malformed input, failure and position isolation). See the existing independent practice scenario tests for their physical material, equipment and historical F5 contracts.

## Verification results

- Guided native scene input, 1280×720 headless: fresh T06 wins after 42.3 s active driver time; manual next T07 selects card only, then optional T09 chosen; genuine resource supply, level-2 Support Station and partially delivered Super Teleport F5; cold powered Super victory after 38.23 s resumed driver time. T10 saves after the first real pulse, cold second pulse yields an actual depot receipt after 5.5 s; both earned flags persist cold, old F5 still available, global T06 F5 unchanged. Separate position 2 can restore a legacy terminal T10 fixture without awarding it. Final explicit next T07 does not auto-start.
- Menu 6 resolutions, all nine exercises × four combinations of earned/checkpoint (216), visible non-overlapping labels, real pointer/keyboard action and profile counts. Full 33/33 campaign/training, historical 111/111 restores, HUD 18/18, strict Save all passed. T01 ordinary report still selects T02. T02 belt, T06 advanced and laser, T07 crusher and narrow contact, drill relay, slug and practice framing passed.
- Existing T06 advanced test's previous wall-clock-only rotor assertion fails identically on exact stage 174 (line 73): main process deliberately disabled, while mechanisms are driven by active sim time. Corrected the *test* to assert rotor/time unchanged after idle wall time, then advance/render five real ticks and assert rotor moves. Full original scenario including actual power loss and recovery, separate checkpoint, and physical Super completion passes. No mechanism/runtime changes.
- Separate pre-existing diagnostic failures reproduced in exact stage 174 and stage 175: `power_bay_pointer_test.gd:116` legacy expected v31; `mission_brief_pages_frontend_test.gd:36` hard-coded old exact M02 briefing ending/line count. Not changed or counted as pass; power-bay helper can exit 0 after a nested assertion, so inspect logs. Existing power-reserve frontend explicitly skips headless; no physical display claim. No raster, native window, Windows, or original stopwatch acceptance.
