# The field briefing describes the expedition actually being played

The campaign menu describes a **new** expedition. F4 after Continue now respects the restored flags when a historical expedition has today's layout dimensions and objective. The existing objective-only fallback still handles different layouts or objectives. This change only selects text: no rules are added to an old save.

Confirmed before and after through the main-menu Continue button and the F4 reader:

* **M04 / pre_crew_air_m04_v31**: two people, fixed drain –1, no reinforcements, and immediate construction. F4 previously promised haulers and recruitment-dependent drain. **pre_staged_m04_v31** really had three people, –1.5, recruitment and immediate construction: it must keep only the crew warning. An actual new M04 still tells the player to expect deliveries.
* **M13:** a six-person expedition from before per-worker air rates uses –1, not –1.2; powered support halts depletion without filling the reserve. It no longer promises increasing demand or a ten-person oxygen allowance. A recent six-person save still shows both genuine crew and station rules. Recruitment instructions and the nine-person slug hint require the corresponding saved capabilities.
* **M14:** a pre-return five-person expedition can still use the east exit or drill a detour, but its F4 no longer advertises returning a miner to the ship. A newer four-person Continue and a fresh five-person start keep that option.
* **M21:** its pre-return briefing never promised this option; it stays unchanged.

Ten real menu journeys, each at 1280×720 and 800×480; Page Down exposes the last line when a genuine longer briefing requires scrolling. Forty-five paused frames left workers, crew size, simulation ticks, oxygen, stocks and fog unchanged; F4 resumed the same expedition. The three fresh-start texts remain byte-for-byte identical. The older M04 construction regression now also checks the actual current M13 five-person baseline rather than expecting the previously retired flat rule in a *new* expedition.
