-- Module: Features.RidingSOS.Feature
-- Purpose: declares the unfinished Riding SOS feature (docs/FEATURES.md); its code is in SOS.lua.
-- API: (none)
-- Internals: (none)
-- Uses: (none)
-- Later: (none)
-- Events: (none)
-- Standalone: no
-- Test: Wuber/Features/RidingSOS/tests/riding_sos_test.lua
-- From: new in Wuber 4.2.0
--
local _, W = ...
local Mod = W.Module("Features.RidingSOS.Feature", {})

W.Feature({
	id = "ridingsos",
	folder = "RidingSOS",
	about = "A floating button to review and confirm the cheapest ready summon heard within a fare limit.",
	unfinished = true,
	files = { "SOS" },
	saved = { "ridingSOSEnabled", "ridingSOSIcon", "ridingSOSFare", "ridingSOSPosition" },
})
