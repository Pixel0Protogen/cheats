-- RIVALS AI by Nightline Research (etherealhub.cc/research/rivals-ai). Apache License 2.0, keep the NOTICE file.
-- This one file gets the menu, brain and map. Press F4 in a match.
local BASE = "https://raw.githubusercontent.com/Pixel0Protogen/cheats/main/run/"
local AI, KEEP = "Nightline/rivals/ai/", "Nightline/rivals/live/"
local FILES = {
    ["rivals_ai.lua"] = {url = "rivals_ai.lua", v = "7111383b", size = 25946, parts = {25946}, keep = false},
    ["rivals_brain.lua"] = {url = "rivals_brain.lua", v = "448c7890", size = 8241, parts = {8241}, keep = false},
    ["rivals_menu.lua"] = {url = "rivals_menu.lua", v = "1b887bd0", size = 14073, parts = {14073}, keep = false},
    ["brain.bin"] = {url = "brain.bin", v = "5712866c", size = 1056680, parts = {1056680}, keep = false},
    ["Arena.bin"] = {url = "Arena.bin", v = "2c7293b3", size = 1065157, parts = {1065157}, keep = true},
    ["Backrooms.bin"] = {url = "Backrooms.bin", v = "bcf5fbd2", size = 1138394, parts = {1138394}, keep = true},
    ["Battleground.bin"] = {url = "Battleground.bin", v = "a9e6624a", size = 6423725, parts = {6423725}, keep = true},
    ["Big Arena.bin"] = {url = "Big_Arena.bin", v = "52290db2", size = 3792786, parts = {3792786}, keep = true},
    ["Big Backrooms.bin"] = {url = "Big_Backrooms.bin", v = "edf8a552", size = 2759047, parts = {2759047}, keep = true},
    ["Big Crossroads.bin"] = {url = "Big_Crossroads.bin", v = "193f62a7", size = 42529536, parts = {20000000, 20000000, 2529536}, keep = true},
    ["Big Graveyard.bin"] = {url = "Big_Graveyard.bin", v = "62366837", size = 19505927, parts = {19505927}, keep = true},
    ["Big Onyx.bin"] = {url = "Big_Onyx.bin", v = "1cadeaf3", size = 7907073, parts = {7907073}, keep = true},
    ["Big Splash.bin"] = {url = "Big_Splash.bin", v = "a3856783", size = 30054188, parts = {20000000, 10054188}, keep = true},
    ["Big Station.bin"] = {url = "Big_Station.bin", v = "9ba9d110", size = 27884510, parts = {20000000, 7884510}, keep = true},
    ["Brawl.bin"] = {url = "Brawl.bin", v = "5ea2d061", size = 1191901, parts = {1191901}, keep = true},
    ["Bridge.bin"] = {url = "Bridge.bin", v = "9afd5cd8", size = 5827248, parts = {5827248}, keep = true},
    ["Chess.bin"] = {url = "Chess.bin", v = "16ca8af4", size = 5867182, parts = {5867182}, keep = true},
    ["Clash.bin"] = {url = "Clash.bin", v = "24a42fc3", size = 1409318, parts = {1409318}, keep = true},
    ["Construction.bin"] = {url = "Construction.bin", v = "3c8d3d93", size = 3009142, parts = {3009142}, keep = true},
    ["Crossroads.bin"] = {url = "Crossroads.bin", v = "a213fe09", size = 14807661, parts = {14807661}, keep = true},
    ["Delta.bin"] = {url = "Delta.bin", v = "c4a4a615", size = 1545078, parts = {1545078}, keep = true},
    ["Dimension.bin"] = {url = "Dimension.bin", v = "c0725888", size = 5916162, parts = {5916162}, keep = true},
    ["Docks.bin"] = {url = "Docks.bin", v = "5e654f68", size = 9022519, parts = {9022519}, keep = true},
    ["Gate.bin"] = {url = "Gate.bin", v = "77a288bd", size = 2568020, parts = {2568020}, keep = true},
    ["Graveyard.bin"] = {url = "Graveyard.bin", v = "cf842d19", size = 18584499, parts = {18584499}, keep = true},
    ["Iceberg.bin"] = {url = "Iceberg.bin", v = "56f1fda2", size = 18162775, parts = {18162775}, keep = true},
    ["Museum.bin"] = {url = "Museum.bin", v = "a6f33cc9", size = 10298736, parts = {10298736}, keep = true},
    ["Onyx.bin"] = {url = "Onyx.bin", v = "efd0194f", size = 5167330, parts = {5167330}, keep = true},
    ["Playground.bin"] = {url = "Playground.bin", v = "73fbe829", size = 2177356, parts = {2177356}, keep = true},
    ["Sandbox.bin"] = {url = "Sandbox.bin", v = "d2433d91", size = 6833280, parts = {6833280}, keep = true},
    ["Shooting Range.bin"] = {url = "Shooting_Range.bin", v = "5c19b901", size = 6841895, parts = {6841895}, keep = true},
    ["Splash.bin"] = {url = "Splash.bin", v = "58115abf", size = 9148596, parts = {9148596}, keep = true},
    ["Split.bin"] = {url = "Split.bin", v = "abbea1ba", size = 5840718, parts = {5840718}, keep = true},
    ["Station.bin"] = {url = "Station.bin", v = "f9a764c4", size = 10843178, parts = {10843178}, keep = true},
    ["Studio.bin"] = {url = "Studio.bin", v = "4a6407e2", size = 4107455, parts = {4107455}, keep = true},
    ["Village.bin"] = {url = "Village.bin", v = "3b6f9de0", size = 16026377, parts = {16026377}, keep = true},
    ["Westown.bin"] = {url = "Westown.bin", v = "b6b5c28e", size = 10400225, parts = {10400225}, keep = true},
}
local Gui = game:GetService("StarterGui")
local function tell(t) pcall(function() Gui:SetCore("SendNotification", {Title = "RIVALS AI", Text = t, Duration = 6}) end) end
if game.GameId ~= 6035872082 then tell("Join RIVALS first, then run this again.") return end

local canSave = pcall(function()
    for _, d in ipairs({"Nightline", "Nightline/rivals", "Nightline/rivals/live", "Nightline/rivals/ai"}) do if not isfolder(d) then makefolder(d) end end
end)

-- one web file. Some executors change raw data in game:HttpGet, so the size is checked and request is the second try
local function get(url, size)
    local web = request or http_request or (syn and syn.request)
    for try = 1, 3 do
        local ok, d = pcall(function() return game:HttpGet(url) end)
        if ok and type(d) == "string" and #d == size then return d end
        if web then
            local ok2, r = pcall(web, {Url = url, Method = "GET"})
            if ok2 and type(r) == "table" and type(r.Body) == "string" and #r.Body == size then return r.Body end
        end
        task.wait(try)
    end
    return nil
end

