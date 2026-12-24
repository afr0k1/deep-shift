# Separate purchase and Get Driver for Small Digger

PC manual p35 confirms Get Driver as separate assignment/training and vehicle return leaving crystals; page 68 specifies that Small Digger can work all non-solid rock, requires a driver and a prerequisite Tool Store, Teleport Pad I, Power Station I and Support Station, and costs one energy crystal.
- https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=35
- https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=68

Extended the existing separate delivery mechanism (Hover Scout, Truck) to Small Digger. In existing parking-enabled scenarios, the "Пустой Small Digger" toolbar option requires powered pad, generator and support station. The authentic independent path costs one crystal with no ore. Earlier combined order, price and tutorial paths remain untouched for compatibility. The new independently purchased Digger persists its receipt and strict driver qualification through boarding, save/restore, dismount and reassignment. No alteration to drilling time or terrain/oxygen balance. The return is a real one-crystal pile, not immediate warehouse credit.

Godot 4.8 headless screen input test in actual M24:
- Normal build from warehouse stock; dark support rejects purchase without spending. On repower, 2 → 1 crystal, 25 ore unchanged, nine foot workers unchanged; paid driverless chassis at (1,7) with arrival scene object. Cold Continue retains unoccupied chassis.
- In the next process, dark support blocks driver training, request cancellation and reissue work; Save and cold Continue retain waiting job. Restoring power starts the normal physical course and one trained driver mounts the same paid hull in 3.8 test seconds.
- Drive through (5,5) and (8,5) with normal screen clicks, reveal hard rock (10,6), order it and observe the qualified Digger begin the actual cut. F5 at 15.023% progress. Fourth cold process preserves progress and resumes to actual wall opening at elapsed active mission time 154.47 seconds without accelerating the existing tempo. Park at dry face and reboard same vehicle without duplicate/debit.
- Altered two-crystal independent Digger receipt and unlicensed mounted record are rejected by slot validation.
- Separate cold return branch verifies that the one crystal remains on the ground until physically delivered, 1 → 2 stock in 6.933 test seconds.
- Regression: 33/33 campaign scenarios, 48 archived saves with M05 Continue 4→5, old M24 digger scanner/parking/return and active drill fixture, old M12 Scout parking/return all passed.

No new audio assets, soundtrack, graphics claims, Windows execution or build/push. Original timing is not proved exact; this change preserves the previously established tempo.
