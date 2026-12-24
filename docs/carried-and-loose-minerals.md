# v307: from loose mineral to hand-carried cargo

Retail references (viewed before implementation):
- [Driller Night!, 1:27–1:32](https://www.twitch.tv/videos/882754321?t=0h1m27s): two separate miners approach the store carrying legible green crystals in front of their bodies. We use reflected colour on the glove materials for clarity; this is our interpretation, not a reconstruction of a retail dynamic light.
- [Water Lot of Fun, 2:14–2:15](https://www.twitch.tv/videos/886824135?t=0h2m14s): two loose green specimens keep their places against the rubble while a nearby miner moves. This clip does not show one of that pair being picked up. No video or game assets have been included.

Previously the layout RNG advanced across both resource types, with a second layout for pure piles. Taking one ore could move, rotate and resize every remaining crystal in the same pile. The fixed, seeded positions and per-slot geometry now survive both quantity and composition changes. The previous visual is hidden before deferred destruction to prevent one frame of duplicate stock. Capped piles are still deliberately not one-to-one above the visual cap.

On foot, only the miner holding a charged crystal has a subtle green glove reflection. The existing specimen still follows both hand grips. No new mesh, light, fog reveal, resource, timing or save field. Ore, other miners and the cave are not illuminated by this detail.

Reproduce: open Driller Night!, breach (4,4), excavate the crystal seam at (4,7) and watch the worker carry it home. Verification includes real M01 and M02 gameplay plus all eleven pile seeds. The older mineral_art_test independently fails its wall-triangle limit with the unchanged v306 cavern mesh; that pre-existing wall issue is separate from the verified loose-mineral limits.
