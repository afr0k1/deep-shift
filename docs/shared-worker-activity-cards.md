# Current field activity in the selected and hover-only unit cards (№177)

The original PC manual distinguishes current work (drilling, carrying,
construction, obtaining tools, rest, etc.) in the action/thought display
([printed pp.45–46](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=45))
and gives the unit overview for tools and actual learned skills
([printed p.54](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=54)).
These references support reading the current action, not a claim that
the retail hover card used our exact new Russian text.

The previous Deep Shift selected-card hint covered only a subset of
actual jobs. Several real jobs such as courses, recharge and recovery
fell back to an apparently available movement command even while busy.
The existing 350 ms transient miner hover described inventory and
qualified skills but generally did not say what the worker was doing.

`game/worker_activity.gd` is a common read-only descriptor for those
two existing surfaces. It reads the worker's actual state, cargo,
position/path, visible target if relevant, true service/foundation
position, actual power and existing guard, hold, stun and breather
predicates. It does not dispatch work, advance a clock, call pathfinding
or create new persistent state. Training says the worker is approaching
or studying until the existing simulation actually sets the qualification;
the separate inventory/skills overview still reflects actual learned
flags only. An unobserved coordinate is not printed. Unknown states have
an honest short busy description rather than a movement promise.

The descriptor distinguishes actual pickup/approach vs carrying vs
physical setdown, quarry kit fetch, brace/repair, power availability,
engineer bay assignment, refinery feed/processing/output, spent and
charged crystal delivery, shore supply, guard duty, hunger/exhaustion,
boarding/recovery and actual stationary idle. Existing calibrated
drill-progress reporting, joint drilling and selected hold are retained.
The selected card's tooltip includes a movement action only when the
existing state permits issuing one (destination still needs a valid
route). The existing compact label may truncate long name/action pairs;
its tooltip and the sole hover card provide the complete text. The
hover card still uses the same dwell, native depth picking, fog, controls
and pause exclusions. No permanent overhead label, extra pointer
surface or new panel is added; the optional existing U overlay remains
off by default, unchanged in behavior. Existing food/shield/qualification
controls remain available.

## Native M06 physical work – both cards, 18 size/density combinations

`tests/m06_live_unit_task_frontend_test.gd` uses real zero-bank direct
construction inherited from the existing earned campaign route. Two
separate native processes, final clean logs:

- At tick1 actual incoming supply pickup is described in both the
  selected card/tooltip and the 350 ms hover-only overview under an
  injected real engine pointer event. Check six sizes × three densities
  (18). Same actual carried materials and setdown at tick76;
  F5 tick86 with one crystal placed and ore in transit.
- Cold Continue, select and hover the actual same incoming material
  carrier with matching activity. The completed station serves a real
  future driver's course: approach t1522, actual study t1563, qualification
  and idle t1619. The qualification appears in skills only after the
  actual course completes. Actual explosives kit fetch t1909 and
  carry t1946; the driver recovers the real Small Digger, victory t2636.
  Once boarded, the existing vehicle-only UI takes over; the foot hover
  card is not extended to a parked or driven vehicle.
- Every verified card inspection compares the full saved simulation state
  before/after pointer and selection. Real input and dwell, not direct
  assignment of tooltip text. U remains OFF, no overhead plates,
  no mutation of simulation, stock, elapsed time or revealed cells.
  Early native test selection could hit the overlying building after
  viewport resize; final clean test reacquires a real visible miner
  projection and checks the actual data, rather than accepting a generic
  building fallback.

## Controlled descriptor checks

`tests/worker_activity_descriptor_test.gd` exercises copied worker
records for rare state branches, explicitly not a synthetic gameplay
victory. It checks hidden destination withheld, status for cargo wait,
tool pickup, brace, training, recharge, refinery, recovery, unknown
busy and stunned fallback; no false movement eligibility. A complete
real opening snapshot is unchanged before/after inspection of actual
workers, without creating classic or selected hold metadata. A separate small
physical fixture actually collects a crystal, holds the laden miner and
checks the precise classic command wording: continue the current cargo
delivery, do not redirect. Another physically mined/collected cargo
route chooses the actual intake plant rather than the store; the shared
status reads “Несёт к станции”. The unchanged actual M02 classic-selection
write/cold route preserves the loaded reservation and delivers both real
crystals without duplication. Calibrated real M10 drilling progress and
genuine v26/v27 legacy behavior also pass the unchanged
`erode_works_pacing_test.gd`.

These are headless actual scene/UI and geometry checks, not a Windows
raster, subjective readability, performance or audio acceptance claim.
No asset, music, amount, work timing, rule, save schema or objective change.

## Native M16 recharge – same action before and after cold Continue

`tests/m16_recharge_shared_cards_frontend_test.gd`, three final separate
processes (write/order/cold), all clean exit0. Actual paid plant operation
produces stock1 and exhausted1. Real order: miner at (2,9) with path2,
both cards “Идёт за кристаллом”. After physically leaving the occluding
Tool Store, actual discharged cargo is carried at (3,8), path1:
“Несёт на зарядку”. At the real working tile (4,8), no path,
cargo discharged: both “Заряжает кристалл”, F5 tick147. Cold same phase
persists. Actual changed cargo charged at (4,8) then shows
“Несёт заряженный ЭК” while stock remains1; physical receipt at the
base makes stock2/discharged0. Native movement brings the same idle
person into view at (4,7); both cards show “Свободен”. Busy tooltip
does not promise ПКМ movement, dwell and selection do not mutate
snapshot/elapsed/fog; U default OFF, explicit on/off remains operational.

Initial test-driver attempt tried to select the worker while occluded
inside the store; final test waits for the real carrier to physically
emerge, then uses the normal projected pointer. Helper fails nonzero
on any unexpected actual card, instead of accepting a later PASS print.

## Final regression

- Complete campaign 33/33. 111/111 historical F5, including live
  archived M05 delivery 4→5 and another save. Strict save_test PASS
  (authentic v1/v2/v3 migrations included). Responsive HUD 18 window/density
  combinations PASS.
- Existing actual optional U icon tests M01/M03 and M24 (12 layouts each
  applicable), group meal 18×3 states, actual name write and cold clear
  across missions, and M02 classic selection write/cold all passed.
  Existing M10 calibrated/legacy drill percentage test passed.
- All final native M06/M16 and regression logs clean. Production
  code is read-only status/tooltip logic and not a change to simulation
  work, timing or saving.
