# Physical depleted crystal stock at Tool Store

Reference: English PC manual printed p.15, when energy is depleted crystals return to the Tool Store and become purple, https://brickshelf.com/gallery/AlphaPrime/RockRaiders/rock_raiders_pc_manual.pdf. The cabinet tray is a new presentation choice on Deep Shift's existing Tool Store model, not an asserted copy of the exact retail building geometry.

The existing five-column purple crystal mesh and material (also used by physical recharge cargo) now appear in a compact mounted six-socket tray on the Tool Store's existing right-side machinery. It shows a bounded physical sample of the depleted stock; the HUD remains the exact inventory when there are more than six. The tray is attached to the building and has no collisions, no pick-up or pathfinding entry, and no new terrain resource. It disappears when the last unit is reserved for recharge, when the depot is hidden, or when the mission changes. Repeated renders preserve the same mesh nodes and only update visibility when the stock count changes. No sound or map changes.

## Verification

- Real M24 cold Continue with six exhausted crystals: six actual visible 3D meshes, reuse original project purple material, nonintersecting bounding boxes, seated at y=.623. Existing imported GLB cabinet measured at sampled vertical rays, highest .5841, tray underside .604. Nine ordinary Q-orbit projections tested against the actual Tool Store mesh, all nine clear of depot occlusion. This is projection/geometry evidence only, not a raster image or general terrain-occlusion claim.
- Real M16: one depleted crystal from paid laser shown in a single socket, next socket hidden. Clicking the physical seam's recharge action removes the stock sample, then the carrying worker visibly holds the existing purple mesh; cold Continue with in-transit cargo restores no stale tray. Actual charged delivery completes 1→2, depleted zero. No new resource injected.
- Separate non-saved scene diagnostic: hide depot, no stale stock display; reveal and test eight units in fixture, six sockets remain visually bounded while HUD count is exactly eight.
- Real Godot headless scene state and original imported GLB geometry. No native Windows or raster output verified.

- Regression: 33/33 internal mission scenarios; 48/48 archived saves; 36 vehicle rail cases, 18 responsive HUD cases, 12 M24 depleted HUD cases and 12 old service desk cases; laser practice and automatic recharge fixture pass.
