# v309: material-by-material hauling

Original Windows footage: [Oresome, 6:20–6:26](https://www.twitch.tv/videos/909082649?t=0h6m20s) shows two small trucks, the yellow-helmeted driver in front and identifiable green cargo in an open, grey bed. The [Hot Stuff hover label at 9:28](https://www.twitch.tv/videos/922355134?t=0h9m28s) independently identifies the model as Kleiner Transporter. Neither reference proves the exact loading sound or tip duration. No original sound or artwork was copied.

The existing simulation distinguishes three standard slots and six upgraded slots. Stock vehicles previously drew one legacy lump per kind, so the second piece of ore could vanish visually. Each actual unit now occupies a distinct spot inside the same articulated tipper as the six-unit kit. Already-accepted cargo stays visible until the tipper opens, not after. Cargo illustrations are not a second inventory.

Accepting a real item into the truck replaces the bare-handed pickup sound with one newly authored, material-specific contact on metal. The separate tip mechanism, material release and store return behave as before; no speculative retail pickup animation or timer was added. The sounds have quiet attacks (dry peaks ~0.128 ore / 0.122 crystal, never clipped); rendering in the real T04 route was metered at approximately 0.0293 and 0.0265 respectively in our setup.

Real T04 orders collect ore → crystal → ore, save and reopen the same two visible pieces in transit, add the third, tip once at the depot and empty all slots. The functional test verifies every pictured type, three distinct locations, actual pickup signals, stable saved quantities and no stale or double inventory. The upgraded M24 six-unit tip/continue tests remain separate.
