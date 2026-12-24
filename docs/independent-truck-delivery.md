# Separate purchase and Get Driver for Small Transport Truck

Original Windows PC manual p35 confirms Get Driver as a separate task, including training if necessary, and returning a machine leaves its crystals. Page 69 confirms Small Transport Truck requires a trained Driver and two power crystals.
- https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=35
- https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=69

The already verified independent Hover Scout path is now shared with the truck. The separate "Пустой самосвал" tool is offered where parking and collecting piles are available, subject to mission tool restrictions. A powered ordinary Teleport Pad and Support Station, dry known free arrival tile and two crystals are required; the truck arrives without a worker. Assignment, qualified driver selection, powered course and waiting/cancel/requeue share the Scout implementation. A newly ordered truck retains its strict license requirement through boarding, dismount, and save restoration, while older paid trucks and the combined purchase are unchanged. Returning the empty independently ordered truck puts its two paid crystals on the ground until physically delivered. Other vehicle kinds are unchanged.

Actual Godot 4.8 headless screen input test, M24 Hot Stuff:
- From campaign menu, build standard powered generator, support station and teleport pad (no manufactured resources). Dark station rejects purchase without spending. Power on, purchase with ordinary toolbar: crystals 2 → 0, nine workers remain foot, truck on (1,7) with existing arrival scene node and no driver. Repeat order cannot duplicate.
- Cold Continue restores same unloaded parked truck with no replay of arrival. Get Driver with power off, no driver training; cancel/requeue and F5. Next process Continue restores waiting request; powering station causes real course and subsequent boarding at 3.8 simulated seconds. No second charge.
- Enable the real auto-collection control; new truck loads three separate ore units from existing starting piles and unloads all three at warehouse. Save mounted receipt/license; cold Continue restores it. Normal camera rotation and click select truck, drive to dry parking, dismount and board again; no duplicate or charge.
- Separate cold branch returns empty truck: balance unchanged until two crystals reach the warehouse in 7.333 simulated seconds (0 → 2). Receipt lifetime is checked independently of old saves.
- Tests use actual UI input, renderer scene objects and live sim; not a new screenshot or native Windows run. No new audio assets or timings.

Reproduce: tests/m24_empty_truck.gd with isolated XDG_DATA_HOME and commands -- write dark, -- board dark, -- finish dark, -- mounted, on four cold invocations. Separate profile -- write then -- return. QA pre-unlocks M24 only. Old route tests remain unchanged.
