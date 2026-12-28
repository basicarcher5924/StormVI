-- StormVI: more weather variety, random storms and random hurricanes that come in phases.
-- Lua mod for ViceHook + ViceMenu. English edition.
local NORMAL = {
  {"AM_Sunny", "Sunny", 10, 6, 12},
  {"AM_Sunny_Su", "Summer sun", 7, 6, 12},
  {"AM_Clear", "Clear", 8, 6, 12},
  {"AM_Clear_Au", "Clear autumn sky", 5, 5, 10},
  {"AM_HighPressure", "Dry heat", 5, 5, 10},
  {"AM_Clear_cool", "Clear and cool", 4, 5, 10},
  {"AM_Scattered_Clouds", "Scattered clouds", 9, 5, 10},
  {"AM_Scattered_Clouds_Su", "Summer clouds", 6, 5, 10},
  {"AM_Clouds", "Cloudy", 7, 5, 9},
  {"AM_Mixed", "Sunny spells", 7, 5, 9},
  {"AM_Mixed_Heavy", "Heavy clouds", 5, 4, 8},
  {"AM_Overcast_Bright", "Bright overcast", 5, 4, 8},
  {"AM_Overcast", "Overcast", 5, 4, 8},
  {"AM_Convection", "Building clouds", 4, 4, 7},
  {"AM_Haze", "Haze", 4, 4, 8},
  {"AM_VeryHaze", "Thick haze", 2, 3, 6},
  {"AM_Drizzle", "Drizzle", 6, 3, 7},
  {"AM_Rain", "Rain", 7, 3, 7},
  {"AM_HeavyRain", "Heavy rain", 5, 3, 6},
  {"AM_HeavyShowerA", "Shower", 4, 2, 4},
  {"AM_HeavyShowerB", "Downpour", 3, 2, 4},
  {"AM_Misty", "Mist", 5, 3, 6, "alba"},
  {"AM_PatchyMist", "Patchy fog", 5, 3, 6, "alba"},
  {"AM_Fog", "Fog", 4, 3, 6, "alba"},
  {"AM_VeryFoggy", "Dense fog", 2, 2, 5, "alba"},
  {"AM_Seafog", "Sea fog", 3, 3, 6, "alba"},
}

local STORMS = {
  {"AM_Thunder", "Thunderstorm", 8, 6, 7, 12, 30},
  {"AM_Thunder_Lightning", "Lightning storm", 7, 6, 8, 6, 18},
  {"AM_Thunder_Storm", "Severe storm", 7, 7, 10, 8, 20},
  {"AM_Tropical_Storm", "Tropical storm", 3, 9, 14, 8, 20},
}
local CATEGORY_WEIGHT = {35, 28, 20, 12, 5}

local CATS = {
  {gale = 37, kmh = "119 to 153 km/h", mph = "74 to 95 mph", text = "Dangerous winds, some damage", surge = 0.3, loose = 6,
    glass = 0, door = 0, fall = 0, hurt = 0, shop = nil, traffic = 0.7, people = 0.4, color = 0xFFD54AFF},
  {gale = 46, kmh = "154 to 177 km/h", mph = "96 to 110 mph", text = "Extensive damage", surge = 0.6, loose = 9,
    glass = 0.005, door = 0, fall = 0, hurt = 0, shop = nil, traffic = 0.5, people = 0.25, color = 0xFFB02EFF},
  {gale = 54, kmh = "178 to 208 km/h", mph = "111 to 129 mph", text = "Devastating damage", surge = 1.1, loose = 12,
    glass = 0.03, door = 0, fall = 0.12, hurt = 0.02, drain = 0.0008, shop = {18, 35}, traffic = 0.3, people = 0.1,
    color = 0xFF7A1FFF},
  {gale = 65, kmh = "209 to 251 km/h", mph = "130 to 156 mph", text = "Catastrophic damage", surge = 1.8, loose = 16,
    glass = 0.1, door = 0.01, fall = 0.3, hurt = 0.04, drain = 0.0015, shop = {9, 18}, traffic = 0.15, people = 0.05,
    color = 0xFF3B30FF},
  {gale = 78, kmh = "252 km/h or more", mph = "157 mph or more", text = "Catastrophic damage: take shelter", surge = 2.6, loose = 20,
    glass = 0.35, door = 0.04, fall = 0.6, hurt = 0.08, drain = 0.0035, shop = {4, 9}, traffic = 0.05, people = 0.0,
    color = 0xD63BFFFF},
}

local WET = {AM_Drizzle = {0.55, 0.2}, AM_Rain = {0.85, 0.6}, AM_HeavyRain = {1, 0.9}, AM_HeavyShowerA = {1, 0.8},
  AM_HeavyShowerB = {1, 1}, AM_Thunder = {1, 0.8}, AM_Thunder_Lightning = {1, 0.8}, AM_Thunder_Storm = {1, 1},
  AM_Tropical_Storm = {1, 1}, AM_Hurricane = {1, 1}}

local KNOWN = {AM_Hurricane = true}
for _, list in ipairs({NORMAL, STORMS}) do for _, w in ipairs(list) do KNOWN[w[1]] = true end end

local STORM_CHANCE = {Never = 0, Few = 0.08, Normal = 0.17, Many = 0.35}

local HURRICANE_EVERY = {["Every 20 to 50 min"] = {20, 50}, ["Every 1 to 2 hours"] = {60, 120}, ["Every 3 to 6 hours"] = {180, 360}}
local PACE = {Slow = 1.6, Normal = 1.0, ["Fast"] = 0.5}

local page = vh.page("StormVI")
local onSetting

local YES_NO = {"Yes", "No"}
local cfg = vh.settings({
  {key = "on", label = "Mod enabled", default = "Yes", options = YES_NO},
  {key = "pace", label = "Weather pace", default = "Normal", options = {"Slow", "Normal", "Fast"}},
  {key = "storms", label = "Storms", default = "Normal", options = {"Never", "Few", "Normal", "Many"}},
  {key = "every", label = "Time between hurricanes", default = "Every 20 to 50 min",
    options = {"Never", "Every 20 to 50 min", "Every 1 to 2 hours", "Every 3 to 6 hours"}},
  {key = "damage", label = "Hurricane damage", default = "Realistic", options = {"Realistic", "Light", "None"}},
  {key = "hurt", label = "Hurricanes can hurt you", default = "Yes", options = YES_NO},
  {key = "shops", label = "Break shop windows (experimental)", default = "Yes", options = YES_NO},
  {key = "path", label = "Hurricane course changes", default = "Normal", options = {"Never", "Normal", "Many"}},
  {key = "tide", label = "Storm surge: the sea rises or pulls back", default = "Yes", options = YES_NO},
  {key = "spouts", label = "Waterspouts (experimental)", default = "Yes", options = YES_NO},
  {key = "marker", label = "Hurricane on the map", default = "Yes", options = YES_NO},
  {key = "spray", label = "Wet ground and spray", default = "Yes", options = YES_NO},
  {key = "mist", label = "Extra mist behind your car", default = "Yes", options = YES_NO},
  {key = "sound", label = "Wind sound", default = "Yes", options = YES_NO},
  {key = "extreme", label = "Extreme wind and waves", default = "Yes", options = YES_NO},
  {key = "notes", label = "Phone messages", default = "Yes", options = YES_NO},
  {key = "units", label = "Wind units", default = "Same as the game", options = {"Same as the game", "km/h", "mph"}},
}, function(key, value) onSetting(key, value) end)

local GET_FORCED = 0x0A2C87B322A9F541
local OCEAN_BEAUFORT = 0x077EC09603F21411

local bufA, bufB = vh.buffer(16), vh.buffer(16)
local function forced()
  bufA:set_u32(0, 0)
  bufB:set_u32(0, 0)
  vh.native(GET_FORCED, bufA, bufB)
  return bufA:u32(0), bufB:u32(0)
end
local function setOver(hash, seconds) vh.native("MISC::SET_WEATHER_TYPE", hash, false, false, true, seconds, false, false) end
local function setNow(hash) vh.native("MISC::SET_WEATHER_TYPE", hash, true, true, true, 0.0, true, false) end
local function setWind(v) vh.native("MISC::SET_WIND_SPEED", v) end

local waves = {now = -1, goal = -1, wait = 0}
local function setWaves(n, now)
  waves.goal = n
  if now and n ~= waves.now then waves.now = n vh.native(OCEAN_BEAUFORT, n, false) end
end
function waves.tick(dt)
  waves.wait = waves.wait - dt
  if waves.now == waves.goal or waves.wait > 0 then return end
  waves.wait = 5
  local goal, n = waves.goal, waves.now
  if n < 0 then n = math.min(goal, 4)
  elseif goal < 0 then n = n > 4 and n - 1 or -1
  else n = n + (goal > n and 1 or -1) end
  waves.now = n
  vh.native(OCEAN_BEAUFORT, n, false)
end

local M = {cost = 0}
function M.look()
  local t = os.clock()
  local f = vh.flow_state()
  M.cost = math.max(0, os.clock() - t)
  if not f or not f.running or f.busy then return nil end
  return not f.ticking
end
local function inMission() return M.look() == true end

