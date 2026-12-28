# Direct-site and paid-building return: M06 / M19 / M21 (№170)

This is the last compatible campaign group for the existing common
paid-receipt return policy. The PC manual describes returning a building
to the ship and recovering the ore and Energy Crystals on the ground
(printed p.33, Building Maintenance (D),
[scan](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=33)).
The direct delivery distinction also appears on p.15 and physical
construction on p.55. This does not establish exact retail prices or
refunds of stud/upgrade materials. No map, construction price, mission
objective, or earning-history semantics are changed.

- Fresh M06 gains the ordinary paid return for its authorized life-support
  building. Its preplaced generator and starting store are free, not paid.
  Bank-funded staged orders continue unchanged. A direct site is eligible
  only after the actual terminal bill: exactly 2 ore + 1 EC from the real
  pickups, zero outstanding bank, empty ground reservations, exactly
  placed 2+1, three physical deliveries out of three, no studs.
- Fresh M19 and M21 retain their specific paid-air/dock paths and add the
  general exact paid-building policy for other newly completed ordinary
  purchases. The old partial slots retain only their old capabilities.
  Free preplaced anchors remain nonreturnable; the strict validator
  rejects an invented receipt at them (M06 (1,3), M19 (2,8)/(4,7), M21
  (1,7)/(1,8)/(1,9)). No capability is inferred on Continue or from the
  current bank.
- The exact existing building recipe remains the receipt; pending bills
  have no paid building to return. The source validator preserves the
  split between bank, still-reserved ground, cargo in flight and placed
  material. The terminal guard checks the exact integer/vector types,
  complete placement, no outstanding amounts and valid provenance bool.
  Destroyed, free, incomplete, cancelled or stud-paid objects cannot
  manufacture that receipt; upgrades, fences and roads do not add terms.
- M08's nonphysical mining economy and restricted mission modes from
  earlier stages are unchanged. No redesign of direct construction or
  shore logistics is included.

## Actual resource semantics (no change to №163)

Warehouse history counts newly accepted mineral cargo, not a recycled
construction material or the balance. A completed direct construction
consumes the intended materials even if some never entered a warehouse.
After a completed building is returned, its spent ore and EC are secondary
materials: physical bank pickup increases stock but not the new-ore or
new-crystal counters. The completed construction itself still counts once;
a genuine rebuild counts another completed construction. This is not a
claim that the original loose ore or direct raw EC had been credited at
the warehouse before construction. The history deliberately excludes
direct deliveries and later recycling.

Cancellation is different. When an unfinished direct site used an
uncredited raw EC (`stored_crystal=false`), its physical setdown and
cancellation preserve that as uncredited material, so first actual depot
acceptance can still increase crystal-delivery history. Already banked EC
remains marked when dropped. This distinction was already present and is
not changed by the new guard. The ore history retains its prior
№163 treatment of even uncredited ore already sent to a cancelled project.

## Native M06 – zero-bank actual direct construction, return and recovery

`tests/m06_direct_support_return_frontend_test.gd`, four separate
processes (start/mid/station/finish):

1. Start with zero ore/EC bank and real initial floor piles 20 ore +2 EC.
   Order support at (1,4), direct bill reserves exactly 2+1; F5 t1.
   Cold mid-construction F5 t86 after a real EC is physically placed
   and ore in transit, neither a completed structure nor receipt exists.
2. Cold terminal: actual structure standing after all three placements.
   Remaining 18 ore +1 EC reach the warehouse as separate genuine
   new cargo (history 18/1, constructions1). A miner physically
   qualifies as driver on the completed station.
3. Release site, cancel return dialog with no change; confirmed return
   creates 2 ore +1 return EC on (1,4), bank/counters/time unchanged.
   F5 t1619. Cold physical pickup raises bank to 20 ore /2 EC; newly
   acquired ore remains18, crystal remains1, constructions1.
4. Actual warehouse upgrade spends five ore; selected explosives
   specialist qualifies and uses the real route to the hard face and rig.
   The already qualified driver actually returns the recovered Small
   Digger to the base; victory t3047. No station from a nonexistent
   source or retroactive training credit.

## Native M19 – mixed isolated purchase, local physical recycling

`tests/m19_mixed_shore_return_frontend_test.gd`, seven separate cold
processes including established actual fresh/absent/loose preparation:

- Two dry gates shut; actual paid Rapid Rider (2 EC), same landed founder
  #1, six-person crew, operating western support. Spend the last banked
  EC on a separate real western station, then excavate raw EC (14,10)
  physically on the disconnected eastern shore.
- M19 SOUTH(13,11) site commits bank2 ore + this raw EC from the ground,
  local field depot anchor(13,10), door(12,10), mixed physical transports.
  Cold complete and vacate. Cancel dialog preserves bank, field layout,
  workers and time. Confirm removes SOUTH, creates ground2+1. Bank3/0,
  new ore history3, new EC history1, t840; west support stays powered.
- Cold founder actually picks returned EC at (13,11) with field-depot
  receipt destination, bank still zero EC, F5 t871. Next cold physical
  deposit at door (12,10), followed by both returned ore: bank5/1,
  history remains 3/1. Both gates still closed, no fictional dry route.
- Reinvest exact recovered 2+1 through the real field-store entrance:
  rebuild on the cleared known SOUTH cell, founder physically leaves
  with supply from the door, F5 t977, next cold completes support. A
  first alternative nearby location (14,11) failed its actual placement
  checks; the accepted route is a real rebuild, not a claim that a new
  site was valid.
- Only then actually open the two dry gates and win 35/35 at t4442,
  mined/delivered fresh EC36, raw ore history3, same original paid hull2,
  no rescue or extra crew. No bank or history injection.

## Fixtures, old rules and regression

`tests/direct_and_special_building_return_test.gd` uses the actual
campaign data and real ground reveal routine:

- Strict terminal guard rejects outstanding bank/ground, short placement,
  short delivery, altered provenance type, stud payment, extra field, wrong
  numeric/vector type and wrong building kind. Both legitimate boolean
  origins accepted at terminal placement.
- Genuine ordinary M06 bank-funded staged support after physically
  accepting initial raw stock; fresh receipt round-trip and physical
  site refund. Same prior configuration (no general capability) has
  no return. Preplaced generator cannot receive an invented receipt.
- Fresh M19/M21 additional actual paid pads (2+1) with exact ground
  return and strict receipt snapshots; free anchors rejected. M21's
  real shovel fetch and clearing two rubble layers, paid road restores
  original power/air before new pad. Corresponding prior partial profiles
  buy identical pads without paid receipt but an actual new support
  station still gets the original 2+1 air-only receipt and physical return.
- Separate real M06 incomplete raw EC physically placed, then cancel:
  no building receipt, no completed-construction count, loose EC has no
  refund tag. Cold physical collection credits fresh crystal 0→1.
- Earlier №167 and №169 actual purchase fixtures still pass, their
  inventory assertion updated only to recognize the authorized M06 flag.
  Regression: campaign 33/33, 111/111 archived F5, 18 HUD combinations
  (6 window sizes × 3 densities), and strict `save_test.gd` PASS also
  including authentic v1/v2/v3 migration. All final logs clean.

All acceptance here is Godot headless native gameplay/controlled physical
fixtures, not Windows raster rendering, real-time video or subjective
audio listening. No asset or music change, push or export.
