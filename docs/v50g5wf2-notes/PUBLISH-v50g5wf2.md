# Night keeper walk-home fix: published to TEST as v50g5wf2 (task 81968a42)

Site: https://open-world-mustafa-test-offline.sites.tab.bot/ (TEST only; main site not touched; nothing merged, pushed or messaged to Mustafa by this lane)

Served md5s after publish (checked by curl on the live URL):
- part-000 55f63ac7b41430a5bbe4aa6e74377654 (unchanged)
- part-001 e5d2c4abb25f96b6a3cccc9056949340 (870270 bytes; was 9124a1ac)
- part-002 32f553ab9b5adb059147e091fe05e9a0 (unchanged)
- index.html, sw.js, sw0.js, keep-manifest.json: served bytes equal the staged files (e2a65569, a1561375, 2edf1650, ae24fd61)

Browser runs on the live URL (SwiftShader, 4x CPU, 844x390, very-low, player at 34,-567, clock 22:30, 150 s after play):
- default (fix on): console errors 0, page errors 0. Play reached at 100 s.
  Rami 153 -> 1.3 m (asleep, arrived about 149 s into the window); Nader 130 -> 1.1 m (asleep, about 96 s); Salim 113 -> 1.2 m (asleep, about 124 s); Faris 202 -> 1.2 m (asleep, about 128 s); Hani stays at 118 m.
- ?keeperwalk=0 (kill switch): loads and reaches play, console errors 0, page errors 0. Rami stops at 37.7 m (80 m far-freeze), Nader stops at 60 m, Faris never moves (205 m, path 0), Salim reaches home at about 128 s; Hani stays at 118 m.

Not verified: the clock 23:00 and the dawn/dusk windows; the 300-400 s tail for the fix on live; day behaviour on live; frame time on a phone; village keepers; whether keepers' sleep state is what Mustafa expects in play.
Rollback: see PUBLISH-ROLLBACK in the task work dir (sw0.js + keep-manifest.json re-upload from the v50g5wf1 shell copy, then close), same publisher as the faris publish.
