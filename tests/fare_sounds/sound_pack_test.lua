-- Sound packs (Settings > Sound > Sound pack): Wuber's own files, in place of the ones in W.SOUND, for a player who
-- wants a different feel. Game (the default) changes nothing. tools/sound-packs writes the files, computed from
-- formulas: no samples, no recordings.
local T = ...
local test, eq, ok, H = T.test, T.eq, T.ok, T.H
local OWN = "Interface\\AddOns\\Wuber\\Media\\sound\\"

-- the files W.SOUND names (Core/Runtime.lua): a pack has one for each, under its own folder
local FILES = { "ride_request", "driver_yes", "summon_ready", "paid", "tap", "food_on_way", "food_arrived",
	"baller_mode", "wuber_hour", "chat_lead", "payment_ready", "milestone" }

local function heard(c, file, n)
	local count = 0
	for i = (n or 0) + 1, #c.sounds do if c.sounds[i] == file then count = count + 1 end end
	return count
end
local function done(w)
	eq(#w.errors, 0, "Lua errors (" .. table.concat(w.errors, "; ") .. ")")
	T.clean(w)
end
local function rider()
	local w = T.newWorld()
	local c = T.rider(w, T.TESTCHAR)
	w:advance(31)
	return w, c, c.W
end

test("sound packs: calm, varied and fantasy each have the twelve files, each an Ogg Vorbis file", function()
	for _, pack in ipairs({ "calm", "varied", "fantasy" }) do
		for _, name in ipairs(FILES) do
			local path = H.root .. "/Wuber/Media/sound/" .. pack .. "/" .. name .. ".ogg"
			local f = io.open(path, "rb")
			ok(f ~= nil, pack .. "/" .. name .. ".ogg is there")
			if f then
				local all = f:read("*a")
				f:close()
				eq(all:sub(1, 4), "OggS", pack .. "/" .. name .. " begins like an Ogg file")
				ok(all:sub(1, 200):find("vorbis", 1, true), pack .. "/" .. name .. " is Vorbis")
			end
		end
	end
end)

test("sound packs: Game (the default) plays the usual file, unchanged", function()
	local w, c, W = rider()
	W.db.soundPack = "game"
	local n = #c.sounds
	W.Sound("coin")
	eq(heard(c, OWN .. "paid.ogg", n), 1, "the usual file")
	done(w)
end)

test("sound packs: a chosen pack plays its own file for the same moment, not the game's", function()
	local w, c, W = rider()
	for _, pack in ipairs({ "calm", "varied", "fantasy" }) do
		W.db.soundPack = pack
		local n = #c.sounds
		W.Sound("ready")
		eq(heard(c, OWN .. pack .. "\\summon_ready.ogg", n), 1, pack .. ": its own file")
		eq(heard(c, OWN .. "summon_ready.ogg", n), 0, pack .. ": not the usual one")
	end
	done(w)
end)

test("sound packs: a pack file the game refuses (not yet restarted) falls back to the usual file, then further", function()
	local w, c, W = rider()
	W.db.soundPack = "calm"
	-- the pack's file is missing until the restart the new files need: the game cannot play it
	c.noSound = { [OWN .. "calm\\ride_request.ogg"] = true }
	local n = #c.sounds
	W.Sound("request")
	eq(heard(c, OWN .. "ride_request.ogg", n), 1, "falls back to the usual file")
	eq(#c.sounds, n + 2, "the refused pack try, then the usual file")
	-- neither file plays: falls back the same way Game alone does (tests/fare_sounds/own_sounds_test.lua)
	c.noSound = { [OWN .. "calm\\ride_request.ogg"] = true, [OWN .. "ride_request.ogg"] = true }
	n = #c.sounds
	W.Sound("request")
	local old = (W.SOUND_ELSE.request or {})[1]
	eq(c.sounds[n + 3], old, "falls back again, to the game's own sound")
	eq(#c.sounds, n + 3, "the two refused tries, then that one")
	done(w)
end)

test("sound packs: a SoundKit number (open, invite, the fare ladder) is always the game's: no pack touches it", function()
	local w, c, W = rider()
	for _, pack in ipairs({ "game", "calm", "varied", "fantasy" }) do
		W.db.soundPack = pack
		for _, which in ipairs({ "open", "close", "ping", "found", "alert", "invite", "fare1", "fare8" }) do
			local n = #c.sounds
			W.Sound(which)
			eq(c.sounds[n + 1], W.SOUND[which], pack .. ": " .. which .. " is the game's own number")
		end
	end
	done(w)
end)

test("sound packs: W.SOUND_PACKS names exactly calm, varied and fantasy; an unknown value plays Game", function()
	local w, c, W = rider()
	eq(W.SOUND_PACKS.calm, true) eq(W.SOUND_PACKS.varied, true) eq(W.SOUND_PACKS.fantasy, true)
	ok(W.SOUND_PACKS.game == nil, "\"game\" is not a pack: it is the absence of one")
	W.db.soundPack = "no-such-pack"
	local n = #c.sounds
	W.Sound("coin")
	eq(heard(c, OWN .. "paid.ogg", n), 1, "an unknown value is treated as Game")
	done(w)
end)

test("sound packs: picking a pack in Settings saves it and plays a sample; picking Game plays none", function()
	local w, c, W = rider()
	local Rows, UI = W.Mod("UI.Settings.Rows"), W.UI
	for _, pack in ipairs({ "calm", "varied", "fantasy" }) do
		W.db.soundPack = "game"
		local n = #c.sounds
		ok(UI.Act(Rows, "set", { id = "soundPack", value = pack }) ~= false, pack)
		eq(W.db.soundPack, pack, "saved")
		eq(#c.sounds, n + 1, pack .. ": one sample")
		eq(c.sounds[n + 1], OWN .. pack .. "\\paid.ogg", pack .. ": the pack's own payment sound")
	end
	local n = #c.sounds
	ok(UI.Act(Rows, "set", { id = "soundPack", value = "game" }) ~= false, "game")
	eq(W.db.soundPack, "game", "saved")
	eq(#c.sounds, n, "Game: no sample, it is heard everywhere already")
	done(w)
end)
