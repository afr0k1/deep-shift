# The Path to Power: eastern breach

Reference: the 1999 Windows game, [2:14 in the actual recording](https://www.twitch.tv/videos/868960299?t=0h2m14s). The moment around 2:15–2:17 shows large fragments leaving the face, short local powder bursts and remaining rubble. It does not establish exact forces, timing, layer counts, or an audio match. No original audio or geometry was imported.

Reproduce: open The Path to Power, select Dig, mark the loose eastern wall and wait for the miner. The reserve becomes accessible after the break. The rubble layer slows carriers but never gates access; another Dig order clears it. Pausing freezes the moving fragments. Continuing a saved game does not duplicate the effect or rubble.

Run tests with Godot 4.8 after importing the project:
- `godot --headless --path . --script res://tests/m02_grounded_collapse_frontend_test.gd` covers the real main scene, projected mouse input, physical rubble, visible breakup, and saves before/after. Use a graphical display and append `-- /tmp/breach.png` to capture a gameplay frame.
- `tests/m02_living_loop_frontend_test.gd` covers the subsequent hauling, reserve economy, three parallel builders, victory and saved construction.
- `tests/staged_seam_frontend_test.gd` covers individual ore yields without duplicate generic dig cues, across a stop/continue cycle in Oresome.
- `tests/campaign_playthrough.gd` checks all 25 story and 8 training objectives in simulation, not manual Windows coverage.
