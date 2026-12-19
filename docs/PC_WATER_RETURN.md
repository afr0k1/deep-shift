# Water vehicle return (Windows reference and reconstruction)

References checked before implementation:

* LEGO Rock Raiders PC instruction manual, printed pp. 35 and 37 (vehicle menus):
  https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=37
  The vehicle return action sends it to the LMS Explorer, leaves the driver in the
  mine, and deposits the crystals powering it and carried minerals on the ground.
* RRU Windows Docks description: https://kb.rockraidersunited.com/Docks
  Aircraft and land vehicles are distinct; aquatic return requires mooring at Docks.
* Original Windows screenshot: https://kb.rockraidersunited.com/File:Docks_and_Rapid_Rider.png
  Inspected actual image. The craft connects to the quay at its water-facing end.

Reconstruction: an idle paid Rapid Rider (2 EC) or Cargo Carrier (4 EC) may
return via a powered completed dock at the exact designated wet berth (compact
legacy docks use adjacent unclaimed wet cells). The sailor stays in the mine;
the paid crystals appear on a dry reachable tile near the dock, without direct
inventory credit. A second return cannot duplicate them. Collection raises stock,
not the mined-crystal counter. A moored paid Rapid Rider can return from its
own sailor's selection while the sailor is at the quay or its front path.
The return uses the actual departure sound and effect.

To avoid deleting a passenger or cargo, the reconstruction requires unloading
the boat first. The exact retail handling of loaded aquatic vehicles and
the release location/timing of crystals are not established. The return also
requires clear dry access and no existing pile on the refund tile. The authentic
retail tutorial/free/recovered/legacy vessel cost receipt is not inferred:
the current implementation does not offer a paid return for those vessels.
Old saves remain playable; new paid commissions carry a validated optional
receipt (save schema 40 while present, with existing footprint fields retained).
After the return only the existing physical-refund record remains.
