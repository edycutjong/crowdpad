# Changelog

## [1.1.1](https://github.com/edycutjong/crowdpad/compare/v1.1.0...v1.1.1) (2026-12-13)


### Bug Fixes

* **ci:** the gas-figure check skips ids inside links (the X status id in the README) ([8ec3525](https://github.com/edycutjong/crowdpad/commit/8ec35250ca462c9e5d7409e6211f884cbba06fa6))


### Documentation

* link the dev.to write-up ([1f8b914](https://github.com/edycutjong/crowdpad/commit/1f8b914e4d6b711c24be00c622fffb6ef370db07))
* link the DoraHacks BUIDL page and the launch post on X ([c771661](https://github.com/edycutjong/crowdpad/commit/c771661130c06f1dd05bb64e353d5620a970c00c))
* **readme:** launch badges for the hackathon, BUIDL, dev.to write-up and X post ([557d814](https://github.com/edycutjong/crowdpad/commit/557d814aa5edea7538def1642d0d36d6d63a6625))
* **readme:** use the animated icon ([299c46e](https://github.com/edycutjong/crowdpad/commit/299c46e71d8082df44c33d7960c811512ef768e1))

## [1.1.0](https://github.com/edycutjong/crowdpad/compare/v1.0.0...v1.1.0) (2026-12-13)


### Features

* judge page and JUDGE.md, the 30-second path on crowdpad.edycu.dev ([9d016af](https://github.com/edycutjong/crowdpad/commit/9d016afd2f5bc47cdc500f2355ebf094c0a2f1e3))
* **site-check:** a2a r07: --submit fails until README, JUDGE.md and /judge/ link the demo video ([65c8218](https://github.com/edycutjong/crowdpad/commit/65c821879db72efed89aff11d976600efb766c34))


### Bug Fixes

* **ci:** onyx-liveness reads gnoweb 400 "Invalid path" as inconclusive, not a failure ([33f41f7](https://github.com/edycutjong/crowdpad/commit/33f41f71bb3571e9553179834d64d5c1298d6bf4))
* **docs:** name the read-back file with a hyphenated date so measure.py's literal check passes (a2a r09) ([faf7f2d](https://github.com/edycutjong/crowdpad/commit/faf7f2daeabee35d0bffbc4ba61e99796b54126b))
* **liveness:** a2a r07: an RPC reply of the wrong shape is inconclusive, not a crash ([0c06d9f](https://github.com/edycutjong/crowdpad/commit/0c06d9fafb558d4be16c087f8e8666398da98ef3))
* **ops:** a2a r07: open-final.sh stops when a press does not advance the exhibit ([956cc5f](https://github.com/edycutjong/crowdpad/commit/956cc5fdaa32e78314a2c289e9631b081bea3c5b))
* **ops:** a2a r07: open-final.sh waits for the pressed frame and never re-sends a recorded press ([403a18f](https://github.com/edycutjong/crowdpad/commit/403a18fc44808079874fa86cefd08d032b87b743))
* **site:** a2a r07: the landing's WebAssembly bridge refuses keys on a stopped machine, like the realm ([a4cbb77](https://github.com/edycutjong/crowdpad/commit/a4cbb7716fd4ddc8a725faabbdbf69cf511eaa93))
* **site:** judge page links the public onyx-1 check, not the logged-in-only Deployments page; slow-page note covers gnoweb's 400 ([1a4f08c](https://github.com/edycutjong/crowdpad/commit/1a4f08c7a08bf6e5a4b45bfe39dd3c0f7b2fbebf))


### Documentation

* **deck:** footer names both sources; reprint pitch-deck.pdf (a2a r09) ([8bf5b5a](https://github.com/edycutjong/crowdpad/commit/8bf5b5a6440de885ed52c4c8791eafe2041c448c))
* gas fit is an estimate (neither floor nor ceiling, MaxCycles extrapolated); JUDGE step 2 hedged, Fork scope, live 9,772 B; preview is not a keypress (a2a r10) ([b0c0330](https://github.com/edycutjong/crowdpad/commit/b0c0330faacf41666760dd9370c03baed602c1ff))
* **gas:** call 12,218,348 the fit's intercept, not a fixed floor; Maze Walker range over all 58 onyx-1 presses (a2a r09) ([9e47d89](https://github.com/edycutjong/crowdpad/commit/9e47d89f17902933a2d65cead387f5e713c9753f))
* **judge:** first screen is a 30-second read — claim, six-link path, four receipts ([40398c1](https://github.com/edycutjong/crowdpad/commit/40398c1f13a522686c494f5105dac8dd97faabdc))
* link the public demo video (local rehearsal cut, labelled) in README, JUDGE.md and the judge page ([5a7771c](https://github.com/edycutjong/crowdpad/commit/5a7771cf1aad233bd5fe2bd4a2ebe00eeb199ff4))
* problem first, reach notes on each known defect, CXNN seeding, custom-batch gas, 15/15 read back (a2a r09) ([630f25b](https://github.com/edycutjong/crowdpad/commit/630f25b91e5831eaf0709a39c1febe51dc0edde3))
* **readme,judge:** free preview link on the first screen, Onyx timings lead the quickstart, the 30 seconds are steps 1-2 (a2a r09) ([4f9fc24](https://github.com/edycutjong/crowdpad/commit/4f9fc2485d92164c6995fc56f9584d137003e788))
* **readme:** a2a r07: FX0A waits burn no instructions, and Run does not end the wait ([49cb56c](https://github.com/edycutjong/crowdpad/commit/49cb56c8e1edd313bc9ce4f75871fbf0dad6eece))
* **readme:** a2a r07: live-path gas receipts, a fresh test log, the upload flags that fit, two new honest limits ([4c518d9](https://github.com/edycutjong/crowdpad/commit/4c518d90378e8991083a9178ee1ec4569b7fad6d))
* **readme:** a2a r07: the two-transaction check of the free preview, the admin's powers, key-map labels that survive, deployed-comment errata ([ceec6f3](https://github.com/edycutjong/crowdpad/commit/ceec6f3b62b3b8ba065a59ccf4c36cae4d98d206))
* **readme:** a2a r08: limit 6 names the forked finish that still says "I finished" ([caa240a](https://github.com/edycutjong/crowdpad/commit/caa240a6a5a4e7e46dca918c0ad628d554abd296))
* **readme:** a2a r08: limit 7 prints the corrected stress render, 2,367 M ([5260d1e](https://github.com/edycutjong/crowdpad/commit/5260d1e84f632b69577e57ac8d61785c2e81987d))
* **readme:** a2a r08: size the Upload flags from two uploads on one path, and name a fourth stale comment ([1b33229](https://github.com/edycutjong/crowdpad/commit/1b3322929a76ee78fb2bc11256a5fb5031d54417))
* **readme:** crowdpad.edycu.dev, For Judges + Release badges, Onyx transactions, demo materials ([31f2c42](https://github.com/edycutjong/crowdpad/commit/31f2c423c483e7ad78154d8e82a6b98f04e69942))
* **render-budget:** a2a r07: call the default setup heavy content, not worst-case ([1fa11d8](https://github.com/edycutjong/crowdpad/commit/1fa11d8e6168d5f53a5c32f2424d756707dd0fc3))
* reprint pitch-deck.pdf from the current deck (crowdpad.edycu.dev, judge link, Onyx wording) ([49142e5](https://github.com/edycutjong/crowdpad/commit/49142e565f3c3234990e767003f024dba90e95d5))
* **site:** a2a r07: judge page and JUDGE.md carry limits 6-7, the fresh test log and the honest video line; landing keypad honours a refused key ([cc93e0c](https://github.com/edycutjong/crowdpad/commit/cc93e0caaf9f5082210c503123c0a235cb9a3949))
* **site:** a2a r07: JUDGE.md and /judge/ quote limit 6 with the deployed-comment errata ([bdaefb4](https://github.com/edycutjong/crowdpad/commit/bdaefb498fc4d6b7329ce8069c0e705b18b21798))
* **site:** a2a r07: JUDGE.md and /judge/ quote the reworded limit 7 ([e587c04](https://github.com/edycutjong/crowdpad/commit/e587c04dca95883dbf4f011db82a401d5b9b7a97))
* **site:** a2a r08: JUDGE.md and /judge/ quote limit 6 with the forked-finish defect ([9842cc0](https://github.com/edycutjong/crowdpad/commit/9842cc054c076d81ccd235fcd334853c16b9bc92))
* **site:** a2a r08: JUDGE.md and /judge/ quote limit 6 with the fourth stale comment ([939a502](https://github.com/edycutjong/crowdpad/commit/939a502b05b5c8912d8b3cea78fb51f2e4e3ec2b))
* **site:** deck and landing show the onyx-1 receipt and gnoweb capture (a2a r09) ([8662ea6](https://github.com/edycutjong/crowdpad/commit/8662ea6954133d654eb2119a90c0f7041ce55510))
* **site:** link the public demo video from the landing and the deck ([13044b5](https://github.com/edycutjong/crowdpad/commit/13044b5652dc928c2c5f3496eb3b5efddd0fd6a0))
* **sitewasm:** a2a r07: say that restore() has no afterglow (a snapshot does not hold the realm's Prev) ([e7d0cbb](https://github.com/edycutjong/crowdpad/commit/e7d0cbb974b89c2badfc33833c022c29a0cca7af))
