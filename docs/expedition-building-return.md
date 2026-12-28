# Paid construction return — expansion to five authored expeditions (№167)

## Scope and primary-source boundary

The original Windows PC manual, printed p.33, Building Maintenance,
(D) “Teleport Building To LMS Explorer”
([scan](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=33);
[UK-edition transcription, p.38](https://manuals.plus/m/64f622e54832be8f4a4ed6f4853d0aced0520f78d057e0b2d8e4f45968011b15#page=38)),
describes teleporting a building back to the ship in a resource shortage,
leaving the building's ore and Energy Crystals on the ground for collection,
with the consequence that its services are no longer available. The manual
does not establish the exact Deep Shift construction prices, a refund of
studs or upgrade materials, or permission to eliminate preplaced buildings.
This implementation is an authored re-use of Deep Shift's existing strict
paid-receipt rule, not a retail pricing or score reconstruction.

Newly launched Rock Hard (M13), Ice Spy (M15), Lava Laughter (M17),
Oresome (M18), and Lake of Fire (M22) opt into `field_building_return`.
They keep their original authored maps, objectives, prices, build modes,
construction requirements, air rates, and resource deliveries. The existing
M02/M04/M16/M19/M21/M23/M24/T03 paths are not replaced or expanded; M10
relocation, other missions, and training are also unchanged. A historical
slot without the capability does not receive it on Continue, even if the
same kind of structure was paid for before this change.

Only a completed, actually paid structure with an exact existing raw
ore/EC recipe receives `building_paid`. The starting store, preplaced
buildings, roads, fences, zero-cost or stud-funded and mixed nonmatching
recipes have no receipt. Upgrading a paid building does not change its
stored original receipt. The existing occupancy, physical footprint, pile,
pending work, refinery processing and terrain checks still block return.
Selection uses the existing confirmation dialog; cancellation has no
effects. Confirmation removes the structure, refreshes power/objectives,
and creates a physical return pile. None of its ore or EC reaches the
bank until physically carried to a depot. #163's return-provenance ledger
prevents repeated returned ore or EC from inflating newly mined/delivered
numbers; subsequent actual new construction is a distinct completion.
The dialog adds the existing life-support crew warning to the newly opted-in
crew-air expeditions, without changing the text on the established paths.

The existing strict F5 format uses optional mission-specific capability
and exact receipt fields; validation now accepts only the five additional
authored scenario configurations and rejects wrong boolean, goal, recipe,
or missing capability. No historical slot is retrofitted. No new save
version, field mutation on Continue, or new pricing model is needed.

## Evidence (Godot headless native input, not raster/Windows acceptance)

### M18 – actual factory relocation/rebuild economics
`tests/m18_paid_refinery_return_frontend_test.gd` (two processes, fresh and finish):

- Actual power recovery after clearing (2,8), preplaced station (1,6)
  unreturnable even after upgrade. Actual first refinery at (2,9) costs
  20 ore + 3 EC. Four genuine refinery processing trips each disable
  return while working and physically produce four construction blocks.
- Actual second refinery completes from four studs + 3 EC (no receipt,
  no return action). Return of first refinery is confirmed only after
  workers finish. First cancel leaves it intact; confirmation creates
  a pile 20 ore + 3 return EC and leaves bank 3 ore / 2 EC, mined 7,
  raw ore receipts 43, completed buildings 2. F5 at tick 1640.
- Cold Continue, physical collection makes bank 23 ore / 5 EC. Raw ore
  receipts remain 43, mined remains 7. Re-erect the refinery on the
  released footprint with that recovered 20+3; bank returns to 3/2 and
  completed buildings increments to 3. This route funds a real replacement
  refinery rather than pretending that a different workshop was built.
  The actual operation revives the facility without increasing the
  new-mineral report. Mining through two opened galleries wins 35/35,
  mined 40, ore receipts 44, completed buildings 3.

### M22 – life-support tradeoff at the end of the expedition
`tests/m22_paid_air_return_frontend_test.gd` (four separate processes):
- From starting 10 ore/3 EC pay for generator and support station; original
  base is not returnable. Open both northern bridges (11,5)/(22,6);
  38 physical mined deliveries stock 39/40 at tick 3974, 6 crew,
  air 165, capacity 10.
- Cold Continue, cancel leaves original station and stock untouched.
  Confirm paid station at (2,9) creates 2 ore + 1 return EC; bank remains
  39. Capacity falls from 10 to 9; air rate changes from zero at full
  reserve to -1, and 30 ticks drain 165 to 164. F5 at t4008, still no
  victory or new mining credit.
- Second Cold Continue: carried returned EC still does not count in stock;
  real pickup (2,9) and depot seat (4,9) deliver it, finishing at
  t4054 with 40/40, mined 38, air 162.4667, 6 active miners.
- Separate historical `pre-lake-crew-air-m22.rrs` cold Continue and F5
  do not grant purchase-return capability to the old paid station.

### Targeted fixtures and regression
`tests/expedition_building_return_test.gd` uses the actual campaign
scenario, actual initial dry flood routine and actual construction orders,
without adding bank resources or receipts. This is a targeted controlled
sim/scene fixture, not a full mission playthrough.

- Fresh capability validated for all five; M13/M15/M17/M22 each actually
  purchase a generator for 2 ore + 1 EC, round-trip its paid receipt,
  confirm the exact physical pile and no bank credit, round-trip the
  returned pile, reject duplicate return, reject wrong receipt and
  nonboolean/erased capability. Generated pre-feature configurations
  still purchase identical buildings without return receipts.
- M15 actual powered station upgraded for five extra ore; original
  receipt remains 2 ore + 1 EC and returns only those amounts.
- Every other main/training mission keeps its previous purchase-return
  capability policy, including the existing special paths.
- Regression: campaign 33/33; 111/111 archived F5 files with live M05
  Continue and delivery 4→5; HUD six window sizes × three saved densities
  (18 combinations); strict `save_test.gd` PASS, including historical
  v1/v2/v3 migration and damaged-envelope rejection. No new asset,
  music, push, exported build or raster acceptance.
