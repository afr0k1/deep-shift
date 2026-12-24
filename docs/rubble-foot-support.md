# Visible footing on exposed rubble

In the original Windows [Ice Spy, 05:24–05:25](https://www.twitch.tv/videos/893224874?t=0h5m24s), a worker remains readable at the edge of a pale debris patch near a wall. It is not possible to measure the original boot sole height from that video. In Deep Shift M09 the actual three-layer ice heap under the actor at (7,13) is 0.3854 tile units high at the centre, but the actor previously rendered at zero.

Spanning the whole tile at its maximum height would cause hovering and step changes at borders. Instead the renderer builds an 11×11 height grid lazily for each unique pile mesh touched by a pedestrian, using the visible debris triangles and zero at the tile bounds. Bilinear sampling gives a continuous rise into and over the pile. No per-frame raycasts or pathfinding changes. This is a root support approximation, not per-leg inverse kinematics; it will not follow every small stone under each toe. Vehicles, stowed units, construction sites, structure decks and roads keep their previous placement.

The M09 regression uses a real collapse and a movement order. An independent ray test reads the mesh; the character and the centre crest agree within 0.025 units. It then goes through native Save/Continue and walks back to bare ground. Existing footstep cadence and road/store rules are exercised separately in the frost footfall tests.
