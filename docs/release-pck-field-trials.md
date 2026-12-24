# Production-only package: real campaign menu to finale

Verified milestone v332 Windows-target PCK: `5add751e0259a8ce81fda792321c88f98f78e221838b2b58963d29169dae5669`, 38/38 separate menu/field/cold checks, 94 screen captures. No tests or tools included in the exported game; operators ran outside the packed resources. Fresh XDG user profile, no injected completions. A second cold process verified all 25 expeditions and 8 lessons and opened the prior T08 through the ordinary Continue button. 24 pre-existing, individual save files were checked unchanged at the final reopening (not every mission creates one). Linux windowed Godot 4.8 X11 software GL; no Windows timing claim. This verified route uses known inputs, not an uninstructed human.

Reproduce with tools/pack_qa/run.py --pack your-export.pck --scope all --output new-results-directory on a disposable Linux X11 display. A new temporary profile is created automatically. The following rows are the plain manifest of actually performed stages and resulting count of distinct completion marks, not a fictional timeline:

| Step | Earned after | Checks passed |
| --- | ---: | --- |
| fresh | 0 | yes |
| start-a | 0 | yes |
| start-b | 1 | yes |
| start-c | 2 | yes |
| start-d | 3 | yes |
| start-e | 4 | yes |
| start-f | 4 | yes |
| m03 | 5 | yes |
| m04 | 6 | yes |
| m05 | 7 | yes |
| m06 | 8 | yes |
| m07 | 9 | yes |
| m08 | 10 | yes |
| m09 | 11 | yes |
| m10 | 12 | yes |
| m11 | 13 | yes |
| m12 | 14 | yes |
| m13 | 15 | yes |
| m14 | 16 | yes |
| m15 | 17 | yes |
| m16 | 18 | yes |
| m17 | 19 | yes |
| m18 | 20 | yes |
| m19 | 21 | yes |
| m20 | 22 | yes |
| m21 | 23 | yes |
| m22 | 24 | yes |
| m23 | 25 | yes |
| m24 | 26 | yes |
| m25 | 27 | yes |
| campaign-cold | 27 | yes |
| t03 | 28 | yes |
| t04 | 29 | yes |
| t05 | 30 | yes |
| t06 | 31 | yes |
| t07 | 32 | yes |
| t08 | 33 | yes |
| all-cold | 33 | yes |
