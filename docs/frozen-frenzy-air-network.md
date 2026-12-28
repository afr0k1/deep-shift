# Frozen Frenzy: optional air network

> Исторический маршрут до №151. В новых M09 [нулевой запас отключает сеть; новый маршрут подготовки, восстановления и конвоя](frozen-frenzy-power-reserve.md). Подлинные прежние F5 сохраняют исторические правила.

The [1999 Windows manual, Support Station, p60](https://brickshelf.com/gallery/AlphaPrime/RockRaiders/rock_raiders_pc_manual.pdf#page=60) identifies air cleaning and capacity for ten Rock Raiders per station. In [Kwingster's first-hand Windows walkthrough, section 9](https://gamefaqs.gamespot.com/pc/197777-lego-rock-raiders/faqs/63181), the player builds a Power Station and then Support Station on Frozen Frenzy. These sources justify the optional strategy. The small authored map, compact construction price, starting reserve, production rate and deadline are not claimed as retail measurements.

## Fresh M09 only

The normal three starting miners still use one of the original 100 reserve units per simulation second. The generator and life-support station use existing physical construction deliveries, not immediate placement. Each compact building still costs 2 ore and 1 crystal. Road, fence and other construction rules were intentionally not changed. Once powered, a station supports ten, so the existing crew-based rule refills at (10–3)/3 until capacity. The player can still win without a station. A new briefing notes this choice, not a new mandatory objective.

## Measured from the menu in Godot 4.8 headless

* Previous source: a real powered compact station merely held the current oxygen level. F5 there; the revised executable's genuine cold Continue preserves the exact old hold. Old saves are not given a crew reference or staged construction.
* Without any construction, both versions failed at exactly 3000 fixed ticks, equivalent to 125 seconds of ordinary 1× frontend time. No adjustment of air deadlines or cave-in clocks.
* New source: an attempted connected support site before generation was refused without payment. After letting the reserve drain below 92, the powered generator completed by 21.50 s. The first actual support shipment was saved at 29.73 s with 76.23 reserve, 1 ore and 0 crystals remaining. Six malformed optional records (missing reference, wrong type, zero, different crew count, wrong capacity or staging) were rejected.
* In a new process the remaining construction completed after 9.40 s. A powered station showed +2.3 in the HUD; turning it off changed it to −1.0 and air fell. Turning it back on restored exactly 100 and stopped further gain. This was not a victory. A second cold Continue, two real breakthroughs and an actual worker reaching the abandoned Tunnel Transport completed the existing objective; discovery alone did not win. The cold final route took 60.27 s at 1×.
* The established instant road and ice-footstep route still passed, as did 33/33 campaign scenarios, 48 archived saves and 18 HUD size/density combinations. No desktop frame or audio acceptance claimed.

Reproduction: tests/m09_life_support_frontend_test.gd on a real unlocked profile, separated processes -- prepare, finish, win; separate -- loss for the untouched countdown. Baseline -- old and current -- old-read use a real old slot. The M05/M09 physical-hammer experiment remains separate and disabled.
