-- Spanish clients (esES and esMX): towns and dungeons are shown by the name the game itself has for them, as cities and zones are, and
-- the names may be typed without their accents ("bahia del botin"). What is saved and sent stays the English name.
local T = ...
local test, eq, ok = T.test, T.eq, T.ok

-- a name without the accents of Spanish
local PLAIN = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
	["Á"] = "A", ["É"] = "E", ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U", ["Ñ"] = "N" }
local function plain(name, max) return (name:gsub("\195[\128-\191]", PLAIN, max)) end

local function client(locale, saved, o)
	local w = T.newWorld()
	w:setLocale(locale)
	local opts = { spot = "Orgrimmar", class = "WARLOCK", money = 100000, locale = locale, saved = saved and { Wuber = saved } or nil }
	for k, v in pairs(o or {}) do opts[k] = v end
	local c = w:addClient("Lockale", opts)
	T.settle(w)
	return c.W, w, c
end

-- { English, esES, esMX }: towns by their area, dungeons by their inside; the last two are not the same in Spain and in Latin America
local SHOWN = {
	{ "Booty Bay", "Bahía del Botín", "Bahía del Botín" }, { "Ratchet", "Trinquete", "Trinquete" },
	{ "Crossroads", "El Cruce", "El Cruce" }, { "The Deadmines", "Las Minas de la Muerte", "Las Minas de la Muerte" },
	{ "Undercity", "Entrañas", "Entrañas" }, { "Ashenvale", "Vallefresno", "Vallefresno" },
	{ "Farholde Keep", "Castillo de Farholde", "Fortaleza de Farholde" },
}

test("spanish places: towns and dungeons are shown by the game's own name, in the Spanish of each client", function()
	for i, loc in ipairs({ "esES", "esMX" }) do
		local W, w = client(loc)
		for _, s in ipairs(SHOWN) do eq(W.PlaceLabel(s[1]), s[1 + i], loc .. ": " .. s[1]) end
		local taken = {}
		for _, p in ipairs(W.PLACES) do
			local label = W.PlaceLabel(p.name)
			ok(not taken[label], loc .. ": " .. label .. " is shown for " .. p.name .. " and " .. tostring(taken[label]))
			taken[label] = p.name
			eq(W.ExactPlace(label), p, loc .. ": the name shown is read as the same place: " .. label)
		end
		eq(W.PlaceLabel("My guild hall"), "My guild hall", loc .. ": any other text as it is")
		eq(W.PlaceLabel(nil), nil, loc .. ": nil stays nil")
		T.clean(w)
	end
end)

test("spanish places: Show Wuber in English, an English game and another language keep the names they had", function()
	local W, w = client("esES", { showEnglish = true })
	eq(W.PlaceLabel("Booty Bay"), "Booty Bay", "a town")
	eq(W.PlaceLabel("Ashenvale"), "Ashenvale", "a zone")
	T.clean(w)
	for _, loc in ipairs({ "enUS", "deDE" }) do
		W, w = client(loc)
		eq(W.PlaceLabel("Booty Bay"), "Booty Bay", loc)
		T.clean(w)
	end
end)