local busy, lastName, lastData = {}, nil, nil
local function fetch(name)
    local f = FILES[name]
    if not f then return nil end
    while busy[name] do task.wait(.1) end
    if lastName == name then return lastData end
    busy[name] = true
    local ok, data = pcall(function()
        if f.keep and canSave and isfile(KEEP .. name) then
            local d = readfile(KEEP .. name)
            if #d == f.size then return d end
        end
        if f.keep then tell(("Downloading %s (%.0f MB). Only the first time."):format((name:gsub("%.bin$", "")), math.max(f.size / 1e6, 1))) end
        local out = {}
        for i, size in ipairs(f.parts) do
            out[i] = get(BASE .. f.url .. (#f.parts > 1 and "." .. i or "") .. "?v=" .. f.v, size)
            if not out[i] then return nil end
        end
        local d = table.concat(out)
        if f.keep and canSave then pcall(writefile, KEEP .. name, d) end
        return d
    end)
    if ok and data then lastName, lastData = name, data end
    busy[name] = nil
    return ok and data or nil
end

local code = [==[
--[[ Nightline Research - RIVALS AI
     etherealhub.cc/research
     F4 starts and stops it, F6 unloads, RightShift opens the menu.
     Apache License 2.0, keep the NOTICE file. ]]

local mode = ... -- "plain" skips the menu
if getgenv().NLRivalsAI then getgenv().NLRivalsAI.unload() end

local Players, RunService, UIS, _Http =
	game:GetService("Players"), game:GetService("RunService"),
	game:GetService("UserInputService"), game:GetService("HttpService")
local me, cam, DIR = Players.LocalPlayer, workspace.CurrentCamera, "Nightline/rivals/ai/"
local Brain = loadstring(readfile("Nightline/rivals_brain.lua"))()
local info = Brain.load(readfile(DIR .. "brain.bin"))
local guns, DT = info.guns, 1 / 15

-- rivals_menu.lua edits opts in place
local opts = {
	aim = 1, look = 1, react = 0, err = 0, reload = 0.5,
	zoom = true, jump = true, slide = true, swap = true, target = true, text = mode == "plain",
}
local D = {
	opt = opts, gunsonly = true, on = false, heat = 0.6, held = {}, log = {},
	stats = {steps = 0, shots = 0, hits = 0, kills = 0}, cons = {},
}
getgenv().NLRivalsAI = D

local KEY = {
	W = 0x57, A = 0x41, S = 0x53, D = 0x44, Space = 0x20,
	C = 0x43, R = 0x52, ["1"] = 0x31, ["2"] = 0x32, ["3"] = 0x33,
}
local function hold(key, down)
	if (D.held[key] or false) == down then return end
	D.held[key] = down
	if key == "M1" then
		(down and mouse1press or mouse1release)()
	elseif key == "M2" then
		(down and mouse2press or mouse2release)()
	elseif down then
		keypress(KEY[key])
	else
		keyrelease(KEY[key])
	end
end

local function release()
	for key, down in D.held do if down then hold(key, false) end end
	D.turn = nil
end

local text = Drawing.new("Text")
text.Size, text.Outline, text.Color, text.Position, text.Visible = 18, true, Color3.new(1, 1, 1), Vector2.new(20, 120), opts.text
local box = Drawing.new("Square")
box.Thickness, box.Color, box.Filled, box.Visible = 2, Color3.fromRGB(255, 90, 90), false, false
local function say(msg)
	D.status = msg
	text.Visible = opts.text
	text.Text = "RIVALS AI test  round " .. info.it .. "\n" .. msg
end

-- the brain uses +z for yaw 0, +x for 90
local function look()
	local v = cam.CFrame.LookVector
	return math.atan2(v.X, v.Z), math.asin(math.clamp(v.Y, -1, 1))
end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end

local function hotbar()
	local frame = me.PlayerGui:FindFirstChild("MainGui")
	frame = frame and frame:FindFirstChild("MainFrame")
	frame = frame and frame:FindFirstChild("FighterInterfaces")
	frame = frame and frame:FindFirstChild(me.Name)
	frame = frame and frame:FindFirstChild("BottomRight")
	local container = frame and frame:FindFirstChild("Container")
	local bar = container and container:FindFirstChild("Hotbar")
	bar = bar and bar:FindFirstChild("Container")
	if not bar then return end
	local items = {}
	for _, slot in bar:GetChildren() do
		local g = guns[slot.Name]
		local label = slot:FindFirstChild("Ammo")
		label = label and label:FindFirstChild("Title")
		if g and label then
			local ammo, reserve = label.Text:gsub("<.->", " "):match("(%d+)%s*(%d*)")
			table.insert(items, {name = slot.Name, order = slot.LayoutOrder,
				ammo = tonumber(ammo) or g.mag, res = tonumber(reserve) or 1})
		end
	end
	table.sort(items, function(a, b) return a.order < b.order end)

	-- the label sometimes still shows the last gun, use the one in our hands
	local vm, held = workspace:FindFirstChild("ViewModels")
	vm = vm and vm:FindFirstChild("FirstPerson")
	if vm then for _, model in vm:GetChildren() do held = model.Name:match(" %- ([^%-]+)$") or held end end
	return items, held
end

local function findMap()
	for _, map in workspace:GetChildren() do
		if map:FindFirstChild("Spawns") and map:FindFirstChild("Extra") and map:FindFirstChild("Primary") then
			if D.model ~= map then
				D.model, D.map = map, nil
				local path = DIR .. map.Name .. ".bin"
				if not isfile(path) then
					say("no copy of map " .. map.Name)
					return
				end
				D.map = Brain.map(readfile(path))
				-- map files are in local coords, line up the two primary parts
				D.org = map.Primary.Position - Vector3.new(unpack(D.map.h.primary)) + Vector3.new(unpack(D.map.h.origin))
				D.turned = (map.Primary.CFrame.RightVector - Vector3.new(unpack(D.map.h.right))).Magnitude > 0.02
				D.rp = RaycastParams.new()
				D.rp.FilterType = Enum.RaycastFilterType.Include
				D.rp.RespectCanCollide = true
				local include = {}
				for _, c in map:GetChildren() do if c.Name ~= "Barriers" then table.insert(include, c) end end
				D.rp.FilterDescendantsInstances = include
				D.ghost, D.born, D.prev = nil, os.clock(), {}
			end
			return D.map
		end
	end
	D.model, D.map = nil, nil
	return
end
local function clear(a, b) return workspace:Raycast(a, (b - a) * 0.985, D.rp) == nil end

-- practice target, walks the same routes stored in the map file
local function _stepGhost(dt, pos)
	local map, g = D.map, D.ghost
	if not g then
		local best, spawnNode = 0, 0
		for _ = 1, 12 do
			local i = math.random(0, map.n - 1)
			local d = (Brain.npos(map, i) - pos).Magnitude
			if d > best and d < 130 then best, spawnNode = d, i end
		end
		g = {hp = 150, pos = Brain.npos(map, spawnNode), vel = Vector3.zero, goal = math.random(0, map.n - 1), df = 0, dfc = 0}
		D.ghost = g
	end
	g.df, g.dfc = math.max(0, g.df - dt), math.max(0, g.dfc - dt)
	local node = Brain.node(map, g.pos)
	if node < 0 then node = g.last or 0 end
	g.last = node
	if node == g.goal then g.goal = math.random(0, map.n - 1) end
	local to = Brain.npos(map, Brain.nxt(map, node, g.goal)) - g.pos
	if to.Magnitude < 1.5 then to = Brain.npos(map, Brain.nxt(map, Brain.nxt(map, node, g.goal), g.goal)) - g.pos end
	g.vel = to.Magnitude > 0.1 and to.Unit * 16 or Vector3.zero
	g.pos += g.vel * dt
	g.yaw = math.atan2(g.vel.X, g.vel.Z)
	return g
end

local function boxHit(o, d, c, h)
	local near, far = 0, 1e9
	for _, axis in {"X", "Y", "Z"} do
		local v = math.abs(d[axis]) < 1e-6 and 1e-6 or d[axis]
		local a: number, b: number = (c[axis] - h[axis] - o[axis]) / v, (c[axis] + h[axis] - o[axis]) / v
		if a > b then a, b = b, a end
		near, far = math.max(near, a), math.min(far, b)
	end
	return near <= far and near or nil
end

local function hitGhost(gun)
	local g, weapon = D.ghost, guns[gun]
	if not g or not weapon then return end
	local o, d, r = cam.CFrame.Position, cam.CFrame.LookVector, g.pos + D.org + Vector3.new(0, 3, 0)
	local head, body = boxHit(o, d, r + Vector3.new(0, 1.75, 0), Vector3.one),
		boxHit(o, d, r - Vector3.new(0, 1, 0), Vector3.new(1.5, 2, 1.5))
	local t = math.min(head or 1e9, body or 1e9)
	D.stats.shots += 1
	if weapon.melee > 0 then
		head = nil
		t = body or 1e9
	end
	if t < (weapon.melee > 0 and 6 or 500) and clear(o, o + d * t) then
		if g.df > 0 then
			D.stats.reflected = (D.stats.reflected or 0) + 1
			return
		end
		if D.katana and g.dfc <= 0 then g.df, g.dfc = 1, 5 end
		D.stats.hits += 1
		g.hp -= (head and head <= t) and weapon.crit or weapon.damage
		if g.hp <= 0 then
			D.stats.kills += 1
			D.ghost = nil
		end
	end
end

local state = {
	eq = 0, rel = 0, cd = 0, slide = 0, slcd = 0, ads = 0, rl = false,
	pdx = {0, 0}, sn = 9, ky = 0, kp = 0, lv = Vector3.zero, mk = 0, sy = 0,
}
-- 16 headings, 3 rays each. keep the order the net was trained on
local rays = {}
for i = 0, 15 do
	for _, p in {-0.6, -0.12, 0.3} do table.insert(rays, {i * math.pi / 8, p}) end
end

local function gunOf(p)
	local vm = workspace:FindFirstChild("ViewModels")
	if vm then
		for _, v in vm:GetDescendants() do
			if v:IsA("Model") and v.Name:sub(1, #p.Name + 3) == p.Name .. " - " then
				local name = v.Name:match(" %- ([^%-]+)$")
				if name and guns[name] then return name end
			end
		end
	end
	return "Assault Rifle"
end

-- katana, just the number part of each reflect animation id
local REFLECT = {}
for _, id in {
	110358509711635, 111943779640553, 114445579574252, 116315405171252, 118144291125935, 120567011479119,
	122933360020674, 123293403148826, 127119144354477, 131072510521727, 132022220827223, 132079943418107,
	136354716301184, 137002111895907, 14761220206, 14761221711, 14761223422, 14761225204,
	14761232380, 14761234917, 14761240825, 72143637955900, 74059324495957, 75381142568185,
	75844592081515, 75920677847533, 77995180947430, 81132288854196, 83541611040586, 84363873883173,
	88249558809763, 90436105114997, 90797895557136, 92502373956550, 92773106977434, 98242486936084,
} do REFLECT[tostring(id)] = true end

local guard = {}
local function isReflecting(obj)
	for _, a in obj:GetDescendants() do
		if a:IsA("Animator") then
			for _, t in a:GetPlayingAnimationTracks() do
				local anim = t.Animation
				if anim and REFLECT[anim.AnimationId:match("%d+") or ""] then return true end
			end
		end
	end
	return false
end

local function checkKatana(p, char, e, dist)
	local last = guard[p] or {at = -9}
	guard[p] = last
	local up, now = false, os.clock()
	local vm = workspace:FindFirstChild("ViewModels")
	if vm then
		for _, v in vm:GetChildren() do
			if v:IsA("Model") and v.Name:sub(1, #p.Name + 3) == p.Name .. " - " and isReflecting(v) then up = true end
		end
	end
	if not up then up = isReflecting(char) end
	-- also count damage right after a shot if they're too far away to hit us with the sword
	if up then
		e.gun, D.stats.seen_reflect = "Katana", (D.stats.seen_reflect or 0) + 1
	elseif e.gun == "Katana" and dist > 9 and state.hurt and now - state.hurt < 0.1 and state.shot and now - state.shot < 0.3 then
		up = true
		D.stats.felt_reflect = (D.stats.felt_reflect or 0) + 1
	end
	if up and now - last.at > 1.1 then last.at = now end
	e.df, e.dfc = (up or now - last.at < 1) and 1 or 0, math.clamp(5 - (now - last.at), 0, 5)
end

local seenAt = {}
local function decide()
	local char = me.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	if not me:GetAttribute("EnvironmentID") or not findMap() then
		release()
		return say("waiting for a match")
	end
	if D.turned then
		release()
		return say("this copy of the map is rotated, not supported yet")
	end
	if not root or not hum or hum.Health <= 0 then
		release()
		D.born = os.clock()
		return say("dead")
	end

	local items, held = hotbar()
	if not items or #items < 1 then return say("cannot read the hotbar") end
	local primary, secondary, melee
	for _, g in items do
		if guns[g.name].melee > 0 then
			melee = melee or g
		elseif g.order == 1 then
			primary = g
		else
			secondary = secondary or g
		end
	end
	primary, secondary, melee =
		primary or {name = "Assault Rifle", ammo = 0, res = 0},
		secondary or {name = "Handgun", ammo = 0, res = 0},
		melee or {name = "Fists", ammo = 1e6, res = 1}
	local loadout = {primary, secondary, melee}
	local slot = state.slot or 0
	for i, g in loadout do if g.name == held then slot = i - 1 end end
	local g = loadout[slot + 1]
	local weapon = guns[g.name]

	-- the hotbar gives us ammo but no timers, count those down here
	if state.slot ~= slot then
		state.eq, state.rl, state.cd, state.slot = weapon.equip, false, 0, slot
	elseif state.ammo and g.ammo < state.ammo then
		state.cd = weapon.cooldown
		state.rl = false
		state.shot = os.clock()
		if D.ghost then for _ = 1, state.ammo - g.ammo do hitGhost(g.name) end end
	end
	if state.rl and (g.ammo > (state.ammo or 0) and weapon.seg == 0 or state.rel <= 0) then state.rl = false end
	state.ammo = g.ammo
	if g.ammo <= 0 and g.res > 0 and not state.rl and weapon.melee == 0 and state.eq <= 0 then
		state.rl, state.rel = true, weapon.rl
	end
	if state.hp and hum.Health < state.hp - 1 then state.hurt = os.clock() end
	state.hp = hum.Health
	-- sliding downhill resets the timer
	if state.slide > 0 and D.org then
		local y = root.Position.Y - 3 - D.org.Y
		if y < state.sy - 1 then
			state.slide, state.sy = 1, y
		else
			state.sy = math.max(state.sy, y)
		end
	end
	for _, k in {"eq", "rel", "cd", "slide", "slcd"} do state[k] = math.max(0, state[k] - DT) end

	local yaw, pitch = look()
	if D.turn then
		local s = D.stats
		s.turns = (s.turns or 0) + 1
		s.turn_off = (s.turn_off or 0) + math.deg(math.abs(wrap(D.turn.yaw - yaw)) + math.abs(D.turn.pit - pitch))
	end
	local pos = root.Position - Vector3.new(0, 3, 0) - D.org
	local self = {
		nomel = D.gunsonly, alive = true, pos = pos, vel = root.AssemblyLinearVelocity, hp = hum.Health,
		yaw = yaw, pit = pitch, gun = g.name, gnd = hum.FloorMaterial ~= Enum.Material.Air,
		slide = state.slide, slcd = state.slcd, low = state.low or 0, ads = state.ads,
		cd = state.cd, rl = state.rl, rel = state.rel, eq = state.eq, oob = 0,
		t = math.min(os.clock() - D.born, 40), pdx = state.pdx, slot = slot,
		guns = {primary.name, secondary.name, melee.name}, ammo = {primary.ammo, secondary.ammo, 1e6}, res = {primary.res, secondary.res, 0},
		lidar = {}, df = 0, dfc = 0,
		mrx = state.mk > 0 and math.sin((state.mk - 1) * math.pi / 4) or 0,
		mrz = state.mk > 0 and math.cos((state.mk - 1) * math.pi / 4) or 0,
		vy = D.vy or 0, vp = D.vp or 0, lock = D.lock, sn = state.sn,
	}
	local eye = pos + D.org + Vector3.new(0, self.low > 0 and 3.5 or 4.5, 0)
	for i, a in rays do
		local y = yaw + a[1]
		local h = workspace:Raycast(eye,
			Vector3.new(math.sin(y) * math.cos(a[2]), math.sin(a[2]), math.cos(y) * math.cos(a[2])) * 60, D.rp)
		self.lidar[i] = h and h.Distance / 60 or 1
	end

	-- several duels can be running in the same server
	local foes, mates, count = {}, {}, 0
	local env, team = me:GetAttribute("EnvironmentID"), me:GetAttribute("TeamID")
	if env == nil or team == nil then
		D.ghost, D.foes, D.M, D.A = nil, nil, nil, nil
		release()
		return say("waiting for duel and team data")
	end
	for _, p in Players:GetPlayers() do
		local other = p.Character
		local r, h = other and other:FindFirstChild("HumanoidRootPart"), other and other:FindFirstChildOfClass("Humanoid")
		if p ~= me and r and h and p:GetAttribute("EnvironmentID") == env and p:GetAttribute("TeamID") ~= nil then
			local lookDir = r.CFrame.LookVector
			local head = other:FindFirstChild("Head")
			local q = r.Position - Vector3.new(0, 3, 0) - D.org
			local ent = {
				alive = h.Health > 0, pos = q, kpos = q, vel = r.AssemblyLinearVelocity, kvel = r.AssemblyLinearVelocity,
				hp = h.Health, yaw = math.atan2(lookDir.X, lookDir.Z),
				pit = head and math.asin(math.clamp(head.CFrame.LookVector.Y, -1, 1)) or 0,
				gun = gunOf(p), rl = false, eq = 0, ads = 0, slide = 0,
				gnd = h.FloorMaterial ~= Enum.Material.Air, loud = false, low = 0,
			}
			ent.id = p
			checkKatana(p, other, ent, (q - pos).Magnitude)
			if p:GetAttribute("TeamID") ~= team then
				count += 1
				if #foes < 3 then table.insert(foes, ent) end
			elseif #mates < 2 then
				table.insert(mates, ent)
			end
		end
	end
	D.real = count
	D.ghost = nil
	if count == 0 then
		D.foes, D.M, D.A = nil, nil, nil
		release()
		return say("waiting for an opponent in your duel")
	end

	for _, f in foes do
		local feet = f.pos + D.org
		f.vis = f.alive and (clear(eye, feet + Vector3.new(0, 4.7, 0)) or clear(eye, feet + Vector3.new(0, 2.5, 0)))
		-- don't restart the reaction timer on a quick peek
		local id, now = f.id or "target", os.clock()
		local seen = seenAt[id] or {last = -9}
		seenAt[id] = seen
		if f.vis then
			if now - seen.last > 0.5 then seen.from = now end
			seen.last = now
			f.vis = now - seen.from >= opts.react
		end
	end

	-- one row for us, then up to 3 opponents and 2 teammates
	local x, y = Brain.inputs(D.map, self, foes, mates)
	local act = Brain.pick(Brain.forward(x, y), D.heat)
	if D.gunsonly and act.slot == 3 then act.slot = slot == 2 and 1 or 0 end
	-- slot is 0/1/2 here, act.slot is 1/2/3 with 0 for no swap
	local seen = false
	for _, f in foes do if f.vis and f.alive then seen = true end end
	if slot < 2 and opts.swap then
		local other = loadout[2 - slot]
		local empty, loaded = g.ammo <= 0, other.ammo > 0 and guns[other.name].melee == 0
		if seen and empty and loaded then
			act.slot = 2 - slot
			D.stats.swaps = (D.stats.swaps or 0) + (state.eq <= 0 and 1 or 0)
		elseif not seen and state.sn > 0.5 and slot == 1 and primary.ammo <= 0 and primary.res > 0 then
			act.slot = 1
		elseif seen and not empty and act.slot == 2 - slot and not loaded then
			act.slot = 0
		end
	end
	if not opts.jump then act.jump = 0 end
	if not opts.slide then act.low = 0 end
	D.A, D.M, D.foes = act, self, foes

	local dy, dp = info.yaw[act.yaw + 1], info.pitch[act.pitch + 1]
	local aimYaw, aimPitch, now = wrap(yaw + dy), math.clamp(pitch + dp, -1.35, 1.35), os.clock()
	-- a player behind a wall can line up better than the one we can see
	local lock, near, hidden, raised = false, 9, 9, false
	local aimDir = Vector3.new(math.sin(aimYaw) * math.cos(aimPitch), math.sin(aimPitch), math.cos(aimYaw) * math.cos(aimPitch))
	for _, e in foes do
		if e.alive then
			local angle = math.acos(math.clamp((e.pos + D.org + Vector3.new(0, 3, 0) - eye).Unit:Dot(aimDir), -1, 1))
			if e.vis then
				lock = true
				if angle < near then near, raised = angle, (e.df or 0) > 0 end
			else
				hidden = math.min(hidden, angle)
			end
		end
	end
	if lock and hidden < 0.26 and near > 0.26 then lock = false end
	if lock or state.sn <= 0 then state.ky, state.kp = yaw, pitch end
	state.sn = lock and 0 or state.sn + DT

	-- once we lose sight of them, hold the angle for 0.3s then look down the route
	local ahead = Brain.ahead(D.map, self, foes) - pos
	local flat = Vector3.new(ahead.X, 0, ahead.Z)
	local dist = flat.Magnitude
	state.lv = state.lv * 0.8 + (dist > 3 and flat / dist * 0.2 or Vector3.zero)
	if lock then
		local err, t = math.rad(opts.err) * 4, os.clock() * 0.9
		D.turn = {yaw = aimYaw + math.noise(t, 1.7) * err, pit = aimPitch + math.noise(t, 9.3) * err * 0.6}
	elseif state.sn < 0.3 then
		D.turn = {yaw = state.ky, pit = state.kp}
	else
		D.turn = {
			yaw = state.lv.Magnitude > 0.3 and math.atan2(state.lv.X, state.lv.Z) or yaw,
			pit = dist > 3 and math.clamp(math.atan2(ahead.Y + 4.5 - (self.low > 0 and 3.5 or 4.5), math.max(dist, 6)), -0.5, 0.5)
				or 0,
		}
	end
	D.lock, state.pdx, state.mk =
		lock, {math.clamp(wrap(D.turn.yaw - yaw), -0.6, 0.6), math.clamp(D.turn.pit - pitch, -0.6, 0.6)}, act.move
	if raised then D.stats.held = (D.stats.held or 0) + 1 end

	local angle = (act.move - 1) * math.pi / 4
	local fw, rt = act.move > 0 and math.cos(angle) or 0, act.move > 0 and -math.sin(angle) or 0
	hold("W", fw > 0.38)
	hold("S", fw < -0.38)
	hold("D", rt > 0.38)
	hold("A", rt < -0.38)
	hold("Space", act.jump == 1)
	if act.low == 1 and self.gnd and state.slide <= 0 and state.slcd <= 0 and act.move > 0 then
		hold("C", true)
		state.slide, state.slcd, state.sy = 1, 1.25, pos.Y
	elseif act.low == 2 then
		hold("C", true)
	elseif state.slide <= 0.6 then
		hold("C", false)
	end
	if act.jump == 1 then state.slide = 0 end
	state.low = (act.low == 2 or state.slide > 0) and 1 or 0
	local ads = opts.zoom and lock and act.aim == 1 and weapon.melee == 0 and not state.rl and state.eq <= 0
	hold("M2", ads)
	state.ads = math.clamp(state.ads + (ads and DT / 0.2 * weapon.aim_speed or -DT / 0.12), 0, 1)
	hold("M1", lock and act.fire == 1 and not raised)
	if weapon.melee > 0 and lock and act.fire == 1 and state.cd <= 0 and state.eq <= 0 then
		state.cd = weapon.cooldown
		if D.ghost then hitGhost(g.name) end
	end
	for i = 1, 3 do hold(tostring(i), act.slot == i and slot ~= i - 1) end

	-- top up out of sight if nobody is close
	local nearest = 999
	for _, f in foes do if f.alive then nearest = math.min(nearest, (f.pos - pos).Magnitude) end end
	local canReload = weapon.melee == 0 and g.ammo < weapon.mag and g.res > 0 and state.eq <= 0
		and (act.slot == 0 or act.slot == slot + 1)
	local topUp = not seen and state.sn > 0.5 and g.ammo <= weapon.mag * opts.reload and nearest > 25
	if canReload and not state.rl and (act.reload == 1 or topUp) then state.rl, state.rel = true, weapon.rl end
	-- R can get ignored mid reload, tap it again if the ammo hasn't changed
	if canReload and state.rl and state.rgun ~= g.name then
		state.rgun, state.rtap = g.name, 0
		D.stats.reloads = (D.stats.reloads or 0) + 1
	elseif not state.rl then
		state.rgun = nil
	end
	if canReload and state.rl and now - (state.rtap or 0) > 0.4 then state.rtap = now end
	hold("R", canReload and state.rl and now - (state.rtap or 0) < 0.1)
	D.stats.steps += 1
	say(("%s   %s %d   %s\nshots on target %d/%d   targets down %d"):format(
		D.map.h.name, g.name, g.ammo, count .. " opponent(s) in duel", D.stats.hits, D.stats.shots, D.stats.kills))
	return
end

D.kx, D.ky = nil, nil
local function calibrate()
	local old = getgenv().NLRivalsK
	if old then
		D.kx, D.ky, D.k0 = old, old, old
		return true
	end
	local samples = {}
	for _ = 1, 3 do
		local y0 = look()
		mousemoverel(80, 0)
		task.wait(0.12)
		local y1 = look()
		mousemoverel(-80, 0)
		task.wait(0.12)
		table.insert(samples, wrap(y1 - y0) / 80)
	end
	table.sort(samples)
	if math.abs(samples[1]) < 1e-5 and math.abs(samples[3]) < 1e-5 then return false end
	-- take the middle reading if two agree, moving the mouse can throw one off
	local ok = math.abs(samples[2] - samples[1]) < math.abs(samples[2]) * 0.1
		or math.abs(samples[3] - samples[2]) < math.abs(samples[2]) * 0.1
	D.kx = ok and samples[2] < -1e-4 and samples[2] or -math.rad(0.05)
	D.ky, D.k0 = D.kx, D.kx
	if ok then getgenv().NLRivalsK = D.kx end
	return true
end

local px, py, ly, _lp, lastTime, lastMode = 0, 0, nil, nil, 0, nil
-- 0.05 degrees per pixel from the hip, about 0.01 scoped in
local zoom = {2000, 10000}
D.samples = {}
local function scopeMode() return state.ads > 0.95 and "ads" or state.ads < 0.05 and "hip" or nil end
-- blend the two while zooming in
local function perPixel()
	local a = zoom[2] > 0 and math.clamp(zoom[1] / zoom[2], 0.12, 1.3) or 1
	D.adsv = D.held.M2 and math.clamp((state.ads - 0.3) / 0.7, 0, 1) or 0
	return D.k0 * (1 + (a - 1) * D.adsv)
end
local function sample()
	if os.clock() - lastTime < 0.12 then return end
	local y, p, m = look()
	m = scopeMode()
	if ly and m and m == lastMode and os.clock() - lastTime < 0.3 and math.abs(px) > 25 and math.abs(p) < 1.1 then
		local turn = wrap(y - ly)
		if math.abs(turn) < 1.2 then
			if #D.samples < 400 then table.insert(D.samples, {m, px, math.deg(turn), cam.FieldOfView}) end
			if m == "ads" then
				zoom[1] = math.max(zoom[1], 0) * 0.95 + px * turn / D.k0
				zoom[2] = zoom[2] * 0.95 + px * px
			end
		end
	end
	ly, _lp, px, py, lastTime, lastMode = y, p, 0, 0, os.clock(), m
end

local rx, ry, vx, vy = 0, 0, 0, 0
-- smooth damp, top is in radians/sec
local function ease(off, v, t, top, dt)
	local o = 2 / t
	local x = o * dt
	local e = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local c = math.clamp(-off, -top * t, top * t)
	local q = (v + o * c) * dt
	return -c + (c + q) * e, (v - o * q) * e
end

table.insert(D.cons, RunService.RenderStepped:Connect(function(dt)
	if D.ghost and D.on and D.lock and D.org then
		local p, visible = cam:WorldToViewportPoint(D.ghost.pos + D.org + Vector3.new(0, 5.7, 0))
		local q = cam:WorldToViewportPoint(D.ghost.pos + D.org)
		local h = math.abs(q.Y - p.Y)
		box.Visible, box.Size, box.Position = visible, Vector2.new(h * 0.55, h), Vector2.new(p.X - h * 0.275, p.Y)
	else
		box.Visible = false
	end
	if not D.on or D.menu or not D.turn or not D.kx or not isrbxactive()
		or UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		vx, vy, D.vy, D.vp = 0, 0, 0, 0
		return
	end
	local y, p = look()
	dt = math.min(dt, 0.05)
	local mx, my
	local speed = D.lock and opts.aim or opts.look
	local t, top = (D.lock and 0.1 or 0.25) / speed, (D.lock and 7 or 4) * speed
	mx, vx = ease(wrap(D.turn.yaw - y), vx, t, top, dt)
	my, vy = ease(D.turn.pit - p, vy, t, top * 0.6, dt)
	D.vy, D.vp = vx, vy
	D.kx = perPixel()
	rx += mx / D.kx
	ry += my / D.kx
	-- keep the fraction of a pixel for the next frame
	local ix, iy = math.round(rx), math.round(ry)
	rx, ry = math.clamp(rx - ix, -1, 1), math.clamp(ry - iy, -1, 1)
	if ix ~= 0 or iy ~= 0 then
		mousemoverel(ix, iy)
		px += ix
		py += iy
	end
	sample()
end))

local function changed() if D.changed then D.changed(D.on) end end
function D.start()
	if D.on or D.dead then return end
	D.on, D.born = true, os.clock()
	say("getting ready")
	changed()
end
function D.stop(why)
	if not D.on then return end
	D.on = false
	release()
	say(why or "stopped, press F4 to start")
	changed()
end
function D.unload()
	if D.dead then return end
	D.on, D.dead = false, true
	release()
	for _, c in D.cons do c:Disconnect() end
	text:Remove()
	box:Remove()
	getgenv().NLRivalsAI = nil
	if D.closed then D.closed() end
end

table.insert(D.cons, UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.F4 and not D.changed then
		if D.on then D.stop() else D.start() end
	elseif input.KeyCode == Enum.KeyCode.F6 then
		D.unload()
	end
end))

task.spawn(function()
	local nextTick = os.clock()
	while not D.dead do
		if D.on then
			if D.menu then
				release()
				say("paused while the menu is open")
			elseif not isrbxactive() then
				release()
				say("paused, click the Roblox window")
			elseif UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
				release()
				say("waiting for a match")
			elseif not D.kx then
				if not calibrate() then task.wait(0.5) end
				nextTick = os.clock()
			else
				local start = os.clock()
				local ok, e = pcall(decide)
				D.ms = (D.ms or 0) * 0.95 + (os.clock() - start) * 50
				D.played = (D.played or 0) + DT
				if not ok then
					release()
					D.err = e
					say("error: " .. tostring(e):sub(1, 90))
				end
			end
		end
		nextTick = math.max(nextTick + DT, os.clock())
		task.wait(nextTick - os.clock())
	end
end)

say("ready, press F4 to start")
D.info, D.dir, D.hud = info, DIR, hotbar
if mode ~= "plain" then
	local ok, e = pcall(function() loadstring(readfile("Nightline/rivals_menu.lua"), "rivals_menu")(D) end)
	if not ok then
		D.changed, opts.text = nil, true
		say("the menu did not open (" .. tostring(e):sub(1, 80) .. "), press F4 to start")
	end
end

]==]
local brain = fetch("rivals_brain.lua")
local menu = [==[
-- The menu for RIVALS AI. rivals_ai.lua opens it by itself. RightShift hides it.
-- RIVALS AI by Nightline Research (etherealhub.cc/research). Apache License 2.0, keep the NOTICE file.
local S = ...
local O, info, R = S.opt, S.info, S.dir
local Http, Run, UIS = game:GetService("HttpService"), game:GetService("RunService"), game:GetService("UserInputService")
local SITE = getgenv().NightlineSite or "https://raw.githubusercontent.com/Pixel0Protogen/cheats/main"
local FILE = "Nightline/rivals/menu.json"

local source = game:HttpGet(SITE .. "/lib/Nightline.lua")
if setthreadidentity then pcall(setthreadidentity, 8) end
local Library = assert(loadstring(source, "@Nightline"))()
local Options, Toggles = Library.Options, Library.Toggles
local function say(t) Library:Notify({Title = "RIVALS AI", Description = t, Time = 5}) end

local saved = {}
pcall(function() saved = Http:JSONDecode(readfile(FILE)) end)
if type(saved) ~= "table" then saved = {} end
local function start(id, default) if type(saved[id]) == type(default) then return saved[id] end return default end

local view = workspace.CurrentCamera.ViewportSize
local Window = Library:CreateWindow({Title = "Nightline Research", Footer = "RIVALS AI  В·  RightShift to hide", Center = true, AutoShow = true,
    Resizable = true, Size = UDim2.fromOffset(math.min(780, view.X - 40), math.min(540, view.Y - 60)), NotifySide = "Right", ShowCustomCursor = false})
-- RIVALS locks the mouse in a match. This frees it while the menu is open
local free = Instance.new("TextButton")
free.Name, free.Text, free.BackgroundTransparency, free.Size, free.Modal, free.Parent = "FreeMouse", "", 1, UDim2.fromOffset(0, 0), true, Library.ScreenGui

local Play, Skill, Maps, About = Window:AddTab("Play", "gamepad-2"), Window:AddTab("Skill", "sliders"), Window:AddTab("Maps", "map"), Window:AddTab("About", "book-open")

-- Play --------------------------------------------------------------------------------------------------------------------
local ai = Play:AddGroupbox({Name = "AI player", Side = "Left"})
ai:AddToggle("Play", {Text = "Let the AI play", Default = false, Tooltip = "It takes over your mouse and keyboard in a match."})
ai:AddLabel("Shortcut"):AddKeyPicker("PlayKey", {Default = start("PlayKey", "F4"), Mode = "Toggle", Text = "Let the AI play"})
ai:AddDropdown("Weapons", {Text = "Weapons", Values = {"Guns only", "Guns and melee"}, Default = start("Weapons", "Guns only"), Multi = false})
ai:AddToggle("HideMenu", {Text = "Hide the menu when it starts", Default = start("HideMenu", true), Tooltip = "The AI pauses while the menu is open, because the menu needs your mouse."})
local status = ai:AddLabel("Off", true)

local practice = Play:AddGroupbox({Name = "On your screen", Side = "Left"})
practice:AddToggle("Target", {Text = "Practice target", Default = start("Target", true), Tooltip = "Alone in a match, it hunts a drawn target that walks around the map."})
practice:AddToggle("Corner", {Text = "Status in the corner", Default = start("Corner", false), Tooltip = "Small text at the top left. Handy with the menu hidden, off for clean recordings."})

local live = Play:AddGroupbox({Name = "What it is doing", Side = "Right"})
local iGun = live:AddInfo({Icon = "crosshair", Title = "Weapon", Text = "-"})
local iEnemy = live:AddInfo({Icon = "eye", Title = "Enemy", Text = "-"})
local iMove = live:AddInfo({Icon = "compass", Title = "Decision", Text = "-"})
local iSpeed = live:AddInfo({Icon = "zap", Title = "Thinking speed", Text = "-"})

local run = Play:AddGroupbox({Name = "This session", Side = "Right"})
local stats = run:AddLabel("Nothing yet. Turn the AI on in a match.", true)
run:AddButton({Text = "Clear numbers", Func = function() S.stats, S.played = {steps = 0, shots = 0, hits = 0, kills = 0}, 0 say("Numbers cleared") end})

-- Skill -------------------------------------------------------------------------------------------------------------------
local LEVELS = {["Full strength"] = {100, 0, 0}, ["Medium"] = {70, 250, 4}, ["Easy"] = {40, 500, 9}}
local lvl = Skill:AddGroupbox({Name = "How hard it is to beat", Side = "Left"})
lvl:AddDropdown("Level", {Text = "Level", Values = {"Full strength", "Medium", "Easy", "Custom"}, Default = start("Level", "Full strength"), Multi = false,
    Tooltip = "Make it easier so your friends have a chance."})
lvl:AddSlider("Aim", {Text = "Aim speed", Default = start("Aim", 100), Min = 20, Max = 150, Rounding = 0, Suffix = "%"})
lvl:AddSlider("React", {Text = "Reaction time", Default = start("React", 0), Min = 0, Max = 600, Rounding = 0, Suffix = " ms"})
lvl:AddSlider("Miss", {Text = "Aim error", Default = start("Miss", 0), Min = 0, Max = 15, Rounding = 1, Suffix = "В°"})
local style = Skill:AddGroupbox({Name = "Play style", Side = "Left"})
style:AddSlider("Random", {Text = "Randomness", Default = start("Random", 60), Min = 10, Max = 120, Rounding = 0, Suffix = "%"})
style:AddSlider("Look", {Text = "Look around speed", Default = start("Look", 100), Min = 40, Max = 200, Rounding = 0, Suffix = "%"})
style:AddLabel("Randomness 60% is the normal setting. Lower repeats its favourite moves, higher tries more.", true)

local may = Skill:AddGroupbox({Name = "What it may do", Side = "Right"})
may:AddToggle("Zoom", {Text = "Aim down sights", Default = start("Zoom", true)})
may:AddToggle("Jump", {Text = "Jump", Default = start("Jump", true)})
may:AddToggle("Slide", {Text = "Slide and crouch", Default = start("Slide", true)})
may:AddToggle("Swap", {Text = "Swap guns when empty", Default = start("Swap", true), Tooltip = "Takes the other gun when it runs out with an enemy in view."})
local rel = Skill:AddGroupbox({Name = "Reloading", Side = "Right"})
rel:AddSlider("Reload", {Text = "Reload when below", Default = start("Reload", 50), Min = 0, Max = 95, Rounding = 0, Suffix = "%"})
rel:AddLabel("Only when nobody is near or in view. An empty gun is always reloaded.", true)
local DEFAULTS = {Aim = 100, React = 0, Miss = 0, Random = 60, Look = 100, Reload = 50}
rel:AddButton({Text = "Put everything back to normal", Func = function()
    for k, v in DEFAULTS do Options[k]:SetValue(v) end
    for _, k in {"Zoom", "Jump", "Slide", "Swap"} do Toggles[k]:SetValue(true) end
    Options.Level:SetValue("Full strength") say("Back to how it was trained")
end})

-- Maps --------------------------------------------------------------------------------------------------------------------
local files = {}
local listed, found = pcall(listfiles, R)
for _, p in listed and found or {} do local n = p:match("([^/\\]+)%.bin$") if n and not n:find("^brain") then table.insert(files, n) end end
table.sort(files)
local here = Maps:AddGroupbox({Name = "This match", Side = "Left"})
local iMap = here:AddInfo({Icon = "map-pin", Title = "Map", Text = "Not in a match"})
here:AddInfo({Icon = "package", Title = "AI version", Text = ("Round %d, %.2f billion practice decisions"):format(info.it, info.steps / 1e9)})
here:AddLabel("The AI needs a copy of a map before it can play on it. The README shows how to make them.", true)
local have = Maps:AddGroupbox({Name = ("%d maps ready"):format(#files), Side = "Right"})
have:AddLabel(#files > 0 and table.concat(files, "\n") or "None yet.", true)

-- About -------------------------------------------------------------------------------------------------------------------
local about = About:AddGroupbox({Name = "RIVALS AI", Side = "Left"})
about:AddLabel("It taught itself to play by fighting itself in a copy of the game. It never trained against real players.", true)
about:AddLabel("It is told where every player is, even behind walls. It only aims at someone who is in view.", true)
about:AddButton({Text = "Copy the link to the report", Func = function() setclipboard("https://etherealhub.cc/research/rivals-ai") say("Link copied") end})
local rules = About:AddGroupbox({Name = "Good to know", Side = "Right"})
rules:AddInfo({Icon = "shield", Title = "Bans", Text = "Automating RIVALS can get your account banned."})
rules:AddInfo({Icon = "code", Title = "Open source", Text = "By Nightline Research, Apache License 2.0. Keep the NOTICE file if you share it."})

-- Wiring ------------------------------------------------------------------------------------------------------------------
local KEEP = {"PlayKey", "Weapons", "Level", "Aim", "React", "Miss", "Random", "Look", "Reload", "HideMenu", "Target", "Corner", "Zoom", "Jump", "Slide", "Swap"}
local ready, dirty, setting = false, false, false
local function apply()
    O.aim, O.react, O.err = Options.Aim.Value / 100, Options.React.Value / 1000, Options.Miss.Value
    O.look, O.reload, S.heat = Options.Look.Value / 100, Options.Reload.Value / 100, Options.Random.Value / 100
    O.zoom, O.jump, O.slide, O.swap = Toggles.Zoom.Value, Toggles.Jump.Value, Toggles.Slide.Value, Toggles.Swap.Value
    O.target, O.text, S.gunsonly = Toggles.Target.Value, Toggles.Corner.Value, Options.Weapons.Value == "Guns only"
    dirty = ready
end
for _, k in {"Look", "Random", "Reload", "Weapons", "PlayKey"} do Options[k]:OnChanged(apply) end
for _, k in {"HideMenu", "Target", "Corner", "Zoom", "Jump", "Slide", "Swap"} do Toggles[k]:OnChanged(apply) end
Options.Level:OnChanged(function(v)
    local l = LEVELS[v]
    if l and not setting then setting = true Options.Aim:SetValue(l[1]) Options.React:SetValue(l[2]) Options.Miss:SetValue(l[3]) setting = false end
    apply()
end)
for _, k in {"Aim", "React", "Miss"} do Options[k]:OnChanged(function()
    if not setting then
        local name = "Custom"
        for n, l in LEVELS do if l[1] == Options.Aim.Value and l[2] == Options.React.Value and l[3] == Options.Miss.Value then name = n end end
        if Options.Level.Value ~= name then setting = true Options.Level:SetValue(name) setting = false end
    end
    apply()
end) end
apply() ready = true

local syncing = false
Toggles.Play:OnChanged(function(v)
    if syncing then return end
    if v then S.start() if S.on and Toggles.HideMenu.Value then Library:Toggle(false) end else S.stop("off") end
end)
Options.PlayKey:OnClick(function() Toggles.Play:SetValue(not Toggles.Play.Value) end)
S.changed = function(on)
    syncing = true if Toggles.Play.Value ~= on then Toggles.Play:SetValue(on) end syncing = false
    if not on and S.status ~= "off" then say(S.status:sub(1, 1):upper() .. S.status:sub(2)) end
end

local WAY = {[0] = "standing still", "forward", "forward left", "left", "back left", "back", "back right", "right", "forward right"}
local function doing(A)
    local t = {WAY[A.move] or "moving"}
    if A.jump == 1 then table.insert(t, "jump") end
    if A.low == 1 then table.insert(t, "slide") elseif A.low == 2 then table.insert(t, "crouch") end
    if S.held.M2 then table.insert(t, "aim") end if S.held.M1 then table.insert(t, "shoot") end if S.held.R then table.insert(t, "reload") end
    return table.concat(t, ", ")
end
local alive, last = true, 0
local conn = Run.Heartbeat:Connect(function()
    if S.menu ~= Window.Visible then
        S.menu = Window.Visible free.Visible = S.menu
        pcall(function() UIS.OverrideMouseIconBehavior = S.menu and Enum.OverrideMouseIconBehavior.ForceShow or Enum.OverrideMouseIconBehavior.None end)      -- the game hides the arrow
    end
    if os.clock() - last < .2 then return end last = os.clock()
    status:SetText(S.on and "On: " .. S.status:gsub("\n.*", "") or "Off")
    local M, A, f = S.M, S.A, S.foes and S.foes[1]
    if S.on and M and A then
        iGun:SetText(("%s, %d bullets"):format(M.gun, M.ammo[M.slot + 1] < 1e5 and M.ammo[M.slot + 1] or 0))
        if f then iEnemy:SetText(("%s%d studs away, %s"):format(S.real == 0 and "Practice target, " or "", (f.pos - M.pos).Magnitude, f.vis and "in view" or "out of view")) end
        iMove:SetText(doing(A))
        iSpeed:SetText(("%.1f ms for each decision, 15 a second"):format(S.ms or 0))
        local s = S.stats
        stats:SetText(("Played %d s, %d decisions\nReloads: %d   Gun swaps: %d%s"):format(S.played or 0, s.steps, s.reloads or 0, s.swaps or 0,
            s.shots > 0 and ("\nPractice target: %d of %d shots hit, %d down"):format(s.hits, s.shots, s.kills) or ""))
    end
    iMap:SetText(S.map and S.map.h.name .. ", ready" or S.model and S.model.Name .. ", no copy yet" or "Not in a match")
end)
task.spawn(function()
    while alive do
        task.wait(1)
        if dirty then
            dirty = false
            local t = {} for _, k in KEEP do local e = Options[k] or Toggles[k] t[k] = e.Value end
            pcall(writefile, FILE, Http:JSONEncode(t))
        end
    end
end)
local function arrow() pcall(function() UIS.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.None end) end
S.closed = function() alive = false conn:Disconnect() arrow() S.closed = nil Library:Unload() end
Library:OnUnload(function() alive = false pcall(function() conn:Disconnect() end) arrow() S.closed = nil S.unload() end)
S.library, S.window = Library, Window
say("Ready. Go into a match and press " .. tostring(Options.PlayKey.Value) .. ".")

]==]
local net = fetch("brain.bin")
if not (code and brain and menu and net) then tell("Could not download everything. Check your internet and run it again.") return end
local ready = {["Nightline/rivals_brain.lua"] = brain, ["Nightline/rivals_menu.lua"] = menu, [AI .. "brain.bin"] = net}

-- the script asks for its files by path. These two answer with the downloads, everything else is a normal file
local function read(path)
    if ready[path] then return ready[path] end
    if path:sub(1, #AI) == AI then return (assert(fetch(path:sub(#AI + 1)), "no file " .. path)) end
    return readfile(path)
end
local function has(path)
    if ready[path] then return true end
    if path:sub(1, #AI) ~= AI then return isfile(path) end
    local name, S = path:sub(#AI + 1), getgenv().NLRivalsAI
    local data = fetch(name)
    if S and (not S.model or S.model.Name .. ".bin" ~= name) then return false end          -- the match changed while it downloaded
    if not data and FILES[name] then
        tell("The map did not download. Trying again.")
        task.delay(3, function() if S then S.model = nil end end)
    end
    return data ~= nil
end

local run, err = loadstring("return function(readfile, isfile, ...) " .. code .. "\nend", "=rivals_ai")
if not run then tell("Could not start: " .. tostring(err):sub(1, 120)) return end
run()(read, has)

-- get the map as soon as a match opens, so it is there before F4
local S, seen = getgenv().NLRivalsAI, nil
while S and not S.dead do
    for _, m in ipairs(workspace:GetChildren()) do
        if m.Name ~= seen and m:FindFirstChild("Spawns") and m:FindFirstChild("Extra") and m:FindFirstChild("Primary") then
            seen = m.Name
            if not fetch(seen .. ".bin") then seen = nil end
        end
    end
    task.wait(1)
end
