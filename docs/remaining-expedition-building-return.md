# Common paid-building return in six remaining compatible expeditions (№169)

## Scope, evidence and boundary

The same original PC manual rule used in №167 (printed p.33, Building
Maintenance (D), “Teleport Building To LMS Explorer”
[scan](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=33))
describes removing a building to recover the ore and Energy Crystals
physically left behind. It does not establish retail percentages, stud
refunds or any of Deep Shift's authored prices. See
[expedition-building-return.md](expedition-building-return.md) for the
shared receipt, physical logistics and save contract.

Extend the *same* existing field receipt capability, on fresh launch only,
to M07 (Search 'n' Rescue), M09 (Frozen Frenzy), M11 (Water Lot Of Fun),
M12 (Water Works), M14 (Don't Panic) and M25 (Rocky Horror). Exact mission
validation takes account of rescue/recovery rather than mineral quota in
M07/M09, M09's zero-stock grid, M11's trained sailor and quarry equipment,
M12's crew-air/rescue/evacuation, M14's lava crossings and evacuation,
and M25's fleet/crew/patrol. The initial buildings, studied upgrades, paid
road/fence kits, and stud/mixed recipes cannot manufacture a paid raw
building receipt. Existing campaign cost and objective rules are unchanged.

The remaining campaign scopes are not silently changed:
- M01/M03/M05/M10/M20 restrict the available construction orders. M10's
  free-store/road/upgrade relocation and M20's rescue are separate.
- M06's only paid building option uses its direct staged site-supply
  mechanism; M08's old immediate mining economy has `collect_piles=false`,
  so ordinary physical refund piles could not be collected there.
- M19's existing special support and paid dock salvage and M21's paid air
  salvage retain their exact limits; M04 and all prior capabilities/lessons
  retain their own policies.

Directional paid docks now always include their real occupied berth in the
return footprint. A dock cannot disappear with an associated active sailor,
a waiting/launching passenger, a berth occupant or any parked hull with
that dock as its origin. This preserves the already established far-shore
M19 policy while covering the optional directed M11 dock. The vessel must
be returned or the berth otherwise safely vacated first, with separate
resource receipts for vessel and structure.

## Physical M11 acceptance — three cold native processes

`tests/m11_paid_dock_return_frontend_test.gd` inherits the real two-docks
preparation route: original FAR (12,5) unreturnable; new directional NEAR
(7,9) paid 8 ore + 1 EC and physically commissioned. Its actual DOWN-facing
record reserves (7,9) and wet berth (7,10); the final rerun explicitly
asserts this footprint. Pay two EC for a real
empty hull (7,10). Its dock origin blocks the building's return action.

Return the empty vessel separately; creates 2 return EC at (7,8) without
crediting the stock. Cancel the building dialog once, then confirm.
NEAR creates a distinct pile of 8 ore +1 return EC at (7,9). F5 t1888:
bank 0 ore / 3 EC, mined 9, raw ore history 1, completed buildings 4,
all unchanged by either return. FAR remains powered.

Cold Continue, physically collect the vessel refund into bank (5 EC),
then the structure's materials (8 ore / 6 EC). Mined 9, raw ore history 1
and construction history 4 unchanged. Continue actual dry extraction to
15/15 victory, mined 18, raw ore history 1; FAR remains powered, NEAR
remains absent. No claim that a new ferry voyage was needed for this route.

## Four actual-purchase fixtures and old-slot controls

`tests/remaining_building_return_test.gd` loads the authentic campaign
data and game's actual dry-region reveal routine. M07, M12 and M25 each
purchase a real generator 2 ore +1 EC near the starting store, F5 data
round-trip, remove it to the exact ground pile and prove no immediate bank
or mineral history credit. M14 first actually moves all five workers out
of the sealed opening, waits for the western passage to flood, physically
drills the two northern crossings and activates both authored lava waves.
A worker crosses to the eastern base region; the nearest actual crystal
wall (22,9) is drilled, manually collected and deposited. At t777 the
miner is at original store (24,11), stock1, both gates crossed. Only then
can a real 2+1 generator beside the base (23,11) be paid for and returned.
The entire escape/budget route is repeated from the genuine pre-feature
configuration to prove the same old purchase remains without receipt.

All six fresh capability configurations, including M09/M11, round-trip
strict save data; the corresponding pre-feature configurations restore
without capability. Exact malformed paid records, missing/nonboolean
capability and changed mission objective fail validation. Return piles
cannot be credited twice. The №167 fixture still exercises the five prior
expansions, original terms and actual paid station upgrade, with its full
campaign capability-inventory assertion updated solely for the six
newly authorized scenarios.

## M09 blackout, actual carriage and recovery-objective acceptance

`tests/m09_blackout_pad_return_frontend_test.gd`: five separate native
processes, final clean pass, including independent assertions on physical
carrier position, cargo, bank and ore/mining history.

- Fresh parallel opening: generator and station paid before stock runs
  out; actual northern crystal is carried in the dark F5 t956. Cold
  physically delivered and restore full air; mine actual ore and the
  additional real crystals. All three buildings PWR(2,13), LIFE(2,12) and
  BAY(3,14) have actual 2 ore+1 EC receipts. Train an actual driver.
  F5 t9845, bank2 EC / mined3.
- Actual purchased Truck 2 EC leaves stock0, PWR/LIFE/BAY unpowered;
  qualified driver boards and physically moves away to (5,14). Cancel
  building return without effects; confirm BAY return to the ground as
  2 ore +1 return EC. No change to bank/counters/air from the action
  itself. F5 t9982, stock0, air95.5667, acquired3.
- Cold actual Truck loads the returned original crystal at (3,14);
  its cargo/refund tag persists while stock remains zero and PWR/LIFE
  remain dark. At actual base (3,13) unload clears the carrier and refund
  tag, credits bank1 and reconnects both generator and life support.
  Newly mined-crystal and newly received raw-ore history do not change.
  Signals match load(3,14), unload/deposit(3,13). Air grows from
  92.9667 to 93.2778, F5 t10064. The initial test subscribed only to a
  pedestrian pickup signal; the corrected assertion independently
  verifies the true truck path, not a fabricated pickup or changed SFX.
- Final cold Continue, real worker reaches Tunnel Transport (24,14).
  Recovery victory t11441, air100, bank1, mined3. No additional deposited
  raw crystal is used to restore power; the reclaimed crystal is the
  original material, not new discovery credit.

## Regression and assets

Campaign 33/33. Existing №167 return fixture passed after the explicitly
approved list expansion. 111/111 historical F5, strict `save_test.gd`, and six window
sizes × three densities (18 HUD combinations) passed. The native routes
verify actual simulation/UI input, not Windows raster rendering or audio
listening. No game asset/music, objective, recipe, GitHub push or build
publication was changed.