test("spanish places: a game that does not answer leaves the English name", function()
	local W, w, c = client("esES", nil, { rewrite = function(_, path, src)
		return path:find("Core/Places.lua", 1, true) and src:gsub("CM%.GetAreaInfo", "nil") or src
	end })
	eq(W.PlaceLabel("Booty Bay"), "Booty Bay", "no name for the area")
	eq(#w.errors, 0, table.concat(w.errors, "; "))
	T.clean(w)
end)

test("spanish places: a place with several insides keeps its own name in a game that names only the one you are in", function()
	local W, w = client("esES", nil, { prepare = function(env)
		-- stub: a game that answers "here" to every instance number, asked from inside one wing of Blackrock Mountain (409)
		env.GetRealZoneText = function() return "Núcleo de Magma" end
		env.GetInstanceInfo = function() return "Núcleo de Magma", "raid", 1, "", 40, 0, false, 409 end
	end })
	eq(W.PlaceLabel("Blackrock Mountain"), "Montaña Roca Negra", "the mountain, not the wing")
	T.clean(w)
end)

test("spanish places: every name is found with all, some or none of its accents and capitals", function()
	for _, loc in ipairs({ "esES", "esMX" }) do
		local W, w = client(loc)
		local accents = 0
		for _, p in ipairs(W.PLACES) do
			local name = W.PlaceLabel(p.name)
			local bare = plain(name)
			ok(not bare:find("[\128-\255]"), loc .. ": a letter that is not folded in " .. bare)
			if bare ~= name then accents = accents + 1 end
			-- (some: the first accent gone, the others kept)
			local some = plain(name, 1)
			for _, text in ipairs({ name, bare, bare:upper(), some }) do
				eq(W.FindPlace(text), p, loc .. ": looked up, " .. text)
				if W.PlaceUsable(p) then
					eq(W.PlaceFromWords(text, true), p, loc .. ": Where to?, " .. text)
					eq(W.SearchPlaces(text, 3)[1], p, loc .. ": the driver's search, " .. text)
				end
			end
		end
		ok(accents > 15, loc .. ": names with accents were among them: " .. accents)
		eq((W.SearchPlaces("botin", 3)[1] or {}).name, "Booty Bay", loc .. ": a part of a name")
		eq((W.PlaceFromWords("bahia", true) or {}).name, "Booty Bay", loc .. ": its first letters")
		eq((W.PlaceFromWords("llevame a bahia del botin") or {}).name, "Booty Bay", loc .. ": in a line")
		eq((W.PlaceFromWords("booty bay", true) or {}).name, "Booty Bay", loc .. ": the English name is still read")
		T.clean(w)
	end
end)

test("spanish places: /wuber drive answers with the Spanish name, and the advert it writes is asked for with the English one", function()
	local W, w, c = client("esES")
	local function said(text)
		for _, l in ipairs(c.chatLines) do if l:find(text, 1, true) then return true end end
		return false
	end
	W.SlashCommand("drive dest Booty Bay")
	ok(said("Bahía del Botín"), "the answer names it in Spanish")
	ok(not said("Booty Bay"), "and not in English")
	local sent
	-- stub: the real one returns the advert line, or nil and why; only the place it is asked for matters here
	W.AdvertPlan = function(place) sent = place return nil, "none" end
	W.SlashCommand("drive ad")
	eq(sent, "Booty Bay", "what other players read")
	T.clean(w)
end)

if T.HAVE_UI then
	test("spanish places: the month's slides name the places in Spanish", function()
		local W, w = client("esMX")
		local words = {}
		for _, s in ipairs(W.Mod("UI.Rider.Wrapped").Slides({ rides = 4, places = 2, topPlace = "Booty Bay", longestHop = { from = "Ratchet", to = "Crossroads" },
			newPlaces = { "The Deadmines", "Undercity" } })) do words[#words + 1] = table.concat(s.lines, " / ") end
		words = table.concat(words, " / ")
		for _, name in ipairs({ "Bahía del Botín", "Trinquete", "El Cruce", "Las Minas de la Muerte, Entrañas" }) do ok(words:find(name, 1, true), name .. " in: " .. words) end
		T.clean(w)
	end)

	test("spanish places: a rider types bahia del botin, finds the driver who plays in English, and reads the place in Spanish", function()
		for _, loc in ipairs({ "esES", "esMX" }) do
			local w = T.newWorld()
			local d = T.driver(w, nil, { spot = "Booty Bay" })
			w:setLocale(loc) -- (for the clients that come after it)
			local c = w:addClient("Lockale", { spot = "Orgrimmar", class = "MAGE", money = 100000, locale = loc })
			T.settle(w)
			T.goOnline(d, { price = 5000 })
			c.W.UI.Toggle(true)
			w:advance(3)
			c.W.UI.Show("home")
			w:advance(3)
			local edit = c.W.Mod("UI.Kit").ui.screens.home.search.edit
			for _, text in ipairs({ "bahia del botin", "Bahía del Botín", "Bahia del Botín", "BAHIA" }) do
				c:type(edit, text, false)
				w:advance(1)
				ok(#c:findText("Anita", false, true) > 0, loc .. ": the driver is listed for " .. text)
				ok(#c:findText("Bahía del Botín", false, true) > 0, loc .. ": in Spanish, for " .. text)
				eq(#c:findText("Booty Bay", false, true), 0, loc .. ": and nowhere in English, for " .. text)
			end
			c:type(edit, "forjaz", false)
			w:advance(1)
			eq(#c:findText("Anita", false, true), 0, loc .. ": not for another place")
			T.clean(w)
		end
	end)

	test("spanish places: a Spanish driver who types the place without accents is heard at it by an English rider", function()
		for _, loc in ipairs({ "esES", "esMX" }) do
			local w = T.newWorld()
			w:setLocale(loc)
			local d = T.driver(w, nil, { spot = "Booty Bay", locale = loc })
			w:setLocale("enUS")
			local r = w:addClient("Riderella", { spot = "Orgrimmar", class = "MAGE", money = 100000 })
			T.settle(w)
			d.W.Drive.SetDest("bahia del botin")
			T.goOnline(d, { price = 5000 })
			w:advance(5)
			local _, heard = next(r.W.drivers)
			eq(heard and r.W.PlaceLabel(heard.dest), "Booty Bay", loc)
			T.clean(w)
		end
	end)
end

local BAHIA, TRINQUETE = "Bahía del Botín", "Trinquete"

-- a line names the place in Spanish, and nowhere in English
local function spanish(text, name, english, note)
	text = tostring(text)
	ok(text:find(name, 1, true), note .. ": " .. name .. " in: " .. text)
	ok(not text:find(english, 1, true), note .. ": not " .. english .. " in: " .. text)
end

-- a Spanish Warlock who drives at Booty Bay
local function atBootyBay()
	local w = T.newWorld()
	w:setLocale("esES")
	local c = w:addClient("Ana Smith", { spot = "Booty Bay", class = "WARLOCK", shards = 10, locale = "esES" })
	w:addBot("Dan Miller", { spot = "Orgrimmar" })
	w:advance(15)
	local DR = c.W.Drive
	DR.opts().autoInvite = false
	ok(DR.SetOpen(true), "open")
	DR.SetDest("Booty Bay")
	w:advance(3)
	return w, c, DR
end

local function alerts(c)
	local out = {}
	for _, f in ipairs(c.fired) do
		if f.name == "DRIVE_ALERT" then out[#out + 1] = tostring(f.args[1]) end
	end
	return table.concat(out, " | ")
end

test("spanish places: the waiting driver's button names the place in Spanish", function()
	local w, _, DR = atBootyBay()
	spanish(DR.Plan().sub, BAHIA, "Booty Bay", "the button")
	T.clean(w)
end)

test("spanish places: a driver who adds a rider for another place reads both places in Spanish", function()
	local w, c, DR = atBootyBay()
	DR.Request("Dan Miller", "manual", "summon Ratchet")
	w:advance(1)
	spanish(alerts(c), TRINQUETE, "Ratchet", "asked for")
	spanish(alerts(c), BAHIA, "Booty Bay", "not for")
	T.clean(w)
end)

test("spanish places: a rider who asked for another place and joins by hand is named with it in Spanish", function()
	local w, c = atBootyBay()
	w:botWhisper("Dan Miller", c, "summon Ratchet")
	w:advance(5)
	w:join(c.player, w:player("Dan Miller"))
	w:advance(2)
	spanish(alerts(c), TRINQUETE, "Ratchet", "joined")
	T.clean(w)
end)

-- "Shadowfang Keep" is longer in Spanish than the three lines about a past rider cut a place at (24, 20 and 14 letters)
local CASTILLO = "Castillo de Colmillo Oscuro"

-- a Spanish driver whose log holds one ride with Dan Miller
local function rodeWith(dest)
	local w, c, DR = atBootyBay()
	local l = DR.Log()
	l.rides[#l.rides + 1] = table.concat({ c.env.time() - 90000, 5000, "Dan Miller", dest, "t", 5000 }, ",")
	DR.BookTick()
	w:advance(3)
	return w, c, DR
end

test("spanish places: the facts and the list row of a past rider show a long place whole", function()
	local w, c = rodeWith("Shadowfang Keep")
	local Mod = c.W.Mod("UI.Driver.Customers")
	spanish(Mod.factsText("Dan Miller"), CASTILLO, "Shadowfang", "the facts")
	local rows = Mod.Data({ view = "customers" }).rows
	spanish(rows[1] and rows[1].sub, CASTILLO, "Shadowfang", "the row")
	T.clean(w)
end)

test("spanish places: the recent rides of a queued rider name a long place whole", function()
	local w, c, DR = rodeWith("Shadowfang Keep")
	c:chatEvent("CHAT_MSG_WHISPER", "summon", "Dan Miller")
	w:advance(1)
	local D, env = c.W.Driver, c.env
	local parent = env.CreateFrame("Frame", nil, env.UIParent)
	parent:SetSize(400, 200)
	parent:SetPoint("CENTER")
	parent:Show()
	local row = D.Row(parent, 340)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	row:Show()
	D.PaintRow(row, DR.customers["dan miller"], env.time())
	row.again:GetScript("OnEnter")(row.again)
	local lines = {}
	for i = 1, 4 do
		local fs = env["GameTooltipTextLeft" .. i]
		lines[#lines + 1] = fs and fs:IsShown() and fs:GetText() or nil
	end
	spanish(table.concat(lines, "|"), CASTILLO, "Shadowfang", "the tooltip")
	T.clean(w)
end)

test("spanish places: typed text that is no place is still held short in the facts of a past rider", function()
	local w, c = rodeWith("behind the old mill by the river")
	local facts = c.W.Mod("UI.Driver.Customers").factsText("Dan Miller")
	ok(facts:find("behind the old mill by", 1, true), "its start: " .. facts)
	ok(not facts:find("by the river", 1, true), "cut: " .. facts)
	T.clean(w)
end)

-- what a slash command prints
local function answer(w, c, command)
	local from = #c.chatLines
	c.W.SlashCommand(command)
	w:advance(1)
	return table.concat(c.chatLines, " | ", from + 1)
end

test("spanish places: every /wuber drive answer that names the place names it in Spanish", function()
	local w, c, DR = atBootyBay()
	spanish(answer(w, c, "drive on"), BAHIA, "Booty Bay", "on")
	spanish(answer(w, c, "drive dest"), BAHIA, "Booty Bay", "dest, standing there")
	spanish(answer(w, c, "drive status"), BAHIA, "Booty Bay", "status")
	spanish(answer(w, c, "drive stations"), BAHIA, "Booty Bay", "stations")
	spanish(answer(w, c, "drive stations Booty Bay off"), BAHIA, "Booty Bay", "stations, switched off")
	answer(w, c, "drive stations Booty Bay on")
	answer(w, c, "drive pause")
	spanish(answer(w, c, "drive status"), BAHIA, "Booty Bay", "status, paused")
	DR.SetDest("Ratchet")
	w:advance(3)
	spanish(answer(w, c, "drive dest"), TRINQUETE, "Ratchet", "dest, standing elsewhere")
	DR.SetDest("")
	w:advance(3)
	spanish(answer(w, c, "drive dest"), BAHIA, "Booty Bay", "dest, none typed")
	T.clean(w)
end)

test("spanish places: a driver with no station reads /wuber drive stations in Spanish", function()
	local W, w, c = client("esES", nil, { class = "MAGE", spot = "Booty Bay" })
	spanish(answer(w, c, "drive stations"), BAHIA, "Booty Bay", "no station")
	T.clean(w)
end)

test("spanish places: the waiting driver's button names the place in Spanish without Advanced", function()
	local w, c, DR = atBootyBay()
	c.W.SetAdvanced(false)
	w:advance(1)
	spanish(DR.Plan().sub, BAHIA, "Booty Bay", "the button")
	T.clean(w)
end)

test("spanish places: a driver who leaves the typed place reads it in Spanish", function()
	local w, c = atBootyBay()
	w:move("Ana Smith", "Ratchet")
	w:advance(6)
	spanish(alerts(c), BAHIA, "Booty Bay", "left")
	spanish(alerts(c), TRINQUETE, "Ratchet", "now")
	T.clean(w)
end)

if T.HAVE_UI then
	test("spanish places: the raider who is not here is listed at a Spanish place", function()
		local w, c = atBootyBay()
		-- stub: the real one reads the raid roster; only the row made from it matters here
		c.W.Drive.NotHere = function() return { { name = "Dan Miller", class = "MAGE", zone = "Ratchet" } } end
		local row = c.W.Mod("UI.Driver.Raid").Data({ view = "raid" }).away[1]
		eq(row and row.where, TRINQUETE, "the row")
		spanish(row.tip, TRINQUETE, "Ratchet", "its tooltip")
		T.clean(w)
	end)

	test("spanish places: a Spanish rider reads the place over a driver's head and on the raid's buttons", function()
		local w = T.newWorld()
		local d = T.driver(w, nil, { spot = "Booty Bay" })
		w:setLocale("esES")
		local r = w:addClient("Lockale", { spot = "Orgrimmar", class = "MAGE", money = 100000, locale = "esES" })
		T.settle(w)
		T.goOnline(d, { price = 5000 })
		w:advance(5)
		local key = next(r.W.drivers)
		spanish(r.W.Plates.TooltipLine(key), BAHIA, "Booty Bay", "over the head")
		spanish(r.W.Mod("UI.Rider.Confirm").RaidLabel({ place = "Booty Bay" }), BAHIA, "Booty Bay", "the raid's button")
		-- stub: the real one reads the raid this player is in
		r.W.UI.RaidHere = function() return { place = "Booty Bay" } end
		r.W.UI.Toggle(true)
		w:advance(2)
		spanish(r.W.Mod("UI.Rider.Home").Data({}, {}).raid.title, BAHIA, "Booty Bay", "the raid's row")
		r.W.Mod("UI.Rider.Confirm").Acts.town("Booty Bay")
		w:advance(1)
		eq(r.W.Mod("UI.Kit").ui.screens.home.search.edit:GetText(), BAHIA, "a bounty's town in the search box")
		T.clean(w)
	end)

	test("spanish places: a rider who is already there is told so in Spanish", function()
		local w = T.newWorld()
		local d = T.driver(w, nil, { spot = "Booty Bay" })
		w:setLocale("esES")
		local r = w:addClient("Lockale", { spot = "Booty Bay", class = "MAGE", money = 100000, locale = "esES" })
		T.settle(w)
		T.goOnline(d, { price = 5000 })
		w:advance(5)
		local Confirm = r.W.Mod("UI.Rider.Confirm")
		-- every text a page says, one line
		local function words(t, out)
			for _, v in pairs(t) do
				if type(v) == "string" then out[#out + 1] = v elseif type(v) == "table" then words(v, out) end
			end
			return table.concat(out, " | ")
		end
		for what, arg in pairs({ ["the place's page"] = { view = "place", place = "Booty Bay" }, ["the driver's page"] = { view = "driver", key = next(r.W.drivers) } }) do
			local page = Confirm.Data(arg, {})
			eq(page.why, "here", what)
			ok(words({ page.stop, page.ask }, {}):find(BAHIA, 1, true), what .. ": " .. words({ page.stop, page.ask }, {}))
		end
		T.clean(w)
	end)

	test("spanish places: the flight map names the nearest flight path's town in Spanish", function()
		local W, w = client("esES")
		-- stub: the real one reads the flight paths this character has
		W.Explore.Floor = function() return 7, "Booty Bay" end
		-- stub: a continent with one flight path this character has not got
		W.FlightKnown.Gaps = function() return { total = 2, known = 1, perContinent = { [1] = { checked = true, known = 1, total = 2, missing = { (next(W.FLY.TaxiData().nodes)) } } } } end
		local data, tips = W.Mod("UI.Rider.FlightMap").Data(), {}
		for _, list in ipairs({ data.open, data.none, data.names }) do
			for _, it in ipairs(list) do tips[#tips + 1] = it.tip end
		end
		spanish(tips[1], BAHIA, "Booty Bay", "a spot's tooltip")
		T.clean(w)
	end)

	test("spanish places: the warning about a summoner in the wrong place names both places in Spanish", function()
		local S = dofile(T.dir .. "/v3_slots_riding/setup.lua")(T)
		local w, c = S.scene("portal", { locale = "esES" })
		-- stub: the real one reads where the summoner stands
		c.W.SummonerMapOK = function() return false, "Booty Bay" end
		c.W.ride.dest = "Ratchet"
		c.W.Fire("RIDE")
		w:advance(1)
		local note = c.W.Mod("UI.Rider.Ride").Data({}, {}).note
		local said = tostring(note and note.head) .. " / " .. tostring(note and note.body)
		spanish(said, BAHIA, "Booty Bay", "where the summoner is")
		spanish(said, TRINQUETE, "Ratchet", "where the ride goes")
		T.clean(w)
	end)
end