local function between(a, b) return a + (b - a) * math.random() end
local function weighted(list, weight)
  local total = 0
  for i, x in ipairs(list) do total = total + weight(x, i) end
  local r = math.random() * total
  for i, x in ipairs(list) do
    r = r - weight(x, i)
    if r < 0 then return x, i end
  end
  return list[#list], #list
end

local recent = {}

local function normalProgram()
  local h = vh.native("CLOCK::GET_CLOCK_HOURS")
  local dawn = h >= 4 and h < 9
  local w = weighted(NORMAL, function(x)
    for _, name in ipairs(recent) do if name == x[1] then return 0 end end
    if x[6] == "alba" then return x[3] * (dawn and 4 or 0.15) end
    return x[3]
  end)
  recent[#recent + 1] = w[1]
  if #recent > 4 then table.remove(recent, 1) end
  local pace = PACE[cfg.pace]
  return {kind = "normal", steps = {
    {w = w[1], name = w[2], min = between(w[4], w[5]) * pace, tr = between(35, 70) * math.min(pace, 1)}}}
end

local function stormProgram()
  local s = weighted(STORMS, function(x) return x[3] end)
  local before = math.random() < 0.5 and {"AM_Overcast", "Overcast"} or {"AM_Mixed_Heavy", "Heavy clouds"}
  local after = ({{"AM_Rain", "Rain"}, {"AM_Drizzle", "Drizzle"}, {"AM_Clouds", "Cloudy"},
    {"AM_PatchyMist", "Patchy fog"}})[math.random(4)]
  return {kind = "storm", steps = {
    {w = before[1], name = before[2], min = between(1, 2), tr = 40, waves = 4, note = "A storm is coming"},
    {w = s[1], name = s[2], min = between(3, 7), tr = 30, waves = s[4], wind = s[5], flash = {s[6], s[7]}},
    {w = after[1], name = after[2], min = between(1.5, 3), tr = 40},
  }}
end

local function hurricaneSteps(cat)
  local c = CATS[cat]
  local function wall(note)
    return {w = "AM_Hurricane", name = "Hurricane, category " .. cat, phase = "pared", min = 4,
      tr = 20, waves = 12, gale = c.gale, flash = {10 - cat, 22 - 2 * cat}, severe = true, note = note,
      rain = "w_mod_precip_100_heavyrain"}
  end
  return {
    {w = "AM_Overcast", name = "A hurricane is coming", phase = "llegada", min = 1, tr = 25,
      waves = 5, gale = 8, severe = true},
    {w = "AM_HeavyRain", name = "First rain bands", phase = "llegada", min = 1, tr = 25,
      waves = 8, gale = 17, severe = true},
    {w = "AM_Tropical_Storm", name = "Outer bands", phase = "llegada", min = 1, tr = 25,
      waves = 10, gale = 27, flash = {8, 18}, severe = true},
    wall("The hurricane is here (category " .. cat .. ")"),
    {w = cat >= 3 and "AM_Clear" or "AM_Scattered_Clouds", name = "The eye of the hurricane",
      phase = "ojo", min = 2, tr = 15, waves = 3, gale = 0, severe = true, hard = true, rain = "w_mod_precip_0"},
    wall("The second wall: the wind now blows the other way"),
    {w = "AM_Tropical_Storm", name = "The hurricane is moving away", phase = "salida", min = 1.5, tr = 30,
      waves = 9, gale = 22, flash = {12, 30}, severe = true, note = "The hurricane is moving away"},
    {w = "AM_Rain", name = "Rain after the hurricane", phase = "salida", min = 2, tr = 40,
      waves = 6, gale = 9},
  }
end
local function hurricaneProgram(cat)
  if not cat then
    local _, i = weighted(CATEGORY_WEIGHT, function(x) return x end)
    cat = i
  end
  return {kind = "hurricane", cat = cat, steps = hurricaneSteps(cat)}
end

local prog, idx
local left = 0
local since, due = 0, nil
local askIn = 0
local want, was
local settle = 0
local fixIn = 0
local foreign
local hardIn
local flashIn, checkIn, saveIn, missionIn = 0, 0, 60, 3
local hashes = {}

local function hashOf(name)
  hashes[name] = hashes[name] or vh.joaat(name)
  return hashes[name]
end
local function step() return prog.steps[idx] end
local H = {}
local function note(text)
  vh.log(text)
  H.message(text, 6)
end
local function save()
  saveIn = 60
  vh.store.set("state", {v = 33, prog = prog, idx = idx, left = left, rest = since, due = due, recent = recent,
    paused = M.paused})
end

local S = {EYE = 600, WALL = 3000, EDGE = 4800, GONE = 5000, SPEED = 10}
do

  local LAND = {
    0x0, 0x0, 0x7C60, 0x7FF0, 0x1FFF8, 0x7FFFC, 0x7F3F8, 0x7F0F8, 0xFF800, 0xFFC00, 0x3FFC00, 0x3FFE00, 0x3FFFC0,
    0x7FFFC0, 0x7FFFF80, 0x3FFFF90, 0x3FFFFF8, 0x3FFFFF8, 0x3FFFFF8, 0x3FFFFF8, 0x3FFFFFC, 0x3FFFFFC, 0x3FFFFFE,
    0x3FFFFFE, 0x3FFFFFE, 0xFFFFFE, 0x7FFFFC, 0x7FFFF8, 0x7FFFF8, 0xFFFFF8, 0xFFFFF0, 0x7FFF80, 0x1FFF80, 0xFFF00,
    0xFFF00, 0xFFE00, 0x78000, 0x0, 0x0, 0x0}
  local TOWNS = {
    {"Abismo Key", -4573, -7318}, {"Ambrosia", -3052, 4044}, {"Belville", -971, 3301}, {"Bobcat Key", -6325, -1835},
    {"Bonanza", -3864, 8368}, {"Buckskin Swamp", -4093, 1122}, {"Capri", -6418, 44}, {"Corsair Key", -853, -3762},
    {"Crude Islands", -8455, 2231}, {"Draper Island", -7717, 4892}, {"Emerald Springs", -3779, 2586},
    {"Featherstone Islands", -5522, 8185}, {"Frampton Islands", -1662, 8243}, {"Frogswater", -4175, 4380},
    {"Gellhorn", -5647, 2575}, {"Grassrivers", -4733, -2424}, {"Grayson", -5538, 6866}, {"Hamlet", -2762, -3392},
    {"Hyde Island", -2723, 8960}, {"Kalaga", -3158, 6921}, {"Key Lento", -2372, -6130},
    {"Little Hardin Island", 385, 5810}, {"Manifest Canyon", -5304, 5075}, {"Maroon Key", -4558, -6781},
    {"Millport", -1290, 6684}, {"Moreau", -3404, 7741}, {"Permit Keys", -5712, -6280}, {"Port Gellhorn", -6330, 4108},
    {"Riquezas Keys", -8157, -6061}, {"Saint Attaway Islands", -3156, 8537}, {"Shoeless Keys", -2731, -5111},
    {"Southwind", -6340, -6471}, {"VCIA", -2453, -738}, {"Vice Beach", 1804, 725}, {"Vice City", -934, -46},
    {"Waning Sands", -589, 4866}, {"Watson Bay", -4785, -3384}, {"Wild Hog Point", -7547, 3317},
    {"Zephyr Islands", -6694, 6106}}
  local COMPASS = {"east", "northeast", "north", "northwest", "west", "southwest", "south", "southeast"}
  local TURNS = {Normal = {150, 330, 0.75}, Many = {60, 120, 1}}
  local UPPER = {43, 50, 58, 70, 1e9}
  local tau = 2 * math.pi

  function S.land(x, y)
    local row = LAND[math.floor((y + 9000) / 500) + 1]
    local i = math.floor((x + 10500) / 500)
    return row ~= nil and i >= 0 and i < 31 and row >> i & 1 == 1
  end
  function S.compass(x, y) return COMPASS[math.floor(math.atan(y, x) / (tau / 8) + 0.5) % 8 + 1] end
  function S.near(x, y, max)
    local best, d = nil, max * max
    for _, t in ipairs(TOWNS) do
      local e = (t[2] - x) ^ 2 + (t[3] - y) ^ 2
      if e < d then best, d = t[1], e end
    end
    return best
  end
  function S.you()
    local ped = vh.native("PLAYER::PLAYER_PED_ID")
    local p = ped and vh.native("ENTITY::GET_ENTITY_COORDS", ped, true)
    return p and p.x or 0, p and p.y or 0
  end

  function S.rel(px, py, x, y)
    if not px then px, py = S.you() end
    local dx, dy = px - (x or prog.x), py - (y or prog.y)
    local hx, hy = math.cos(prog.goal), math.sin(prog.goal)
    return math.sqrt(dx * dx + dy * dy), dx * hx + dy * hy, math.abs(dx * hy - dy * hx)
  end
  function S.zone(r, along)
    if r < S.EYE then return 5 end
    if r < S.WALL then return along > 0 and 4 or 6 end
    if along > 0 then return r > 4200 and 1 or r > 3600 and 2 or 3 end
    return r < 3900 and 7 or r < S.GONE and 8 or 0
  end
  function S.gale(r)
    if r < S.EYE then return 0 end
    if r < S.WALL then return prog.force * (1 - 0.2 * (r - S.EYE) / (S.WALL - S.EYE)) end
    return math.max(5, 30 - 22 * (r - S.WALL) / (S.EDGE - S.WALL))
  end

  function S.ahead()
    local px, py = S.you()
    local hx, hy = math.cos(prog.goal) * S.SPEED, math.sin(prog.goal) * S.SPEED
    local out = {{t = 0, i = idx}}
    for t = 1, 2400 do
      local r, along = S.rel(px, py, prog.x + hx * t, prog.y + hy * t)
      local z = S.zone(r, along)
      if z ~= out[#out].i then out[#out + 1] = {t = t, i = z} end
      if z == 0 then break end
    end
    return out
  end
  function S.eta()
    if idx > 3 then return nil end
    for _, x in ipairs(S.ahead()) do if x.i >= 4 and x.i <= 6 then return x.t end end
  end

  function S.place(p)
    local px, py = S.you()
    local best, heading
    for k = 0, 23 do
      local a = k * tau / 24
      local bx, by = px - math.cos(a) * S.EDGE, py - math.sin(a) * S.EDGE
      local score = math.random() + (S.land(bx, by) and 1.5 or 0)
        + (S.land((px + bx) / 2, (py + by) / 2) and 0.5 or 0)
        + (math.sin(a) < -0.3 and 0.8 or 0)
      if not best or score < best then best, heading = score, a end
    end
    p.x, p.y = px - math.cos(heading) * S.EDGE, py - math.sin(heading) * S.EDGE
    p.head, p.goal, p.age, p.force = heading, heading, 0, CATS[p.cat].gale
    p.top = CATS[math.min(5, p.cat + 2)].gale
    p.turnIn, p.threat, p.shore = 150, true, 0
    p.overLand = S.land(p.x, p.y)
  end
  function S.recat(cat, why)
    prog.cat, prog.steps = cat, hurricaneSteps(cat)
    note(why .. ": it is now category " .. cat)
    H.changed("cat")
  end
  function S.toward()
    local hx, hy = math.cos(prog.goal), math.sin(prog.goal)
    local x, y = prog.x + hx * 4000, prog.y + hy * 4000
    local town = S.land(x, y) and S.near(x, y, 2500)
    return "the " .. S.compass(hx, hy) .. (town and ", toward " .. town or not S.land(x, y) and ", out to sea" or "")
  end
  function S.threat()
    local r, along, miss = S.rel()
    return r < S.WALL or along > 0 and miss < S.WALL
  end
  function S.turn()
    local a = (math.random() < 0.5 and -1 or 1) * math.rad(between(20, 65))
    local cx, cy = -2700 - prog.x, 900 - prog.y
    if math.sqrt(cx * cx + cy * cy) > 8000 then
      local side = math.cos(prog.goal) * cy - math.sin(prog.goal) * cx
      a = math.abs(a) * (side < 0 and -1 or 1)
    end
    prog.goal = (prog.goal + a) % tau
    local before = prog.threat
    prog.threat = S.threat()
    vh.log(string.format("new course: %.0f degrees", math.deg(prog.goal)))
    if prog.threat and not before then
      prog.told = nil
      return H.alert("The hurricane changed course and is now coming toward you")
    end
    note("The hurricane is changing course: heading to " .. S.toward() .. (before and not prog.threat and ". It won't reach you now" or ""))
  end
  function S.move(dt)
    prog.age = prog.age + dt
    local turn = TURNS[cfg.path]
    if turn then
      prog.turnIn = prog.turnIn - dt
      if prog.turnIn <= 0 then
        prog.turnIn = between(turn[1], turn[2])
        if math.random() < turn[3] then S.turn() end
      end
    end
    local d = (prog.goal - prog.head + math.pi) % tau - math.pi
    prog.head = (prog.head + math.max(-0.026 * dt, math.min(0.026 * dt, d))) % tau
    prog.x, prog.y = prog.x + math.cos(prog.head) * S.SPEED * dt, prog.y + math.sin(prog.head) * S.SPEED * dt

    S.lookIn = (S.lookIn or 0) - dt
    if S.lookIn <= 0 then S.lookIn, S.onLand = 2, S.real(prog.x, prog.y) end
    local land = S.onLand
    if land == nil then land = S.land(prog.x, prog.y) end
    local grow = prog.cat < 5 and math.log(UPPER[prog.cat] / CATS[prog.cat].gale) / 4.8 or 0.012
    prog.force = math.max(34, math.min(prog.top, prog.force * (1 + (land and -0.006 or grow) * dt / 60)))
    prog.shore = prog.shore - dt
    if land ~= prog.overLand and prog.shore <= 0 then
      prog.overLand, prog.shore = land, 120
      local town = S.near(prog.x, prog.y, 2500)
      note(land and "The eye of the hurricane made landfall" .. (town and " near " .. town or "")
        or "The eye of the hurricane is over the sea: warm water feeds it")
    end
    if prog.cat < 5 and prog.force >= UPPER[prog.cat] then
      S.recat(prog.cat + 1, "The hurricane got stronger over the sea")
    elseif prog.cat > 1 and prog.force < UPPER[prog.cat - 1] * 0.98 then
      S.recat(prog.cat - 1, "The hurricane got weaker over land")
    end
  end
  local held = 0
  function S.tick(dt)
    S.move(dt)
    local r, along = S.rel()
    local z = S.zone(r, along)
    if prog.age > 2400 then z = 0 end
    if z == idx then held = 0 return nil end
    held = held + dt
    if held < 2 then return nil end
    held = 0
    return z
  end
  function S.skip()
    local x = S.ahead()[2]
    if not x then return 0 end
    prog.head, prog.age = prog.goal, prog.age + x.t
    prog.x, prog.y = prog.x + math.cos(prog.head) * S.SPEED * (x.t + 1), prog.y + math.sin(prog.head) * S.SPEED * (x.t + 1)
    return x.i
  end

  function S.waves()
    local s, c = step(), prog.cat
    local n = math.min(s.waves, 7 + c)
    if not prog.overLand then n = s.phase == "ojo" and 4 + c or math.min(7 + c, n + 1) end
    return S.boat and math.min(n, c < 3 and 6 or 7) or n
  end
  function S.real() end
end

local function extrasOff()
  setWind(-1.0)
  setWaves(-1, true)
end
local function extrasOn()
  local s = step()
  flashIn = s.flash and between(s.flash[1], s.flash[2]) or 0
  if cfg.extreme == "Yes" then
    setWaves(prog.kind == "hurricane" and S.waves() or s.waves or -1)
    if not s.gale then setWind((s.wind or -1) + 0.0) end
  else
    extrasOff()
  end
end

local function apply(seconds)
  local h = hashOf(step().w)
  if h ~= want then was, want = want, h end
  settle, fixIn, foreign = seconds + 4, 0, nil
  hardIn = step().hard and seconds + 1 or nil
  setOver(want, seconds + 0.0)
  extrasOn()
end

local function roll()
  local every = HURRICANE_EVERY[cfg.every]
  due = every and between(every[1], every[2]) * 60 or nil
end
local function begin(p)
  if p.kind == "hurricane" or prog and prog.kind == "hurricane" then since, M.paused = 0, nil roll() end
  prog, idx = p, 1
  if p.kind == "hurricane" then S.place(p) end
end
local function startStep()
  local s = step()
  left = s.min * 60
  if prog.kind == "hurricane" then
    local nextOne = S.ahead()[2]
    left = nextOne and nextOne.t or left
  end
  apply(math.min(s.tr, left * 0.5))
  vh.log(string.format("%s (%s), %.1f min", s.name, s.w, s.min))
  if prog.kind == "hurricane" then
    local key, told = "n" .. idx, prog.told or {}
    prog.told = told
    if prog.age == 0 then H.alert() elseif s.note and not told[key] and (idx ~= 6 or told.n5) then note(s.note) end
    told[key] = true
  elseif s.note then
    note(s.note)
  end
  save()
end

local function nextProgram()
  if prog and prog.kind == "normal" and math.random() < STORM_CHANCE[cfg.storms] then return stormProgram() end
  return normalProgram()
end
local function advance(zone)
  if prog.kind == "hurricane" then
    zone = zone or S.skip()
    if zone > 0 then idx = zone else begin(nextProgram()) end
  elseif idx < #prog.steps then
    idx = idx + 1
  else
    begin(nextProgram())
  end
  startStep()
end

local function yield()
  foreign = 0
  extrasOff()
  H.stop()
  vh.log("another script controls the weather: the mod waits")
end

function M.pause()
  local x, y = S.you()
  M.paused = {prog = prog, idx = idx, left = left, x = x, y = y}
  M.no = 0
  prog, idx = normalProgram(), 1
  vh.log("The hurricane is paused until the mission ends")
  if foreign then left = step().min * 60 return save() end
  startStep()
end
function M.resume()
  local p, x, y = M.paused, S.you()
  M.paused = nil
  prog, idx, left = p.prog, p.idx, p.left
  prog.x, prog.y = prog.x + x - p.x, prog.y + y - p.y
  prog.overLand, prog.shore = S.land(prog.x, prog.y), 120
  startStep()
  vh.log("The hurricane picks up where it left off: category " .. prog.cat)
end
function M.soon() missionIn = math.min(missionIn, 2) end
function M.tick(dt)
  if not M.paused and prog.kind ~= "hurricane" then return false end
  local black = vh.native("CAM::IS_SCREEN_FADED_OUT") == true
  if black ~= M.black then M.black = black M.soon() end
  missionIn = missionIn - dt
  if missionIn > 0 then return false end
  local on = M.look()
  missionIn = math.max(5, math.min(45, M.cost * 300))
  if not M.paused then
    if on then M.pause() end
    return on == true
  end
  if on then M.no = 0 return false end
  M.no = (M.no or 0) + (on == nil and 0.25 or 1)
  if M.no < 2 then missionIn = math.min(missionIn, 8) return false end
  M.resume()
  return true
end

local function check()
  local persist, target = forced()
  if foreign then
    local free = persist == 0 and target == 0
    if not free and foreign < 180 then return end
    if not free and inMission() then foreign = 60 return end
    vh.log(free and "the weather is free again" or "weather stuck with no mission: the mod takes it back")
    apply(20)
    return
  end
  if target ~= 0 and target ~= want and target ~= was then return yield() end
  if settle > 0 or persist == want then return end
  if persist ~= 0 and persist ~= was then return yield() end
  if fixIn > 0 then return end
  fixIn = 30
  setNow(want)
end

local function release()
  if not want then return end
  H.stop()
  extrasOff()
  local persist, target = forced()
  if persist == want or target == want or persist == was then vh.native("MISC::CLEAR_WEATHER_TYPE_PERSIST") end
  want, was, foreign = nil, nil, nil
end

local function restore()
  local s = vh.store.get("state")
  if type(s) ~= "table" then return false end
  if type(s.rest) == "number" and type(s.due) == "number" and HURRICANE_EVERY[cfg.every] then
    due = s.due
    since = math.min(s.rest, due - 180)
  end
  if type(s.recent) == "table" then recent = s.recent end
  if s.v ~= 33 or not M.valid(s) then return false end
  local p = s.paused
  if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and M.valid(p) and p.prog.kind == "hurricane" then
    M.paused = p
  end
  prog, idx, left = s.prog, s.idx, s.left
  return true
end
function M.valid(s)
  local steps = type(s.prog) == "table" and s.prog.steps
  if type(steps) ~= "table" or type(s.left) ~= "number" or not steps[s.idx] then return false end
  for _, x in ipairs(steps) do
    if type(x) ~= "table" or not KNOWN[x.w] or type(x.min) ~= "number" or type(x.tr) ~= "number" then return false end
  end
  if s.prog.kind == "hurricane" then
    if not CATS[s.prog.cat] or #steps ~= 8 then return false end
    for _, k in ipairs({"x", "y", "head", "goal", "age", "force", "top", "turnIn", "shore"}) do
      if type(s.prog[k]) ~= "number" then return false end
    end
  end
  return true
end

local function playing()
  local ped = vh.native("PLAYER::PLAYER_PED_ID")
  return ped ~= nil and not vh.native("DLC::GET_IS_LOADING_SCREEN_ACTIVE")
end

local function tick(dt)
  if not want then
    local persist, target = forced()
    local mission = (persist ~= 0 or target ~= 0) and inMission()
    if not prog then
      begin(normalProgram())
      left = step().min * 60
    end
    if mission then
      want = hashOf(step().w)
      return yield()
    end
    apply(10)
    vh.log("running: " .. step().name)
    return
  end
  if prog.kind ~= "hurricane" and not M.paused then since = since + dt end
  settle, fixIn = settle - dt, fixIn - dt
  if foreign then foreign = foreign + dt end
  checkIn = checkIn - dt
  if checkIn <= 0 then checkIn = 1 check() end
  if M.tick(dt) or foreign then return end

  if not due then roll() end
  askIn = askIn - dt
  if due and since >= due and prog.kind ~= "hurricane" and not M.paused and askIn <= 0 then
    askIn = 60
    if not inMission() then
      begin(hurricaneProgram())
      return startStep()
    end
  end
  local s = step()
  if s.flash then
    flashIn = flashIn - dt
    if flashIn <= 0 then
      flashIn = between(s.flash[1], s.flash[2])
      H.lightning(s.phase == "pared")
    end
  end
  if hardIn then
    hardIn = hardIn - dt
    if hardIn <= 0 then hardIn = nil setNow(want) end
  end
  if cfg.extreme == "Yes" then waves.tick(dt) end
  saveIn = saveIn - dt
  if saveIn <= 0 then save() end
  left = left - dt
  if prog.kind == "hurricane" then
    local zone = S.tick(dt)
    if zone then advance(zone) end
  elseif left <= 0 then
    advance()
  end
end

local DRAG_CAR, DRAG_BODY = 0.0016, 0.0060
local NEAR_PEDS, NEAR_CARS, SHAPE_RESULT = 0x8173B594DC070A03, 0x05DEF27D30079634, 0xAEF704E212175383
local SMASH_WINDOW = 0x6E20D1C36CF323AE
local FX_ON_ENTITY = 0x5841BD5608DDAE5F
local SEA_OFFSET = 0x0E6AB09603F21411
local WETNESS, WETNESS_CLEAR = 0xA0A82DD5D52BBF6E, 0xA117AF47CF2C2E11
local PUDDLES, PUDDLES_CLEAR = 0x6A9F030D8D984D25, 0x3A56D3FE817FF82F
local WEATHER_NAME, WEATHER_NAME_NIGHT = 0xB01E03C4CC699E96, 0x4BDD7280D3CBCA51
local WEATHER_APP, HOME_TILE = 0x5E18DE2B, 0xE15DE0A1

local failed = {}
local function try(name, ...)
  local good, r = pcall(vh.native, name, ...)
  if good then return r end
  if not failed[name] then failed[name] = true vh.log("doesn't work here: " .. tostring(name) .. ": " .. tostring(r)) end
end
local function vec(x, y, z) return {x = x + 0.0, y = y + 0.0, z = z + 0.0} end
local function plus(a, x, y, z) return vec(a.x + x, a.y + y, a.z + z) end
local function dist2(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2 end
local function coords(e) return vh.native("ENTITY::GET_ENTITY_COORDS", e, true) end
local function exists(e) return e ~= nil and vh.native("ENTITY::DOES_ENTITY_EXIST", e) end
local function push(e, x, y, z, at)
  try("ENTITY::APPLY_FORCE_TO_ENTITY", e, 1, vec(x, y, z), vec(0, 0, at or 0), 0, false, true, true, false, true)
end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

local wind = {cur = 0, eff = 0, gust = 0, peak = 0, age = 99, hold = 1, nextIn = 5, x = 1, y = 0, engine = -1}
local me = {expo = 1}
local cars, props, settling, down = {}, {}, {}, {}
local last50, clock = nil, 0

local function active()
  return cfg.on == "Yes" and want ~= nil and foreign == nil and prog ~= nil and prog.kind == "hurricane"
end
local function cat() return CATS[prog.cat] end
local function power() return ({Realistic = 1, Light = 0.45, None = 0})[cfg.damage] end

local rHit, rEnd, rNormal, rEnt = vh.buffer(16), vh.buffer(16), vh.buffer(16), vh.buffer(16)
local function probe(from, to, flags, ignore)
  local h = try("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", from, to, flags, ignore, 7)
  if not h then return nil end
  rHit:set_i32(0, 0)
  if try(SHAPE_RESULT, h, rHit, rEnd, rNormal, rEnt, false) ~= 2 or rHit:u8(0) == 0 then return nil end
  return rEnd:vector(0), rEnt
end

local function exposure(e, pos, lift)
  if probe(plus(pos, 0, 0, lift), plus(pos, 0, 0, lift + 25), 17, e) then return 0.05 end
  if probe(plus(pos, 0, 0, 0.8), plus(pos, -wind.x * 9, -wind.y * 9, 0.8), 1, e) then return 0.4 end
  return 1
end

local listBuf, entBuf = vh.buffer(64), vh.buffer(16)
local function nearby(id, ped, ...)
  listBuf:set_i64(0, 0)
  try(id, ped, listBuf, ...)
  local at, out = listBuf:i64(0), {}
  local head = at ~= 0 and vh.mem_read(at, 40)
  local n = head and #head == 40 and string.unpack("<i8", head, 17) or 0
  if n < 1 or n > 512 then return out end
  n = math.min(n, 64)
  local body = vh.mem_read(at + 40, n * 16)
  if not body or #body < n * 16 then return out end
  for i = 0, n - 1 do
    local a, b = string.unpack("<i8i8", body, i * 16 + 1)
    entBuf:set_i64(0, a)
    entBuf:set_i64(8, b)
    local e = entBuf:entity(0)
    if exists(e) then out[#out + 1] = e end
  end
  return out
end

local crafts, CRAFTS = {}, {annihilator = 1, buzzard = 1, maverick = 1, cargobob = 1, ["216cstreamer"] = 1, dodo = 1,
  duster = 1, jet = 1, jet2 = 1, mammatus = 1, nimbus = 1, shamal = 1, sprayer = 1}
function me.craft(e)
  local good, key = pcall(vh.model_key, e)
  if not good or not key or key == 0 then return false end
  if crafts[key] == nil then
    local named, name = pcall(vh.model_name, key)
    name = named and name and name:lower() or "?"
    crafts[key] = try("VEHICLE::IS_THIS_MODEL_A_HELI", key) == true or try("VEHICLE::IS_THIS_MODEL_A_PLANE", key) == true
      or CRAFTS[name] ~= nil
    if crafts[key] then vh.log("aircraft: " .. name) end
  end
  return crafts[key]
end
local function track(list, e, max, lift)
  if #list >= max then return end
  for _, x in ipairs(list) do if x.e == e then return end end
  if me.craft(e) then return end
  local pos = coords(e)
  if dist2(pos, me.pos) > 65 ^ 2 then return end
  try("PHYSICS::ACTIVATE_PHYSICS", e)
  list[#list + 1] = {e = e, lift = lift, expo = exposure(e, pos, lift), again = between(2, 4)}
end
local function refresh(list, dt, letGo)
  for i = #list, 1, -1 do
    local x = list[i]
    x.again = x.again - dt
    if not exists(x.e) or x.e == me.car then
      table.remove(list, i)
    elseif x.again <= 0 then
      local pos = coords(x.e)
      if dist2(pos, me.pos) > 75 ^ 2 then
        if letGo then letGo(x) end
        table.remove(list, i)
      else
        x.again, x.expo = between(2, 4), exposure(x.e, pos, x.lift)
      end
    end
  end
end

local loose = {seen = {}, ray = 0}
loose.LIGHT = {"binbag", "cardboard", "polystyrene", "cone_", "ball", "bucket", "bag_", "litter", "trash", "basket", "paper"}
loose.HEAVY = {"_bin_", "chair", "stool", "lounger", "parasol", "umbrella", "crate", "pallet", "barrel", "surfboard", "aframe",
  "advertsign", "tyre", "table_", "barrier_plastic", "trolley", "cart_", "cooler", "plant", "box_"}
loose.NEVER = {"door", "gate", "window", "wall", "fence", "elevator", "roof", "stair", "garage", "container", "balcony", "awning",
  "bridge", "crane", "pile", "stack", "neon"}
local function has(name, list)
  for _, word in ipairs(list) do if name:find(word, 1, true) then return true end end
  return false
end
function loose.kind(e)
  if try("ENTITY::IS_ENTITY_ATTACHED", e) or try("ENTITY::IS_ENTITY_A_MISSION_ENTITY", e) then return nil end
  local good, name = pcall(function() return vh.model_name(vh.model_key(e)) end)
  if not good or not name then return "fixed" end
  if has(name, loose.NEVER) then return nil end
  return has(name, loose.LIGHT) and "light" or has(name, loose.HEAVY) and "heavy" or "fixed"
end

function loose.free(e, down)
  try("ENTITY::FREEZE_ENTITY_POSITION", e, false)
  try("ENTITY::SET_ENTITY_COLLISION", e, true, true, false)
  try("ENTITY::SET_ENTITY_DYNAMIC", e, true)
  try("ENTITY::SET_ENTITY_HAS_GRAVITY", e, true)
  try("PHYSICS::ACTIVATE_PHYSICS", e)
  if down then try("ENTITY::SET_ENTITY_VELOCITY", e, vec(0, 0, -down)) end
end
function loose.hanging(e, pos)
  return vh.native("ENTITY::GET_ENTITY_SPEED", e) < 0.3 and not probe(plus(pos, 0, 0, 0.3), plus(pos, 0, 0, -1.6), 19, e)
end
function loose.ground(x)
  try("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", x.e, false)
  if loose.hanging(x.e, coords(x.e)) then try("ENTITY::SET_ENTITY_COORDS", x.e, x.from, false, false, false, false, -1.0) end
end
function loose.check(x, dt)
  local pos = coords(x.e)
  if not loose.hanging(x.e, pos) then x.still = 0 return true end
  x.still = x.still + dt
  if x.still < 0.5 then return true end
  x.still, x.tries = 0, x.tries + 1
  if x.tries <= 3 then loose.free(x.e, x.tries) return true end
  if dist2(pos, x.from) > 0.25 then loose.ground(x) end
  return false
end
function loose.drop(x)
  if not exists(x.e) then return end
  loose.free(x.e)
  push(x.e, 0, 0, -0.5)
  if me.ped then try("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", x.e, me.ped, true) end
  x.left, x.still, x.tries = 8, 0, 0
  settling[#settling + 1] = x
end
function loose.settle(dt)
  for i = #settling, 1, -1 do
    local x = settling[i]
    x.left = x.left - dt
    if not exists(x.e) or x.left <= 0 or not loose.check(x, dt) then table.remove(settling, i) end
  end
end
function loose.landAll()
  for _, x in ipairs(settling) do
    if exists(x.e) and loose.hanging(x.e, coords(x.e)) then loose.ground(x) end
  end
  settling = {}
end
function loose.take(e)
  if #props >= math.ceil(cat().loose * power()) then return end
  for _, list in ipairs({props, loose.seen}) do for _, x in ipairs(list) do if x.e == e then return end end end
  local pos, kind = coords(e), loose.kind(e)
  if dist2(pos, me.pos) > 65 ^ 2 then return end
  local expo = kind and exposure(e, pos, 1) or 0
  if expo < 0.3 or kind == "heavy" and prog.cat < 2 or kind == "fixed" and (prog.cat < 4 or math.random() > 0.35) then
    loose.seen[#loose.seen + 1] = {e = e}
    if #loose.seen > 60 then table.remove(loose.seen, 1) end
    return
  end
  for i, x in ipairs(settling) do if x.e == e then table.remove(settling, i) break end end
  loose.free(e)

  try("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", e, me.ped, false)
  props[#props + 1] = {e = e, lift = 1, expo = expo, again = between(2, 4), light = kind == "light", hop = between(0, 1), from = pos, still = 0, tries = 0}
end
function loose.find()
  if me.expo < 0.3 then return end
  for _ = 1, 6 do
    loose.ray = loose.ray + 1
    local a, d = loose.ray * 2.39996, between(8, 40)
    local _, ent = probe(plus(me.pos, 0, 0, 1.2), plus(me.pos, math.cos(a) * d, math.sin(a) * d, between(-1, 0.8)), 17, me.car or me.ped)
    local e = ent and ent:entity(0)
    if exists(e) and vh.native("ENTITY::IS_ENTITY_AN_OBJECT", e) then loose.take(e) end
  end
end
function loose.tick(dt)
  refresh(props, dt, loose.drop)
  for i = #props, 1, -1 do
    if not loose.check(props[i], dt) then
      loose.seen[#loose.seen + 1] = {e = props[i].e}
      table.remove(props, i)
    end
  end
  loose.find()
end
function loose.blow(dt, p)
  for _, x in ipairs(props) do
    x.hop = x.hop - dt
    if not exists(x.e) then
    elseif x.hop <= 0 and x.expo > 0.3 then
      x.hop = between(2, 5)
      push(x.e, 0, 0, (x.light and between(2, 3 + 1.4 * prog.cat) or between(1, 1 + 0.7 * prog.cat)) * p)
    elseif vh.native("ENTITY::GET_ENTITY_SPEED", x.e) < wind.eff * (x.light and 0.35 or 0.25) then
      local acc = DRAG_BODY * wind.eff ^ 2 * x.expo * (x.light and 1 or 0.7) * p

      push(x.e, wind.x * acc * dt, wind.y * acc * dt, math.min(acc * 0.35, x.light and 14 or 8) * between(0, 1) * dt)
    end
  end
end

local function breakWindow(v)
  local whole = {}
  for i = 0, 7 do if try("VEHICLE::IS_VEHICLE_WINDOW_INTACT", v, i) then whole[#whole + 1] = i end end
  if #whole == 0 then return false end
  try(SMASH_WINDOW, v, whole[math.random(#whole)])
  return true
end
local function batter(v, expo, c, p)
  if expo < 0.3 then return end
  if math.random() < c.glass * p * expo and breakWindow(v) and prog.cat == 5 and math.random() < 0.5 then breakWindow(v) end
  if math.random() < c.door * p * expo then try("VEHICLE::SET_VEHICLE_DOOR_BROKEN", v, math.random(4, 5), false) end
end

local function knock(ped, c)
  if #down >= 8 then return end
  for _, d in ipairs(down) do if d.e == ped then return end end
  if vh.native("PED::IS_PED_IN_ANY_VEHICLE", ped, false, false, false) or vh.native("PED::IS_PED_DEAD_OR_DYING", ped, true) then
    return
  end
  local hp = vh.native("ENTITY::GET_ENTITY_HEALTH", ped)
  local max = vh.native("ENTITY::GET_ENTITY_MAX_HEALTH", ped, false)
  if hp <= 10 then return end
  try("PED::SET_PED_CAN_RAGDOLL", ped, true)
  try("TASK::TASK_KNOCKED_OUT", ped, 0, false)
  down[#down + 1] = {e = ped, hp = math.max(11, math.floor(hp - max * c.hurt)), up = between(3, 5), rest = 12}
end
local function getUp(d)
  if d.up and exists(d.e) and not vh.native("PED::IS_PED_DEAD_OR_DYING", d.e, true) then
    try("ENTITY::SET_ENTITY_HEALTH", d.e, d.hp, nil, false, false)
    try("TASK::CLEAR_PED_TASKS", d.e, false, false)
  end
  d.up = nil
end
local function downTick(dt)
  for i = #down, 1, -1 do
    local d = down[i]
    if d.up then
      d.up = d.up - dt
      if exists(d.e) and vh.native("ENTITY::GET_ENTITY_HEALTH", d.e) == 10 then
        try("ENTITY::SET_ENTITY_HEALTH", d.e, d.hp, nil, false, false)
      end
      if d.up <= 0 then getUp(d) end
    else
      d.rest = d.rest - dt
      if d.rest <= 0 or not exists(d.e) then table.remove(down, i) end
    end
  end
end

local shopIn = 10
local function hitShop()
  local a = between(0, 2 * math.pi)
  local from = plus(me.pos, 0, 0, between(0.5, 2.5))
  local at = probe(from, plus(from, math.cos(a) * 45, math.sin(a) * 45, 0), 17, me.car or me.ped)
  if not at or dist2(at, me.pos) < 16 ^ 2 then return end
  for _, ped in ipairs(nearby(NEAR_PEDS, me.ped, -1)) do if dist2(coords(ped), at) < 8 ^ 2 then return end end
  at = plus(at, -math.cos(a) * 0.4, -math.sin(a) * 0.4, 0)
  try("FIRE::ADD_EXPLOSION", at, 0, 0.25, false, true, 0.0)
end

local life, hurtIn = nil, 0
local function drain(dt, c, p)
  if cfg.hurt ~= "Yes" or not c.drain or me.car or me.dead or me.expo < 0.7 then life = nil return end
  local hp = vh.native("ENTITY::GET_ENTITY_HEALTH", me.ped)
  local max = vh.native("ENTITY::GET_ENTITY_MAX_HEALTH", me.ped, false)
  local floor = prog.cat == 5 and 0 or math.floor(max * 0.2)
  if hp <= floor then life = nil return end
  if not life or hp < life or hp > life + max * 0.1 then life = hp end
  life = math.max(floor, life - max * c.drain * p * clamp(wind.eff / c.gale, 0, 1.2) * dt)
  hurtIn = hurtIn - dt
  if hurtIn > 0 or math.floor(life) >= hp then return end
  hurtIn = 4
  try("ENTITY::SET_ENTITY_HEALTH", me.ped, math.floor(life), nil, false, false)
end

local function onGust()
  local c, p = cat(), power()
  if step().phase ~= "pared" or p == 0 then return end
  for _, x in ipairs(cars) do batter(x.e, x.expo, c, p) end
  if me.car and not me.fly then batter(me.car, me.expo, c, p) end
  if c.fall > 0 then
    for _, ped in ipairs(nearby(NEAR_PEDS, me.ped, -1)) do
      if ped ~= me.ped and math.random() < c.fall * p then
        local pos = coords(ped)
        if dist2(pos, me.pos) < 45 ^ 2 and exposure(ped, pos, 1.2) > 0.3 then knock(ped, c) end
      end
    end
  end
  if not me.car and me.expo > 0.3 then me.shove = ({0, 1.5, 3, 5.5, 8.5})[prog.cat] * p * me.expo end
end

local tx, ty = 0, 0
local function windTick(dt)
  local s = step()
  local dx, dy = me.pos.x - prog.x, me.pos.y - prog.y
  local r = math.max(1, math.sqrt(dx * dx + dy * dy))
  local goal = s.phase == "ojo" and 0 or S.gale(math.max(r, S.EYE))
  wind.cur = wind.cur + (goal - wind.cur) * math.min(1, dt / (s.phase == "ojo" and 5 or 9))
  if goal == 0 and wind.cur < 1 then wind.cur = 0 end
  wind.age, wind.nextIn = wind.age + dt, wind.nextIn - dt
  if wind.nextIn <= 0 then
    wind.nextIn, wind.age, wind.hold, wind.peak = between(3, 8), 0, between(0.8, 2.2), between(0.15, 0.35)
    if goal > 15 then onGust() end
  end
  local g = wind.age < 0.6 and wind.age / 0.6 or wind.age < 0.6 + wind.hold and 1 or
    math.max(0, 1 - (wind.age - 0.6 - wind.hold) / 1.5)
  wind.gust = wind.peak * g
  wind.eff = wind.cur * (1 + wind.gust)

  local a = math.atan(dy, dx) + math.rad(110) + 0.25 * math.sin(clock / 11)
  wind.x, wind.y = math.cos(a), math.sin(a)
end
local function shoveCar(e, expo, dt, share, v)
  local speed = vh.native("ENTITY::GET_ENTITY_SPEED", e)
  if try("ENTITY::IS_ENTITY_IN_WATER", e) then
    local dv = DRAG_CAR * wind.eff ^ 2 * expo * math.max(0, 1 - speed / (wind.eff * 0.3)) * share * dt
    return push(e, wind.x * dv, wind.y * dv, 0, not v and prog.cat >= 3 and wind.gust > 0.2 and 0.5 or 0)
  end

  local along = v and v.x * wind.x + v.y * wind.y or speed
  local slack = clamp(1 - along / math.max(wind.eff * 0.35, 1), 0, 1.15)
  local f = vh.native("ENTITY::GET_ENTITY_FORWARD_VECTOR", e)
  local side = 0.55 + 0.45 * math.abs(f.x * wind.y - f.y * wind.x)
  local acc = DRAG_CAR * wind.eff ^ 2 * expo * side * slack * slack * share
  if acc < 1.5 then return end
  local dv = acc * dt
  local tip = prog.cat >= 4 and wind.gust > 0.2
  push(e, wind.x * dv, wind.y * dv, tip and dv * 0.35 or 0, tip and 0.6 or 0)
end

function me.track(dt)
  if not me.car or not exists(me.car) then me.v, me.was, me.wet, me.air = nil, nil, nil, 0 return end
  local p = coords(me.car)
  if me.was and me.was.e == me.car then
    local w = me.was
    local x, y, z = (p.x - w.x) / dt, (p.y - w.y) / dt, (p.z - w.z) / dt
    if x * x + y * y + z * z < 150 ^ 2 then
      local v = me.v or {x = x, y = y, z = z}
      me.v = {x = v.x + (x - v.x) * 0.4, y = v.y + (y - v.y) * 0.4, z = v.z + (z - v.z) * 0.4}
    end
  else
    me.v, me.wet = {x = 0, y = 0, z = 0}, nil
  end
  me.was = {e = me.car, x = p.x, y = p.y, z = p.z}
  if try("ENTITY::IS_ENTITY_IN_WATER", me.car) then me.wet = clock end
  me.air = vh.native("ENTITY::IS_ENTITY_IN_AIR", me.car) and (me.air or 0) + dt or 0
  S.boat = me.wet ~= nil and clock - me.wet < 8

  if S.boat and not me.fly and me.v.z > 6 then
    local dv = math.min(me.v.z - 6, 40 * dt)
    push(me.car, 0, 0, -dv)
    me.v.z = me.v.z - dv
  end
end
local function pushAll(dt)
  local p = power()
  if p == 0 or wind.eff < 20 then return end
  for _, x in ipairs(cars) do if exists(x.e) then shoveCar(x.e, x.expo, dt, p) end end
  loose.blow(dt, p)
  for _, d in ipairs(down) do
    if d.up and exists(d.e) then
      local dv = DRAG_BODY * wind.eff ^ 2 * 0.35 * dt
      push(d.e, wind.x * dv, wind.y * dv, 0)
    end
  end
  if me.dead then return end
  if me.car then
    if me.air > 4 then

      local k = math.min(1, dt * 3)
      tx, ty = tx + (between(-1, 1) - tx) * k, ty + (between(-1, 1) - ty) * k
      local acc = DRAG_CAR * wind.eff ^ 2 * p * dt * math.min(1, (me.air - 4) / 10)
      local x, y = (wind.x * 0.3 + tx * 1.6) * acc, (wind.y * 0.3 + ty * 1.6) * acc
      local v2 = me.v.x ^ 2 + me.v.y ^ 2
      local back = v2 > 25 and math.min(0, x * me.v.x + y * me.v.y) / v2 or 0
      push(me.car, x - me.v.x * back, y - me.v.y * back, 0)
    elseif me.fly then
    elseif S.boat then
      if me.air == 0 then shoveCar(me.car, me.expo, dt, p * 0.6, me.v) end
    elseif me.air == 0 then
      shoveCar(me.car, me.expo, dt, p * 1.25, me.v)
    end
  elseif me.expo > 0.3 then
    local dv = DRAG_BODY * wind.eff ^ 2 * 0.25 * me.expo * p * dt
    if me.shove then
      local part = math.min(me.shove, math.max(me.shove, 1) * dt * 4)
      dv, me.shove = dv + part, me.shove > 0.05 and me.shove - part or nil
    end
    push(me.ped, wind.x * dv, wind.y * dv, 0)
  end
end

local flickers = {}
function H.lightning(close)
  if not me.pos or math.random() < 0.2 then return try("MISC::FORCE_LIGHTNING_FLASH") end
  local a, d = between(0, 2 * math.pi), close and between(70, 500) or between(200, 1100)
  try("MISC::_FORCE_LIGHTNING_FLASH_AT_COORDS", plus(me.pos, math.cos(a) * d, math.sin(a) * d, 0))
  local t = 0
  for _ = 1, math.random(0, 2) do t = t + between(0.09, 0.28) flickers[#flickers + 1] = t end
end
local function flickerTick(dt)
  for i = #flickers, 1, -1 do
    flickers[i] = flickers[i] - dt
    if flickers[i] <= 0 then table.remove(flickers, i) try("MISC::FORCE_LIGHTNING_FLASH") end
  end
end

local wet, puddle, wetOn = 0, 0, false
local function wetTick(dt)
  local goal = cfg.spray == "Yes" and cfg.on == "Yes" and want and not foreign and WET[step().w]
  local g1, g2 = goal and goal[1] or 0, goal and goal[2] or 0
  local up, dry = dt / 45, dt / 200
  wet = g1 > wet and math.min(g1, wet + up) or math.max(g1, wet - dry)
  puddle = g2 > puddle and math.min(g2, puddle + up) or math.max(g2, puddle - dry)
  if wet > 0 and not foreign then
    wetOn = true
    try(WETNESS, wet + 0.0)
    try(PUDDLES, puddle + 0.0)
  elseif wetOn then
    H.dry()
  end
end
function H.dry()
  if wetOn then try(WETNESS_CLEAR) try(PUDDLES_CLEAR) end
  wet, puddle, wetOn = 0, 0, false
end
local mist, mistCar = {}, nil
local function mistOff()
  for _, h in ipairs(mist) do try("GRAPHICS::STOP_PARTICLE_FX_LOOPED", h, false) end
  mist, mistCar = {}, nil
end
local function mistTick()
  local on = cfg.mist == "Yes" and wet > 0.7 and me.car and not me.dead
    and vh.native("ENTITY::GET_ENTITY_SPEED", me.car) > 13 and not vh.native("ENTITY::IS_ENTITY_IN_AIR", me.car)
  if mistCar and (not on or mistCar ~= me.car) then mistOff() end
  if not on or mistCar then return end
  local core = vh.joaat("core")
  if not try("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", core) then return try("STREAMING::REQUEST_NAMED_PTFX_ASSET", core) end
  mistCar = me.car
  for _, x in ipairs({-0.75, 0.75}) do
    try("GRAPHICS::USE_PARTICLE_FX_ASSET", core)
    local h = try(FX_ON_ENTITY, vh.joaat("veh_engine_smoke_heli"), me.car, vec(x, -1.9, -0.45), vec(0, 0, 0), 0.3,
      false, false, false, false, 0)
    if h and h & 0xFFFFFFFF > 0 then mist[#mist + 1] = h & 0xFFFFFFFF end
  end
end

local rainNow
local function setRain(name)
  if name == rainNow then return end
  rainNow = name
  if name then try("GRAPHICS::SET_TRANSITION_TIMECYCLE_MODIFIER", vh.joaat(name), 8.0) else try("GRAPHICS::CLEAR_TIMECYCLE_MODIFIER") end
end
local sea = 0
local function setSea(v)
  if v ~= sea then sea = v try(SEA_OFFSET, v + 0.0) end
end

local coast = {wet = {}, share = 0, onshore = 0, k = 0}
function coast.water(x, y)
  local buf = coast.buf or vh.buffer(16)
  coast.buf = buf
  buf:set_f32(0, 0)
  local found = try("WATER::GET_WATER_HEIGHT_NO_WAVES", vec(x, y, 0), buf)
  if not found or found == 0 then return nil end
  local h = buf:f32(0)
  if h ~= h or math.abs(h) > 500 or probe(vec(x, y, h + 60), vec(x, y, h + 0.3), 1, me.car or me.ped) then return nil end
  return h
end
function S.real(x, y)
  if not me.pos or (x - me.pos.x) ^ 2 + (y - me.pos.y) ^ 2 > 900 ^ 2 then return nil end
  return coast.water(x, y) == nil
end
function coast.tick()
  coast.k = coast.k % 16 + 1
  local a, d = coast.k * math.pi / 4, coast.k <= 8 and 90 or 260
  coast.wet[coast.k] = coast.water(me.pos.x + math.cos(a) * d, me.pos.y + math.sin(a) * d) ~= nil
  local n, sum = 0, 0
  for k = 1, 16 do
    if coast.wet[k] then n, sum = n + 1, sum - (math.cos(k * math.pi / 4) * wind.x + math.sin(k * math.pi / 4) * wind.y) end
  end
  coast.share, coast.onshore = n / 16, clamp(sum / 5, -1, 1)
end

function coast.goal(s, c)
  local k = ({pared = 1, ojo = 0.8})[s.phase] or ({[2] = 0.15, [3] = 0.35, [7] = 0.3})[idx] or 0

  if cfg.tide ~= "Yes" or S.boat or coast.share == 1 then return 0 end
  if coast.share == 0 then return c.surge * k * 0.25 end
  return c.surge * k * (0.25 + (coast.onshore >= 0 and 0.75 or 0.85) * coast.onshore)
end

local SMOKE_AT = 0x98DF1D7AC33CD18C
local spout = {nextIn = 25}
function spout.off()
  for _, h in ipairs(spout.fx or {}) do try("GRAPHICS::STOP_PARTICLE_FX_LOOPED", h, false) end
  spout.fx, spout.at = nil, nil
end
function spout.at_level(i)
  if i > 16 then return plus(spout.at, 0, 0, 1) end
  local tau = 2 * math.pi
  local up = (1 - math.cos(clock * 0.5 + i * tau / 16)) / 2
  local r, a = 1.5 + 7 * up * up, clock * 1.8 + i * tau * 7 / 16 + up * math.pi
  local lean = 5 * up * up
  return plus(spout.at, math.cos(a) * r + wind.x * lean, math.sin(a) * r + wind.y * lean, 1 + 53 * up)
end
function spout.start()
  for _ = 1, 6 do
    local a, d = between(0, 2 * math.pi), between(110, 240)
    local x, y = me.pos.x + math.cos(a) * d, me.pos.y + math.sin(a) * d
    local h = coast.water(x, y)
    if h then
      local core = vh.joaat("core")
      if not try("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", core) then try("STREAMING::REQUEST_NAMED_PTFX_ASSET", core) return end
      spout.at, spout.fx, spout.life, spout.look = vec(x, y, h), {}, between(45, 75), 1
      for i = 1, 17 do
        try("GRAPHICS::USE_PARTICLE_FX_ASSET", core)
        local f = try(SMOKE_AT, vh.joaat("veh_engine_smoke_heli"), spout.at_level(i), vec(0, 0, 0), i > 16 and 3.5 or 2.5,
          false, false, false, false, 0)
        if f and f & 0xFFFFFFFF > 0 then spout.fx[#spout.fx + 1] = f & 0xFFFFFFFF end
      end
      if #spout.fx < 9 then vh.log("doesn't work here: the waterspout's funnel can't be drawn, removed") return spout.off() end
      vh.log("waterspout at " .. math.floor(d) .. " m")
      return
    end
  end
end
function spout.slow(dt)
  local allowed = cfg.spouts == "Yes" and prog.cat >= 2 and cfg.damage ~= "None" and coast.share > 0.15 and idx ~= 1 and idx ~= 5 and idx ~= 8
  if not spout.at then
    spout.nextIn = spout.nextIn - (allowed and dt or 0)
    if spout.nextIn <= 0 then spout.nextIn = between(50, 110) spout.start() end
    return
  end
  spout.life, spout.look = spout.life - dt, spout.look - dt
  if spout.look <= 0 then
    spout.look = 1
    if not coast.water(spout.at.x, spout.at.y) then spout.life = 0 end
  end
  if spout.life <= 0 or not allowed or dist2(spout.at, me.pos) > 500 ^ 2 then spout.off() end
end
function spout.pull(e, dt, mine)
  local p = coords(e)
  local dx, dy = p.x - spout.at.x, p.y - spout.at.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d > 28 or d < 0.5 or p.z > spout.at.z + 30 then return end
  local k = (1 - d / 28) * dt * power() * (mine and 0.35 or 1)
  push(e, (-dy * 14 - dx * 6) / d * k, (dx * 14 - dy * 6) / d * k, not mine and d < 12 and p.z < spout.at.z + 5 and 13 * k or 0)
end
function spout.fast(dt)
  if not spout.at then return end
  spout.at = plus(spout.at, wind.x * 5 * dt, wind.y * 5 * dt, 0)
  for i, h in ipairs(spout.fx) do try("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", h, spout.at_level(i), vec(0, 0, 0)) end
  if power() == 0 then return end
  for _, x in ipairs(cars) do if exists(x.e) then spout.pull(x.e, dt) end end
  if me.car and not me.fly and not (S.boat and me.air > 0) then spout.pull(me.car, dt, true) end
end

local playing8, soundIn, soundTurn = {}, 0, 0
local function play(file, volume)
  local good, id = pcall(vh.audio.play, file, {volume = volume})
  return good and id or nil
end
local function loudness()
  local v = clamp((wind.eff - 6) / 80, 0, 1) ^ 0.9
  return clamp(v * (me.expo < 0.3 and 0.35 or 1) * (me.car and 0.6 or 1), 0, 1)
end
local function soundTick(dt)
  local v = cfg.sound == "Yes" and active() and loudness() or 0
  for i = #playing8, 1, -1 do
    local x = playing8[i]
    if vh.audio.playing(x.id) then vh.audio.volume(x.id, v * x.k) else table.remove(playing8, i) end
  end
  soundIn = soundIn - dt
  if v <= 0.01 or soundIn > 0 or #playing8 > 8 then return end
  soundIn, soundTurn = 6, soundTurn % 2 + 1
  local function add(file, k)
    local id = play(file, v * k)
    if id then playing8[#playing8 + 1] = {id = id, k = k} end
  end
  add("viento" .. soundTurn .. ".wav", 0.9)
  if coast.share > 0 then add("mar.wav", clamp(0.35 + coast.share, 0, 1)) end
  if wind.cur > 40 then add("aullido.wav", clamp((wind.cur - 40) / 30, 0.15, 0.8)) end
end
local function soundOff()
  for _, x in ipairs(playing8) do vh.audio.stop(x.id) end
  playing8, soundIn = {}, 0
end

do
local BOLD, PLAIN = vh.font("Inter_600SemiBold.ttf", 600) or 0, vh.font("Inter_400Regular.ttf", 400) or 0
local ICON = {}
for _, name in ipairs({"nube", "lluvia", "tormenta", "huracan", "sol", "punto", "clima", "cielo"}) do ICON[name] = vh.texture(name .. ".png") end
local appIcon
local appLayer, alertLayer, inApp, alertSeen
vh.phone.is_open()
vh.phone.selected_app()

local function mmss(t) return string.format("%d:%02d", t // 60, math.floor(t % 60)) end
local metric
local function far(m)
  m = metric() and m / 1000 or m / 1609.34
  return string.format("%.1f", m) .. (metric() and " km" or " mi")
end
local function status()
  local list, phase = S.ahead(), step().phase
  if phase == "llegada" then
    local t = S.eta()
    if t then return "Arrives in", mmss(t) end
    local _, _, miss = S.rel()
    return "Will pass at", far(miss)
  end
  if phase == "salida" then return "Now", "Moving away" end
  if phase == "ojo" then return "Back in", mmss(list[2] and list[2].t or 0) end
  for _, x in ipairs(list) do if x.i == 7 or x.i == 8 or x.i == 0 then return "Ends in", mmss(x.t) end end
  return "Now", "Over you"
end
local function where()
  local px, py = S.you()
  return far((S.rel(px, py))) .. " " .. S.compass(prog.x - px, prog.y - py), S.compass(math.cos(prog.goal), math.sin(prog.goal))
end
function H.where()
  local a, b = where()
  return "It's " .. a .. " and heading to the " .. b .. ", " .. (prog.overLand and "over land" or "over the sea")
end
local function clockAt(t)
  local m = (vh.native("CLOCK::GET_CLOCK_HOURS") * 60 + vh.native("CLOCK::GET_CLOCK_MINUTES") + math.floor(t / 5)) % 1440
  return string.format("%d:%02d", m // 60, m % 60)
end
local STEP_ICON = {AM_Overcast = "nube", AM_HeavyRain = "lluvia", AM_Tropical_Storm = "tormenta", AM_Hurricane = "huracan",
  AM_Rain = "lluvia"}
local function image(id, x, y, h, w) if id then vh.draw.image(id, x - (w or h * 2) / 2, y, w or h * 2, h) end end

local USE_METRIC, TEMPERATURE = 0x45ADEEF5A743238A, 0x5071F60BB354A77E
function metric()
  if cfg.units ~= "Same as the game" then return cfg.units == "km/h" end
  local r = try(USE_METRIC)
  return r == nil or (r ~= false and r ~= 0)
end
local function temperature()
  local t = try(TEMPERATURE, want, true)
  if type(t) ~= "number" or t ~= t or t < -60 or t > 140 then return nil end
  return math.floor(t + 0.5)
end
local function phaseName()
  return ({llegada = prog.threat and "Hurricane on the way" or "Hurricane nearby", pared = "Hurricane, category " .. prog.cat, ojo = "Eye of the hurricane",
    salida = "The hurricane is moving away"})[step().phase]
end
local function windText() return metric() and cat().kmh or cat().mph end
local function recordApp()
  local layer = vh.layer_begin(appLayer)
  if not layer then return end
  appLayer = layer
  local d, white = vh.draw, 0xFFFFFFFF

  local degrees = temperature()
  if ICON.cielo and degrees then
    d.image(ICON.cielo, 0, 0.079, 1, 0.283)
    d.text("Now", 0.045, 0.104, 0.027, white, 0, PLAIN)
    d.text(degrees .. "°", 0.039, 0.127, 0.143, white, 0, PLAIN)
    d.text(phaseName(), 0.045, 0.297, 0.027, white, 0, PLAIN)
    image(ICON.huracan, 0.785, 0.142, 0.145)
  end
  d.gradient(0, 0.362, 1, 0.638, 0x0D6A9EFF, 0x00498AFF)
  local km = metric()
  for i, a in ipairs(S.ahead()) do
    if i > 5 then break end
    local s = prog.steps[a.i] or {}
    local x = 0.045 + 0.1835 * (i - 1)
    d.gradient(x, 0.378, 0.168, 0.21, 0x0F6BA0FF, 0x1279A8FF, false, 0.008)
    d.text(clockAt(a.t), x + 0.084, 0.391, 0.026, white, 1, BOLD)
    image(ICON[STEP_ICON[s.w] or "sol"], x + 0.084, 0.435, 0.062)
    d.text(tostring(math.floor((s.gale or 0) * (km and 3.6 or 2.237) + 0.5)), x + 0.084, 0.518, 0.027, white, 1, BOLD)
    d.text(km and "km/h" or "mph", x + 0.084, 0.549, 0.018, 0xFFFFFFD0, 1, PLAIN)
  end
  d.gradient(0.045, 0.603, 0.902, 0.064, 0x0D7AA8FF, 0x0B74A5FF, false, 0.008)
  d.text("Hurricane warning", 0.496, 0.619, 0.029, white, 1, BOLD)
  d.gradient(0.045, 0.667, 0.902, 0.115, 0x04649BFF, 0x015E95FF, false, 0.008)
  local function row(y, name, value)
    d.text(name, 0.085, y, 0.028, white, 0, PLAIN)
    d.text(value, 0.9, y, 0.028, white, 2, BOLD)
  end
  row(0.679, "Category", tostring(prog.cat))
  image(ICON.huracan, 0.78, 0.672, 0.042)
  row(0.734, status())
  d.gradient(0.045, 0.795, 0.902, 0.168, 0x04649BFF, 0x015E95FF, false, 0.008)
  local place, heading = where()
  row(0.809, "Wind", windText())
  row(0.862, "Eye", place)
  row(0.915, "Heading", "To the " .. heading)
  vh.layer_end()
end

local EXPECT = {
  {"Branches and light objects fly.", "Walking and driving are hard."},
  {"Flying objects and broken windows.", "Driving is very dangerous."},
  {"Broken glass, people falling.", "The wind moves cars."},
  {"Cars dragged or flipped over.", "Signs, poles and glass come down."},
  {"Near total destruction outside.", "Being outside can kill you."},
}
local TODO = {"• Get inside a building.", "• Stay away from cars and windows.", "• Stay away from the sea.",
  "• Don't go out, fly, sail or drive.", "• Don't go out in the eye: 2 minutes", "   of calm, then the hurricane returns."}
local function gameIcon()
  if not appIcon then
    local good, id = pcall(vh.texture, "game-picture:#45259314ED0862B0")
    appIcon = good and id or nil
  end
  return appIcon or ICON.clima
end
local function recordAlert()
  local layer = vh.layer_begin(alertLayer)
  if not layer then return end
  alertLayer = layer
  local d, c, white, soft = vh.draw, cat(), 0xFFFFFFFF, 0xFFFFFFB8
  d.gradient(0, 0, 1, 1, 0x6E1420FF, 0x15141AFF)
  d.rect(0, 0, 1, 0.008, c.color)
  image(gameIcon(), 0.105, 0.036, 0.036)
  d.text("Weather", 0.165, 0.039, 0.026, white, 0, BOLD)
  image(ICON.huracan, 0.5, 0.088, 0.115)
  d.text("HURRICANE WARNING", 0.5, 0.21, 0.038, white, 1, BOLD)
  d.gradient(0.29, 0.263, 0.42, 0.044, c.color, c.color, false, 0.022)
  d.text("Category " .. prog.cat, 0.5, 0.271, 0.028, 0x15141AFF, 1, BOLD)
  local function panel(y, h) d.gradient(0.06, y, 0.88, h, 0xFFFFFF1C, 0xFFFFFF14, false, 0.012) end
  local function row(y, name, value)
    d.text(name, 0.1, y, 0.025, soft, 0, PLAIN)
    d.text(value, 0.9, y, 0.025, white, 2, BOLD)
  end
  local place, heading = where()
  panel(0.323, 0.186)
  row(0.333, status())
  row(0.377, "Wind", windText())
  row(0.421, "Eye", place)
  row(0.465, "Heading", "To the " .. heading)
  local function block(y, title, lines, size, pitch)
    panel(y, 0.05 + pitch * #lines)
    d.text(title, 0.1, y + 0.011, 0.021, c.color, 0, BOLD)
    for i, line in ipairs(lines) do d.text(line, 0.1, y + 0.012 + pitch * i, size, white, 0, PLAIN) end
  end
  block(0.521, "WHAT TO EXPECT", EXPECT[prog.cat], 0.024, 0.031)
  block(0.645, "WHAT TO DO", TODO, 0.0205, 0.0295)
  d.gradient(0.06, 0.888, 0.88, 0.066, 0xF4F4F7FF, 0xDCDCE2FF, false, 0.033)
  d.text("Got it", 0.5, 0.905, 0.029, 0x15141AFF, 1, BOLD)
  vh.layer_end()
end

local mail, queue = nil, {}
local wrap = vh.text_style{size = 0.0185, font = PLAIN, color = 0x1C1C22FF, fit = "wrap"}

function H.lines(text)
  local room, n, x = 0.33 / 0.0185, 1, 0
  for word in text:gmatch("%S+") do
    local w = 0
    for ch in word:gmatch(utf8.charpattern) do
      w = w + (ch:find("^[ijl.,:'I]$") and 0.29 or ch:find("^[frt]$") and 0.39 or ch:find("^[mwMW]$") and 0.9 or ch:find("^%u$") and 0.72 or 0.61)
    end
    if x > 0 and x + 0.28 + w > room then n, x = n + 1, w else x = x > 0 and x + 0.28 + w or w end
  end
  return n
end
function H.message(text, seconds, open)
  if cfg.notes ~= "Yes" then return end
  if mail and not open then
    queue[#queue + 1] = {text, seconds}
    if #queue > 3 then table.remove(queue, 1) end
    return
  end
  mail = {text = text, lines = H.lines(text), left = seconds, age = 0, open = open}
  if cfg.sound == "Yes" then play("mensaje.wav", open and 0.5 or 0.3) end
end
function H.mailTick(dt)
  if not mail and queue[1] then H.message(table.unpack(table.remove(queue, 1))) end
  if not mail then return end
  mail.age, mail.left = mail.age + dt, mail.left - dt
  if vh.phone.is_open() or cfg.notes ~= "Yes" then mail, queue = nil, {} return end
  if mail.left <= 0 then mail = nil return end
  if not playing() then return end
  local w, h = vh.screen()
  if not w then return end
  local k = clamp(math.min(mail.age, mail.left) / 0.25, 0, 1)
  local function fade(color) return color & 0xFFFFFF00 | math.floor((color & 0xFF) * k) end
  local d, u = vh.draw, h / w
  local bw, bh = 0.36 * u, 0.0432 + 0.0224 * math.max(2, mail.lines)
  local x, y = 1 - 0.04 * u - bw + (1 - k) * 0.03 * u, 0.9 - bh
  d.gradient(x, y, bw, bh, fade(0xF6F6F9F2), fade(0xE6E6ECF2), false, 0.016)
  d.image(gameIcon(), x - 0.056 * u, y + bh - 0.046, 0.046 * u, 0.046, k)
  if ICON.punto then d.image(ICON.punto, x - 0.022 * u, y + bh - 0.05, 0.016 * u, 0.016, k) end
  d.text("Weather", x + 0.015 * u, y + 0.01, 0.018, fade(0x1C1C22FF), 0, BOLD)
  if wrap and k == 1 then d.text_styled(mail.text, x + 0.015 * u, y + 0.034, bw - 0.03 * u, 0, wrap) end
end
function H.alert(why)
  alertSeen = false
  vh.log("hurricane alert, category " .. prog.cat)
  local t = S.eta()
  H.message((why or "Hurricane warning, category " .. prog.cat) .. (t and ". Arrives in " .. (t < 90 and "a minute."
    or math.floor(t / 60 + 0.5) .. " minutes.") or "."), 10, true)
end
function H.phoneSelect(_, e)
  if type(e) ~= "table" then return end
  alertSeen = true
  inApp = e.focused == WEATHER_APP and (inApp or e.item == HOME_TILE)
end

local held = true
H.swallow = 0
local function closing(dt, up)
  if not up and H.swallow <= 0 then held = true return end
  H.swallow = H.swallow - dt
  local pad = vh.pad()
  local now = pad and (pad.a or pad.b) or vh.key_down("ENTER") or vh.key_down("BACK") or false
  if up or now then for _, what in ipairs({"pad", "ENTER", "BACK"}) do vh.block_input(what) end end
  if up and now and not held then alertSeen, H.swallow = true, 1 end
  if not now and not up then H.swallow = 0 end
  held = now
end
local recordIn = 0
function H.phoneTick(dt)
  local layer
  if active() and vh.phone.is_open() then
    if vh.phone.selected_app() ~= WEATHER_APP then inApp = false end
    if inApp and try("PAD::IS_CONTROL_JUST_PRESSED", 0, vh.joaat("INPUT_GAME_MENU_CANCEL")) then inApp = false end
    recordIn = recordIn - dt
    local again = recordIn <= 0
    if again then recordIn = 1 end
    if inApp then
      if again or H.shown ~= appLayer or not appLayer then recordApp() end
      layer = appLayer
    elseif alertSeen == false and step().phase ~= "salida" then
      if again or H.shown ~= alertLayer or not alertLayer then recordAlert() end
      layer = alertLayer
    end
  else
    inApp = false
    if H.shown and H.shown == alertLayer and not vh.phone.is_open() then alertSeen = true end
  end
  closing(dt, layer ~= nil and layer == alertLayer)
  if layer == H.shown then return end
  if layer then vh.phone.show(layer) else vh.phone.hide() end
  H.shown = layer
end

local labels = {}
function H.clearLabels()
  for _, l in ipairs(labels) do vh.text_label_clear(l) end
  labels = {}
end
function H.setLabels()
  local s = step()
  if labels.step == s then return end
  H.clearLabels()
  labels.step = s
  local text = phaseName()
  for _, id in ipairs({WEATHER_NAME, WEATHER_NAME_NIGHT}) do
    local key = try(id, hashOf(s.w)) or 0
    if key ~= 0 and not vh.text_label_get(key) then key = key & 0xFFFFFFFF end
    if key ~= 0 and vh.text_label_get(key) and labels[1] ~= key then
      vh.text_label(key, text)
      labels[#labels + 1] = key
    end
  end
end
end

local running = false
local mark
local MARK_COLOUR = {"yellow", "gold", "orange", "red", "purple"}
local function markTick()
  if cfg.marker ~= "Yes" then return H.unmark() end
  local at = vec(prog.x, prog.y, 0)
  if mark then return vh.marker_move(mark, at) end
  mark = vh.marker_add(at, "objective")
  if not mark then return end
  vh.marker_colour(mark, MARK_COLOUR[prog.cat])
  vh.text_label("STORMVI_HURACAN", "Hurricane, category " .. prog.cat)
  vh.marker_name(mark, "STORMVI_HURACAN")
end
function H.unmark()
  if mark then vh.marker_remove(mark) vh.text_label_clear("STORMVI_HURACAN") mark = nil end
end
local function calm()
  for _, x in ipairs(props) do loose.drop(x) end
  for _, d in ipairs(down) do getUp(d) end
  cars, props, down, loose.seen = {}, {}, {}, {}
end
local function endHurricane()
  if not running then return end
  running = false
  me.v, me.was, me.wet, me.air, S.boat = nil, nil, nil, 0, nil
  calm()
  spout.off()
  H.unmark()
  soundOff()
  setRain(nil)
  setSea(0)
  H.clearLabels()
  flickers = {}
  wind.cur, wind.eff, wind.engine = 0, 0, -1
  if H.shown then vh.phone.hide() H.shown = nil end
  if want and not foreign then extrasOn() end
end
function H.stop()
  endHurricane()
  mistOff()
  H.dry()
end
function H.changed(key)
  if key == "damage" and cfg.damage == "None" then calm() end
  if key == "cat" or key == "marker" then H.unmark() end
  if key == "sound" and cfg.sound == "No" then soundOff() end
end

local function look()
  me.ped = vh.native("PLAYER::PLAYER_PED_ID")
  if not me.ped then return false end
  me.car = vh.native("PED::GET_VEHICLE_PED_IS_USING", me.ped, false)
  me.fly = me.car ~= nil and me.craft(me.car)
  me.pos = coords(me.ped)
  me.dead = vh.native("PED::IS_PED_DEAD_OR_DYING", me.ped, true)
  return true
end

local scanIn, expoIn = 0, 0
function H.slow(dt)
  if dt <= 0 then return end
  if #settling > 0 and playing() then loose.settle(dt) end
  if cfg.on ~= "Yes" or not want or foreign or not playing() or not look() then return mistOff() end
  wetTick(dt)
  mistTick()
  if not active() then return endHurricane() end
  running = true
  local s, c = step(), cat()
  H.setLabels()
  setRain(s.rain)
  soundTick(dt)
  downTick(dt)
  coast.tick()
  spout.slow(dt)
  markTick()
  prog.threat = S.threat()
  if cfg.extreme == "Yes" then setWaves(S.waves()) end
  local rise = coast.goal(s, c)
  setSea(rise > sea and math.min(rise, sea + 0.03 * dt) or math.max(rise, sea - 0.03 * dt))
  if cfg.extreme == "Yes" then
    local v = wind.eff < 2 and -1 or math.floor(wind.eff * 0.45)
    if me.fly then v = math.min(v, 5) end
    if v ~= wind.engine then wind.engine = v setWind(v + 0.0) end
  end
  expoIn = expoIn - dt
  if expoIn <= 0 then
    expoIn = 0.75
    me.expo = exposure(me.car or me.ped, me.pos, me.car and 2.6 or 1.1)
  end
  if s.phase ~= "pared" or power() == 0 then
    if #cars + #props + #down > 0 and s.phase ~= "salida" then calm() end
    return
  end
  drain(dt, c, power())
  refresh(cars, dt)
  loose.tick(dt)
  if me.car and not me.fly then try("PHYSICS::ACTIVATE_PHYSICS", me.car) end
  scanIn = scanIn - dt
  if scanIn <= 0 then
    scanIn = 1
    for _, v in ipairs(nearby(NEAR_CARS, me.ped)) do if v ~= me.car then track(cars, v, 16, 2.6) end end
  end
  if c.shop and cfg.shops == "Yes" and cfg.damage == "Realistic" then
    shopIn = shopIn - dt
    if shopIn <= 0 then shopIn = between(c.shop[1], c.shop[2]) hitShop() end
  end
end
function H.fast()
  local now = vh.game_time()
  local dt = last50 and clamp((now - last50) / 1000, 0, 0.1) or 0
  last50 = now
  if dt == 0 then return end
  flickerTick(dt)
  if not running or not active() or not me.pos then return end
  clock = clock + dt
  windTick(dt)
  me.track(dt)
  pushAll(dt)
  spout.fast(dt)
end
local lastFrame
function H.frame()
  local now = vh.game_time()
  local dt = lastFrame and clamp((now - lastFrame) / 1000, 0, 0.5) or 0
  lastFrame = now
  H.mailTick(dt)
  if not active() then
    if H.shown or H.swallow > 0 then H.phoneTick(dt) end
    return
  end
  H.phoneTick(dt)
  if step().phase ~= "llegada" or idx >= 3 then
    local c = cat()
    vh.native("VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", c.traffic)
    vh.native("VEHICLE::SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", c.traffic)
    vh.native("PED::SET_PED_DENSITY_MULTIPLIER_THIS_FRAME", c.people)
    vh.native("PED::SET_SCENARIO_PED_DENSITY_MULTIPLIER_THIS_FRAME", c.people)
  end
end

math.randomseed(vh.ticks())
restore()

local function guard(what, f)
  local told = {}
  return function(...)
    local good, why = pcall(f, ...)
    why = tostring(why)
    if not good and not told[why] then told[why] = true vh.log("error in " .. what .. ": " .. why) end
  end
end
local slow = guard("the effects", H.slow)
local last
vh.every(250, function()
  local now = vh.game_time()
  local dt = last and math.max(0, math.min((now - last) / 1000, 1)) or 0
  last = now
  if cfg.on == "Yes" and playing() then tick(dt) end
  slow(dt)
end)
vh.every(50, guard("the wind", H.fast))
vh.on_frame(guard("the phone", H.frame))
vh.on("phone_select", guard("the phone", H.phoneSelect))
vh.on("save_started", M.soon)
vh.on("save_done", M.soon)
vh.on_unload(function()
  if prog then save() end
  release()
  loose.landAll()
end)

onSetting = function(key, value)
  if key == "on" and value == "No" then
    release()
    vh.notify("The game takes the weather back within a minute")
  elseif key == "every" then
    roll()
    if due then since = math.min(since, due - 180) end
  elseif key == "extreme" and want and not foreign then
    extrasOn()
  end
  H.changed(key)
end

local function force(make)
  if cfg.on ~= "Yes" then return vh.notify("Turn the mod on in its settings first") end
  begin(make())
  startStep()
end
page:action("What's the weather now?", function()
  if cfg.on ~= "Yes" then return vh.notify("The mod is off") end
  if not want then return vh.notify("The mod hasn't started yet") end
  if M.paused then return vh.notify("The hurricane is paused until the mission ends.") end
  if foreign then return vh.notify("A mission or another script has control now") end
  vh.notify(string.format("%s, %d more min", step().name, math.ceil(left / 60)))
end)
page:action("Change the weather now", function()
  force(normalProgram)
  if cfg.on == "Yes" then vh.notify("Changing to: " .. step().name) end
end)
page:action("Start a storm", function() force(stormProgram) end)
local forcedCat = 1
page:choice("Hurricane category", {"Random", "1", "2", "3", "4", "5"}, forcedCat, function(i) forcedCat = i end)
page:action("Start a hurricane", function()
  if cfg.on == "Yes" and inMission() then return vh.notify("Not now: a mission is running") end
  force(function() return hurricaneProgram(forcedCat > 1 and forcedCat - 1 or nil) end)
end)
page:action("Where is the hurricane?", function()
  vh.notify(M.paused and "The hurricane is paused until the mission ends."
    or want and prog and prog.kind == "hurricane" and H.where() or "There is no hurricane")
end)
page:action("Make it change course", function()
  if not want or not prog or prog.kind ~= "hurricane" then return vh.notify("There is no hurricane") end
  S.turn()
end)
page:action("Skip to the next phase", function()
  if not want or not prog or prog.kind == "normal" then return vh.notify("There is no storm") end
  advance()
  vh.notify("Now: " .. step().name)
end)
page:action("End the storm or hurricane", function()
  if M.paused then
    M.paused, since = nil, 0
    roll()
    save()
    return vh.notify("The paused hurricane won't come back")
  end
  if not prog or prog.kind == "normal" then return vh.notify("There is no storm") end
  force(normalProgram)
  if cfg.on == "Yes" then vh.notify("Clearing up: " .. step().name) end
end)
