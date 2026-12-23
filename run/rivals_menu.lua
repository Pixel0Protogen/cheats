-- The menu for RIVALS AI. rivals_ai.lua opens it by itself. RightShift hides it.
-- RIVALS AI by Nightline Research (etherealhub.cc/research). Apache License 2.0, keep the NOTICE file.
local S = ...
-- Friends only: checked before the menu loads, so it holds even if the menu cannot open.
local Players = game:GetService("Players")
local known, tell = {}, nil
local function stranger()
    for _, p in Players:GetPlayers() do
        if p ~= Players.LocalPlayer then
            if not known[p.UserId] then local ok, yes = pcall(function() return Players.LocalPlayer:IsFriendsWith(p.UserId) end) known[p.UserId] = ok and yes end
            if not known[p.UserId] then return true end
        end
    end
    return false
end
local WHY = "someone here is not on your friends list, so it stays off"
local begin = S.start
function S.start()
    if stranger() then S.status = WHY if tell then tell("Off: " .. WHY .. ".") end if S.changed then S.changed(false) end return end
    return begin()
end
task.spawn(function()
    while not S.dead do
        if S.on and stranger() then S.stop(WHY) if tell then tell("Off: " .. WHY .. ".") end end
        task.wait(.5)
    end
end)

local O, info, R = S.opt, S.info, S.dir
local Http, Run, UIS = game:GetService("HttpService"), game:GetService("RunService"), game:GetService("UserInputService")
local SITE = getgenv().NightlineSite or "https://etherealhub.cc"
local FILE = "Nightline/rivals/menu.json"

local source = game:HttpGet(SITE .. "/lib/Nightline.lua")
if setthreadidentity then pcall(setthreadidentity, 8) end
local Library = assert(loadstring(source, "@Nightline"))()
local Options, Toggles = Library.Options, Library.Toggles
local function say(t) Library:Notify({Title = "RIVALS AI", Description = t, Time = 5}) end
tell = say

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
for _, p in listfiles(R) do local n = p:match("([^/\\]+)%.bin$") if n and not n:find("^brain") then table.insert(files, n) end end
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
rules:AddInfo({Icon = "users", Title = "Friends only", Text = "It stays off when someone in the server is not on your friends list."})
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
say("Ready. Go into a match with friends and press " .. tostring(Options.PlayKey.Value) .. ".")
