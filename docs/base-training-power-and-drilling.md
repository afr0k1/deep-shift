# Base training T06–T08: playable routes

Launch the game, choose Training, open the relevant standard lesson and press Start. The optional target practice variants are outside this audit.

* T06: construct the power path and plant, save while the crew is still supplying the foundation, resume, and power the life-support station before air expires. Guidance distinguishes incomplete deliveries from an inactive or operating building.
* T07: drill the first face manually. Mount and dismount the Small Digger, Granite Grinder and Chrome Crusher in sequence; save mid-contact in the Grinder, resume, park and physically deliver the crystal. The instruction distinguishes a queued drilling order from actual contact.
* T08: try placing the fence before supplying power; the premature order is rejected. Connect road, plant and fence. An energized fence alone is insufficient: save and resume while the creature is approaching, then observe an actual retreat and the win.

The test tests/t06_t08_standard_lesson_routes.gd drives the title menu, buttons, world picks and ordinary input. It observes game state to choose clicks and assert results; this is not a blind human playtest. Simulation frames advance on a controlled clock, so reported seconds are not render benchmarks. Linux OpenGL compatibility rendering, dummy audio. No native Windows or audio-fidelity claim.

Video reference: Ringtail original Windows longplay https://youtu.be/2jQ93-cdJeY at 32:16, 44:18 and 47:53. Sampled storyboard images establish visible work areas, road/building layout and the presence of vehicles, not exact retail trigger scripts, dialogue text or sound.
