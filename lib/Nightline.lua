-- Nightline UI: the ethereal.cc UI library, drawn in the style of the Nightline app (src/MainWindow.xaml).
-- Same calls as the Obsidian/Linoria subset the VXNQR scripts use, so a script switches with one line:
--   local Library = loadstring(readfile("VXNQR/lib/Nightline.lua"))()
--   local Window = Library:CreateWindow({Title="ethereal.cc", Footer="RightShift to hide"})
--   Window:AddSection("Main")                                        -- optional; tabs added after it fold under it
--   local Tab = Window:AddTab("Fishing", "fish")
--   local G = Tab:AddGroupbox({Name="Engine", Side="Left"})       -- or Tab:AddLeftGroupbox("Engine")
--   G:AddToggle("AutoFish", {Text="Auto fish", Default=false, Tooltip="..."})   -- switch
--   G:AddCheckbox("AutoCast", {Text="Auto cast", Default=true})                -- checkbox
--   G:AddSlider("Power", {Text="Cast power", Default=100, Min=10, Max=100, Rounding=0, Suffix="%"})
--   G:AddDropdown("Mode", {Text="Mode", Values={"Legit","OP"}, Multi=false, Searchable=true, AllowNull=true})
--   G:AddInput("Name", {Text="Name", Default="", Placeholder="...", Finished=true})
--   G:AddButton({Text="Go", Func=fn, Primary=false})
--   G:AddLabel("Text", true):AddKeyPicker("MenuKey", {Default="RightShift"})
--   G:AddDivider()
--   Library.Toggles.AutoFish.Value / :SetValue(v) / :OnChanged(fn);  Library.Options.Mode ...
--   Library:Notify({Title="ethereal.cc", Description="Loaded", Time=5});  Library:Unload()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Http = game:GetService("HttpService")

local FONT_DIR = "VXNQR/loader"

local Library = {
    Options = {}, Toggles = {}, Scheme = {}, Registry = {},
    ToggleKeybind = Enum.KeyCode.RightShift, Unloaded = false,
    Connections = {}, UnloadCallbacks = {}, Windows = {},
}

---------------------------------------------------------------------------------------------------
-- Resources (MainWindow.xaml Window.Resources) + themes
-- Every colour comes from R. Instances created through new() that use a theme colour are registered, and
-- Library:SetTheme() rewrites them (plus the Rim / Silver / Logo gradients) live.
local function hex(h) return Color3.fromHex(h) end
local THEME_KEYS = {"Canvas", "Chrome", "Panel", "Line", "Ink", "Secondary", "Muted", "Accent", "AccentInk", "ButtonBg", "WindowEdge",
    "RowHover", "PrimaryEdge", "HoverEdge", "Overlay"}
local R = {}
Library.Colors = R
local RIM, SILVER, LOGO
local RIM_ROT = math.deg(math.atan2(1, 0.65))
local SILVER_ROT = math.deg(math.atan2(1, 0.25))
local function seq(list, mid)
    if #list == 2 then return ColorSequence.new(list[1], list[2]) end
    return ColorSequence.new({ColorSequenceKeypoint.new(0, list[1]), ColorSequenceKeypoint.new(mid or 0.55, list[2]), ColorSequenceKeypoint.new(1, list[3])})
end

-- Presets: Seeds drive the custom editor; Exact (Nightline) keeps the app's original values.
local PRESETS = {
    {Name="Nightline", Seeds={Background="#0F0F0F", Surface="#191919", Text="#F0F0F0", Accent="#F4F4F4", AccentShade="#BDBDBD", Logo="#FFFFFF", LogoShade="#C9C9C9"},
        Exact={Canvas="#0F0F0F", Chrome="#1C1C1C", Panel="#191919", Line="#363636", Ink="#F0F0F0", Secondary="#D5D5D5", Muted="#A4A4A4", Accent="#DCDCDC",
            AccentInk="#101010", ButtonBg="#262626", WindowEdge="#373737", RowHover="#2B2B2B", PrimaryEdge="#ECECEC", HoverEdge="#4A4A4A", Overlay="#0A0A0A",
            Rim={"#5B5B5B", "#323232", "#242424"}, Silver={"#F4F4F4", "#DADADA", "#BDBDBD"}}},
    {Name="Christmas", Seeds={Background="#0A1410", Surface="#11201A", Text="#F6F0E4", Accent="#F25A5A", AccentShade="#B41E2C", Logo="#FF6363", LogoShade="#3CC46E"}},
    {Name="Midnight", Seeds={Background="#090C15", Surface="#10152A", Text="#E9EDF9", Accent="#A4BEFF", AccentShade="#5577E0", Logo="#C2D3FF", LogoShade="#6D8BF2"}},
    {Name="Sakura", Seeds={Background="#130C11", Surface="#1E131A", Text="#F9EDF3", Accent="#FFB8D2", AccentShade="#E27AA3", Logo="#FFC9DD", LogoShade="#EE88B0"}},
    {Name="Gold", Seeds={Background="#0F0D08", Surface="#1A1710", Text="#F6EFDF", Accent="#F7D88F", AccentShade="#C8953B", Logo="#FFE6A8", LogoShade="#D8A243"}},
    {Name="Mint", Seeds={Background="#0A1312", Surface="#111E1C", Text="#EAF7F3", Accent="#93F2D2", AccentShade="#3DBD96", Logo="#ABF6DD", LogoShade="#44C79E"}},
}
Library.Themes = PRESETS
local function presetByName(name) for _, p in PRESETS do if p.Name == name then return p end end end

local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local function derive(seeds)
    local bg, sf, tx = hex(seeds.Background), hex(seeds.Surface), hex(seeds.Text)
    local a1, a2 = hex(seeds.Accent), hex(seeds.AccentShade)
    local mid = a1:Lerp(a2, 0.5)
    local lum = 0.299 * mid.R + 0.587 * mid.G + 0.114 * mid.B
    return {
        Canvas=bg, Panel=sf, Chrome=sf:Lerp(tx, 0.025), ButtonBg=sf:Lerp(tx, 0.055), RowHover=sf:Lerp(tx, 0.075), Line=sf:Lerp(tx, 0.13),
        WindowEdge=bg:Lerp(tx, 0.16), HoverEdge=sf:Lerp(tx, 0.22), Ink=tx, Secondary=tx:Lerp(sf, 0.12), Muted=tx:Lerp(sf, 0.38),
        Accent=a1:Lerp(a2, 0.3), AccentInk=lum > 0.6 and bg:Lerp(BLACK, 0.3) or WHITE, PrimaryEdge=a1:Lerp(WHITE, 0.35), Overlay=bg:Lerp(BLACK, 0.35),
        Rim={sf:Lerp(tx, 0.27), sf:Lerp(tx, 0.1), sf:Lerp(tx, 0.04)}, Silver={a1, a1:Lerp(a2, 0.45), a2},
        Logo={hex(seeds.Logo), hex(seeds.LogoShade)},
    }
end
local function resolve(theme)
    local seeds = theme.Seeds
    local out = derive(seeds)
    if theme.Exact then
        for k, v in theme.Exact do
            if type(v) == "table" then local l = {} for i, x in v do l[i] = hex(x) end out[k] = l else out[k] = hex(v) end
        end
    end
    -- Theme colours must be unique (and never pure white/black) so instances can be mapped back to their key.
    local used = {ffffff=true, ["000000"]=true}
    for _, k in THEME_KEYS do
        local c = out[k]
        while used[c:ToHex()] do c = Color3.fromRGB(math.clamp(math.floor(c.R * 255 + 0.5) + (c.R > 0.5 and -1 or 1), 0, 255), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
        used[c:ToHex()] = true
        out[k] = c
    end
    return out
end

-- strong tables: weak Instance keys get collected while the Instance still exists, which dropped
-- parts from theme updates. Entries are removed when the Instance is destroyed / unparented.
local registry = {}
local gradients = {Rim={}, Silver={}, Logo={}}
local reverse = {}
Library.ThemeHooks = {}
local function rebuildReverse()
    reverse = {}
    for _, k in THEME_KEYS do reverse[R[k]:ToHex()] = k end
end
local function applyResolved(t)
    for _, k in THEME_KEYS do R[k] = t[k] end
    RIM, SILVER, LOGO = seq(t.Rim), seq(t.Silver, 0.62), seq(t.Logo)
    for inst, props in registry do
        if inst.Parent then for prop, key in props do pcall(function() inst[prop] = R[key] end) end else registry[inst] = nil end
    end
    for name, seqv in {Rim=RIM, Silver=SILVER, Logo=LOGO} do
        local set = gradients[name]
        for g in set do
            if g.Parent then g.Color = seqv else set[g] = nil end
        end
    end
    rebuildReverse()
    for _, fn in Library.ThemeHooks do pcall(fn) end
end
local THEME_FILE = "VXNQR/lib/theme.json"
Library.ThemeName, Library.ThemeSeeds = "Nightline", table.clone(PRESETS[1].Seeds)
do -- saved theme, applied before any UI exists
    local saved
    pcall(function() saved = Http:JSONDecode(readfile(THEME_FILE)) end)
    local theme = PRESETS[1]
    if type(saved) == "table" then
        if saved.Preset and presetByName(saved.Preset) then theme = presetByName(saved.Preset)
        elseif type(saved.Seeds) == "table" then
            local ok = pcall(derive, saved.Seeds)
            if ok then theme = {Name="Custom", Seeds=saved.Seeds} end
        end
    end
    Library.ThemeName, Library.ThemeSeeds = theme.Name, table.clone(theme.Seeds)
    applyResolved(resolve(theme))
end
local saveToken = 0
function Library:SetTheme(theme, noSave)
    if type(theme) == "string" then theme = presetByName(theme) or PRESETS[1] end
    if theme.Seeds and not theme.Name then theme = {Name="Custom", Seeds=theme.Seeds} end
    Library.ThemeName, Library.ThemeSeeds = theme.Name, table.clone(theme.Seeds)
    applyResolved(resolve(theme))
    if noSave then return end
    saveToken += 1
    local mine = saveToken
    task.delay(0.5, function()
        if mine ~= saveToken then return end
        local data = Library.ThemeName == "Custom" and {Seeds=Library.ThemeSeeds} or {Preset=Library.ThemeName}
        pcall(writefile, THEME_FILE, Http:JSONEncode(data))
    end)
end
function Library:Themed(inst, props)
    registry[inst] = registry[inst] or {}
    for prop, key in props do registry[inst][prop] = key inst[prop] = R[key] end
    return inst
end

local GEIST
pcall(function()
    local faces = {}
    for _, w in {{"Regular", 400}, {"SemiBold", 600}, {"Bold", 700}} do
        table.insert(faces, {name=w[1], weight=w[2], style="normal", assetId=getcustomasset(FONT_DIR .. "/Geist-" .. w[2] .. ".ttf")})
    end
    writefile(FONT_DIR .. "/Geist.json", Http:JSONEncode({name="Geist", faces=faces}))
    GEIST = getcustomasset(FONT_DIR .. "/Geist.json")
end)
local FAMILY = GEIST or "rbxasset://fonts/families/GothamSSm.json"
local REG = Font.new(FAMILY, Enum.FontWeight.Regular)
local SEMI = Font.new(FAMILY, Enum.FontWeight.SemiBold)
local BOLD = Font.new(FAMILY, Enum.FontWeight.Bold)
Library.Fonts = {Regular=REG, SemiBold=SEMI, Bold=BOLD}

---------------------------------------------------------------------------------------------------
-- Helpers
local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in props or {} do
        o[k] = v
        if typeof(v) == "Color3" then
            local key = reverse[v:ToHex()]
            if key then registry[o] = registry[o] or {} registry[o][k] = key end
        end
    end
    for _, c in children or {} do c.Parent = o end
    return o
end
local function corner(r) return new("UICorner", {CornerRadius=UDim.new(0, r)}) end
local function stroke(color, t) return new("UIStroke", {Thickness=t or 1, Color=color, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
local function rim()
    local g = new("UIGradient", {Color=RIM, Rotation=RIM_ROT})
    gradients.Rim[g] = true
    return new("UIStroke", {Thickness=1, Color=Color3.new(1, 1, 1), ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, {g})
end
local function silver()
    local g = new("UIGradient", {Color=SILVER, Rotation=SILVER_ROT})
    gradients.Silver[g] = true
    return g
end
local function logoGradient(parent)
    local g = new("UIGradient", {Color=LOGO, Rotation=70, Parent=parent})
    gradients.Logo[g] = true
    return g
end
local function pad(l, t, r, b)
    return new("UIPadding", {PaddingLeft=UDim.new(0, l), PaddingTop=UDim.new(0, t), PaddingRight=UDim.new(0, r or l), PaddingBottom=UDim.new(0, b or t)})
end
local function list(gap, dir)
    return new("UIListLayout", {Padding=UDim.new(0, gap or 0), SortOrder=Enum.SortOrder.LayoutOrder, FillDirection=dir or Enum.FillDirection.Vertical})
end
local function text(props)
    props.BackgroundTransparency = 1
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Top
    props.FontFace = props.FontFace or REG
    props.TextColor3 = props.TextColor3 or R.Ink
    props.TextSize = props.TextSize or 14
    return new("TextLabel", props)
end
local function tween(o, ms, props, style)
    local t = TweenService:Create(o, TweenInfo.new(ms / 1000, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end
local function track(c) table.insert(Library.Connections, c) return c end
local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Nightline UI] callback error: " .. tostring(err))
        if Library.Hub and Library.Hub.ReportError then Library.Hub.ReportError(err) end
    end
end
local TextService = game:GetService("TextService")
local function measure(str, size, face)
    local p = Instance.new("GetTextBoundsParams")
    p.Text, p.Size, p.Font, p.Width = str, size, face, 10000
    local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, p)
    return ok and v.X or #str * size * 0.55
end
local order = 0
local function nextOrder() order += 1 return order end

-- Icons: the XAML path geometries plus Lucide-style shapes, drawn as round-capped strokes in a 16x16 box
local GEOMETRY = {
    Download = {{{8, 2}, {8, 10.5}}, {{4.5, 7}, {8, 10.5}, {11.5, 7}}, {{2.5, 11.5}, {2.5, 14}, {13.5, 14}, {13.5, 11.5}}},
    Play = {{{5, 2.75}, {13, 8}, {5, 13.25}, {5, 2.75}}},
    Gear = {{{6.5, 1.5}, {9.5, 1.5}, {10, 3.5}, {11.75, 4.5}, {13.6, 4}, {15, 6.5}, {13.6, 8}, {13.6, 9.5}, {15, 11}, {13.6, 13.5}, {11.75, 13},
        {10, 14}, {9.5, 15}, {6.5, 15}, {6, 14}, {4.25, 13}, {2.4, 13.5}, {1, 11}, {2.4, 9.5}, {2.4, 8}, {1, 6.5}, {2.4, 4}, {4.25, 4.5}, {6, 3.5}, {6.5, 1.5}},
        circles={{8, 8.5, 2.5}}},
    Folder = {{{1.5, 4.5}, {6.25, 4.5}, {7.75, 6}, {14.5, 6}, {14.5, 13.5}, {1.5, 13.5}, {1.5, 4.5}}},
    Stack = {{{8, 2}, {14, 5.1}, {8, 8.3}, {2, 5.1}, {8, 2}}, {{2, 8.3}, {8, 11.4}, {14, 8.3}}, {{2, 11.4}, {8, 14.5}, {14, 11.4}}},
    X = {{{4, 4}, {12, 12}}, {{12, 4}, {4, 12}}},
    Min = {{{4, 8}, {12, 8}}},
    Check = {{{3.5, 8.5}, {6.5, 11.5}, {12.5, 4.5}}},
    Chevron = {{{5, 6.5}, {8, 9.5}, {11, 6.5}}},
    Search = {{{10.6, 10.6}, {14, 14}}, circles={{7, 7, 4.6}}},
    Logo = {{{1, 12}, {1, 2}, {12, 12}, {12, 2}}, {{16, 12}, {16, 2}}},
    fish = {{{1.5, 8}, {4.5, 5}, {8.5, 4.3}, {11.5, 5.8}, {13, 8}, {11.5, 10.2}, {8.5, 11.7}, {4.5, 11}, {1.5, 8}}, {{13, 8}, {15, 5.5}, {15, 10.5}, {13, 8}}},
    ["list-checks"] = {{{1.5, 4}, {3, 5.5}, {5.5, 3}}, {{8, 4.3}, {14.5, 4.3}}, {{1.5, 10}, {3, 11.5}, {5.5, 9}}, {{8, 10.3}, {14.5, 10.3}}},
    ["trending-up"] = {{{1.5, 12}, {6, 7.5}, {9, 10.5}, {14.5, 5}}, {{10.5, 5}, {14.5, 5}, {14.5, 9}}},
    gem = {{{4, 2.5}, {12, 2.5}, {15, 6}, {8, 14}, {1, 6}, {4, 2.5}}, {{1, 6}, {15, 6}}, {{5.8, 6}, {8, 14}, {10.2, 6}}},
    gift = {{{1.5, 5.5}, {14.5, 5.5}, {14.5, 8.5}, {1.5, 8.5}, {1.5, 5.5}}, {{2.5, 8.5}, {2.5, 14}, {13.5, 14}, {13.5, 8.5}}, {{8, 5.5}, {8, 14}},
        {{8, 5.5}, {5.5, 2.5}, {3.8, 3.4}, {4.6, 5.5}}, {{8, 5.5}, {10.5, 2.5}, {12.2, 3.4}, {11.4, 5.5}}},
    coins = {{{9.5, 4.5}, {11, 4.3}}, circles={{6, 6.5, 4.5}, {10.8, 10.2, 3.8}}},
    map = {{{1.5, 4}, {5.5, 2}, {10.5, 4}, {14.5, 2}, {14.5, 12}, {10.5, 14}, {5.5, 12}, {1.5, 14}, {1.5, 4}}, {{5.5, 2}, {5.5, 12}}, {{10.5, 4}, {10.5, 14}}},
    ["book-open"] = {{{8, 4}, {5, 2.5}, {1.5, 2.5}, {1.5, 12.5}, {5, 12.5}, {8, 14}, {11, 12.5}, {14.5, 12.5}, {14.5, 2.5}, {11, 2.5}, {8, 4}}, {{8, 4}, {8, 14}}},
    user = {{{2.5, 14.5}, {3.5, 11.5}, {6, 10}, {10, 10}, {12.5, 11.5}, {13.5, 14.5}}, circles={{8, 5, 3}}},
    eye = {{{1, 8}, {4, 4.5}, {8, 3}, {12, 4.5}, {15, 8}, {12, 11.5}, {8, 13}, {4, 11.5}, {1, 8}}, circles={{8, 8, 2.2}}},
    Grip = {{{14, 7}, {7, 14}}, {{14, 11}, {11, 14}}},
    Keyboard = {{{1.5, 4}, {14.5, 4}, {14.5, 12}, {1.5, 12}, {1.5, 4}}, {{4.5, 9.5}, {11.5, 9.5}}, {{4, 6.5}, {4.6, 6.5}}, {{7.7, 6.5}, {8.3, 6.5}}, {{11.4, 6.5}, {12, 6.5}}},
    ["egg"] = {{{8, 2.4}, {8.8, 2.52}, {9.6, 2.87}, {10.36, 3.44}, {11.09, 4.22}, {11.74, 5.16}, {12.3, 6.23}, {12.73, 7.39}, {13, 8.6}, {12.9, 9.81}, {12.62, 10.97}, {12.16, 12.04}, {11.54, 12.98}, {10.78, 13.76}, {9.91, 14.33}, {8.98, 14.68}, {8, 14.8}, {7.02, 14.68}, {6.09, 14.33}, {5.22, 13.76}, {4.46, 12.98}, {3.84, 12.04}, {3.38, 10.97}, {3.1, 9.81}, {3, 8.6}, {3.27, 7.39}, {3.7, 6.23}, {4.26, 5.16}, {4.91, 4.22}, {5.64, 3.44}, {6.4, 2.87}, {7.2, 2.52}, {8, 2.4}}},
    ["house"] = {{{1.8, 7.6}, {8, 2}, {14.2, 7.6}}, {{3.5, 6.2}, {3.5, 14}, {12.5, 14}, {12.5, 6.2}}, {{6.6, 14}, {6.6, 10}, {9.4, 10}, {9.4, 14}}},
    ["server"] = {{{2, 2}, {14, 2}, {14, 7}, {2, 7}, {2, 2}}, {{2, 9}, {14, 9}, {14, 14}, {2, 14}, {2, 9}}, {{4.6, 4.5}, {5, 4.5}}, {{4.6, 11.5}, {5, 11.5}}},
    ["crosshair"] = {{{8, 1}, {8, 4.3}}, {{8, 11.7}, {8, 15}}, {{1, 8}, {4.3, 8}}, {{11.7, 8}, {15, 8}}, circles={{8, 8, 5.4}}},
    ["box"] = {{{8, 1.5}, {14, 4.8}, {14, 11.2}, {8, 14.5}, {2, 11.2}, {2, 4.8}, {8, 1.5}}, {{2, 4.8}, {8, 8}, {14, 4.8}}, {{8, 8}, {8, 14.5}}},
    ["package"] = {{{8, 1.5}, {14, 4.8}, {14, 11.2}, {8, 14.5}, {2, 11.2}, {2, 4.8}, {8, 1.5}}, {{2, 4.8}, {8, 8}, {14, 4.8}}, {{8, 8}, {8, 14.5}}, {{5, 3.15}, {11, 6.4}}},
    ["sword"] = {{{14.5, 1.5}, {14.5, 4.6}, {6.6, 12.5}, {3.5, 9.4}, {11.4, 1.5}, {14.5, 1.5}}, {{2.4, 8.4}, {7.6, 13.6}}, {{4.6, 11.4}, {1.8, 14.2}}},
    ["flame"] = {{{8, 1.5}, {10.6, 4.6}, {12.6, 7.8}, {12.8, 10.6}, {11.3, 13.4}, {8, 14.6}, {4.7, 13.4}, {3.2, 10.6}, {3.6, 7.8}, {5.4, 6}, {5.9, 8.6}, {7.3, 6.8}, {7.6, 4}, {8, 1.5}}},
    ["heart"] = {{{8, 14}, {2.4, 8.4}, {1.4, 5.6}, {2.6, 3}, {5.2, 2.1}, {8, 4.2}, {10.8, 2.1}, {13.4, 3}, {14.6, 5.6}, {13.6, 8.4}, {8, 14}}},
    ["hammer"] = {{{6.4, 4.6}, {9.4, 1.6}, {14.4, 6.6}, {11.4, 9.6}, {6.4, 4.6}}, {{9.3, 7.6}, {2, 14.9}}},
    ["baby"] = {{{6.2, 6.4}, {6.3, 6.4}}, {{9.7, 6.4}, {9.8, 6.4}}, {{6.3, 9.4}, {8, 10.3}, {9.7, 9.4}}, {{6.6, 1.9}, {8, 3.2}}, circles={{8, 8, 6.2}}},
    ["drumstick"] = {{{8.3, 9.2}, {4.4, 13.1}}, circles={{10.6, 6, 4.2}, {3.1, 12.3, 1.2}, {4.6, 14, 1.2}}},
    ["castle"] = {{{1.5, 14.5}, {1.5, 3.5}, {4, 3.5}, {4, 5.8}, {6.6, 5.8}, {6.6, 3.5}, {9.4, 3.5}, {9.4, 5.8}, {12, 5.8}, {12, 3.5}, {14.5, 3.5}, {14.5, 14.5}, {1.5, 14.5}}, {{6.4, 14.5}, {6.4, 11}, {9.6, 11}, {9.6, 14.5}}},
    ["map-pin"] = {{{8, 14.6}, {3.6, 8.8}, {3, 6}, {4.4, 2.9}, {8, 1.5}, {11.6, 2.9}, {13, 6}, {12.4, 8.8}, {8, 14.6}}, circles={{8, 6, 2}}},
}
GEOMETRY.cloud = {{{4.4, 12.6}, {2.6, 11.9}, {1.6, 10.3}, {1.8, 8.5}, {3, 7.1}, {4.4, 6.7}, {5, 4.9}, {6.5, 3.6}, {8.5, 3.3}, {10.3, 4.1},
    {11.4, 5.7}, {11.6, 6.9}, {13.2, 7.4}, {14.3, 8.8}, {14.3, 10.6}, {13.2, 12}, {11.7, 12.6}, {4.4, 12.6}}}
GEOMETRY.swap = {{{2, 5.2}, {13.5, 5.2}}, {{10.6, 2.4}, {13.5, 5.2}, {10.6, 8}}, {{14, 10.8}, {2.5, 10.8}}, {{5.4, 8}, {2.5, 10.8}, {5.4, 13.6}}}
GEOMETRY.tag = {{{1.8, 1.8}, {7.6, 1.8}, {14.2, 8.4}, {8.4, 14.2}, {1.8, 7.6}, {1.8, 1.8}}, circles={{4.9, 4.9, 1}}}
GEOMETRY.settings = GEOMETRY.Gear
GEOMETRY.Settings = GEOMETRY.Gear

-- Made by scripts/icons.mjs in the website project. Icons: Lucide (lucide.dev, ISC license).
local LUCIDE = {File="lucide-2.png", Size=48, At={["Download"]={0, 0}, ["Play"]={52, 0}, ["Gear"]={104, 0}, ["Folder"]={156, 0}, ["Stack"]={208, 0}, ["X"]={260, 0}, ["Min"]={312, 0}, ["Check"]={364, 0}, ["Chevron"]={416, 0}, ["Search"]={468, 0}, ["Grip"]={520, 0}, ["Keyboard"]={572, 0}, ["scroll"]={0, 52}, ["message"]={52, 52}, ["refresh"]={104, 52}, ["code"]={156, 52}, ["sliders"]={208, 52}, ["swap"]={260, 52}, ["discord"]={312, 52}, ["fish"]={364, 52}, ["list-checks"]={416, 52}, ["trending-up"]={468, 52}, ["gem"]={520, 52}, ["gift"]={572, 52}, ["coins"]={0, 104}, ["map"]={52, 104}, ["book-open"]={104, 104}, ["user"]={156, 104}, ["eye"]={208, 104}, ["egg"]={260, 104}, ["house"]={312, 104}, ["server"]={364, 104}, ["crosshair"]={416, 104}, ["box"]={468, 104}, ["sword"]={520, 104}, ["flame"]={572, 104}, ["heart"]={0, 156}, ["hammer"]={52, 156}, ["baby"]={104, 156}, ["drumstick"]={156, 156}, ["castle"]={208, 156}, ["map-pin"]={260, 156}, ["package"]={312, 156}, ["cloud"]={364, 156}, ["tag"]={416, 156}, ["star"]={468, 156}, ["globe"]={520, 156}, ["copy"]={572, 156}, ["hash"]={0, 208}, ["upload"]={52, 208}, ["flask-conical"]={104, 208}, ["paw-print"]={156, 208}, ["pickaxe"]={208, 208}, ["bell"]={260, 208}, ["gamepad-2"]={312, 208}, ["shopping-cart"]={364, 208}, ["handshake"]={416, 208}, ["calendar-days"]={468, 208}, ["compass"]={520, 208}, ["waves"]={572, 208}, ["shuffle"]={0, 260}, ["flag"]={52, 260}, ["trash-2"]={104, 260}, ["shell"]={156, 260}, ["fish-symbol"]={208, 260}, ["wand-sparkles"]={260, 260}, ["users"]={312, 260}, ["shield"]={364, 260}, ["zap"]={416, 260}, ["dices"]={468, 260}, ["chart-no-axes-column"]={520, 260}, ["tree-pine"]={572, 260}, ["snowflake"]={0, 312}, ["Bulb"]={52, 312}, ["BulbCap"]={104, 312}, ["Glow"]={156, 312}}}
do
    local path = "VXNQR/lib/" .. LUCIDE.File
    pcall(function()
        for _, p in {"VXNQR", "VXNQR/lib"} do if not isfolder(p) then makefolder(p) end end
        if not isfile(path) or #readfile(path) < 2000 then
            local site = getgenv and type(getgenv().VXNQRSite) == "string" and getgenv().VXNQRSite or "https://etherealhub.cc"
            local data = game:HttpGet(site .. "/lib/" .. LUCIDE.File)
            if type(data) == "string" and data:sub(2, 4) == "PNG" then writefile(path, data) end
        end
        LUCIDE.Image = isfile(path) and getcustomasset(path) or nil
    end)
end
local ICON_DIR = "VXNQR/lib/icons"
local iconCache = {}
local function iconAsset(name)
    if iconCache[name] ~= nil then return iconCache[name] end
    local ok, id = pcall(function()
        local file = ICON_DIR .. "/" .. name .. ".png"
        return isfile(file) and getcustomasset(file) or nil
    end)
    iconCache[name] = ok and id or false
    return iconCache[name]
end
local function drawIcon(parent, name, color, thickness, scale)
    scale = scale or 1
    if name == "settings" or name == "Settings" then name = "Gear" end
    if not GEOMETRY[name] and not LUCIDE.At[name] then name = "Stack" end
    local at = LUCIDE.Image and LUCIDE.At[name]
    if at then
        local img = new("ImageLabel", {Size=UDim2.fromOffset(16 * scale, 16 * scale), BackgroundTransparency=1, Image=LUCIDE.Image, ImageColor3=color,
            ImageRectOffset=Vector2.new(at[1], at[2]), ImageRectSize=Vector2.new(LUCIDE.Size, LUCIDE.Size), Parent=parent})
        return {Frame=img, SetColor=function(c3) img.ImageColor3 = c3 end, Tween=function(c3, ms) tween(img, ms, {ImageColor3=c3}) end}
    end
    if not GEOMETRY[name] then name = "Stack" end
    local asset = iconAsset(name)
    if asset then
        local w, h = 16, 16
        if name == "Logo" then w, h = 17, 14 end
        local img = new("ImageLabel", {Size=UDim2.fromOffset(w * scale, h * scale), BackgroundTransparency=1, Image=asset, ImageColor3=color,
            ScaleType=Enum.ScaleType.Fit, Parent=parent})
        local api = {Frame=img}
        function api.SetColor(c3) img.ImageColor3 = c3 end
        function api.Tween(c3, ms) tween(img, ms, {ImageColor3=c3}) end
        return api
    end
    local geo = GEOMETRY[name]
    thickness = thickness or 1.45
    local holder = new("Frame", {Size=UDim2.fromOffset(16 * scale, 16 * scale), BackgroundTransparency=1, Parent=parent})
    local parts = {}
    for _, poly in ipairs(geo) do
        for i = 1, #poly - 1 do
            local a = Vector2.new(poly[i][1], poly[i][2]) * scale
            local b = Vector2.new(poly[i + 1][1], poly[i + 1][2]) * scale
            local d, mid = b - a, (a + b) / 2
            table.insert(parts, new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromOffset(mid.X, mid.Y),
                Size=UDim2.fromOffset(d.Magnitude + thickness, thickness), Rotation=math.deg(math.atan2(d.Y, d.X)),
                BackgroundColor3=color, BorderSizePixel=0, Parent=holder}, {corner(thickness)}))
        end
    end
    for _, c in geo.circles or {} do
        local ring = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromOffset(c[1] * scale, c[2] * scale),
            Size=UDim2.fromOffset(c[3] * 2 * scale, c[3] * 2 * scale), BackgroundTransparency=1, Parent=holder}, {corner(100)})
        local s = stroke(color, thickness)
        s.Parent = ring
        table.insert(parts, s)
    end
    local api = {Frame=holder}
    function api.SetColor(c3) for _, p in parts do if p:IsA("UIStroke") then p.Color = c3 else p.BackgroundColor3 = c3 end end end
    function api.Tween(c3, ms)
        for _, p in parts do if p:IsA("UIStroke") then tween(p, ms, {Color=c3}) else tween(p, ms, {BackgroundColor3=c3}) end end
    end
    return api
end
Library.DrawIcon = drawIcon

-- Hover layer (White, .08 hover, .14 pressed) used by every button
local function hoverLayer(button, radius, padX)
    padX = padX or 0
    local h = new("Frame", {Position=UDim2.fromOffset(-padX, 0), Size=UDim2.new(1, padX * 2, 1, 0), BackgroundColor3=Color3.new(1, 1, 1), BackgroundTransparency=1, ZIndex=0, Parent=button}, {corner(radius or 11)})
    local over, down = false, false
    local function paint() tween(h, 90, {BackgroundTransparency=down and 0.86 or over and 0.92 or 1}) end
    button.MouseEnter:Connect(function() over = true paint() end)
    button.MouseLeave:Connect(function() over = false down = false paint() end)
    button.MouseButton1Down:Connect(function() down = true paint() end)
    button.MouseButton1Up:Connect(function() down = false paint() end)
    return h
end

-- Button styles: Default (#262626 + Line), Quiet (transparent, Secondary), Primary (Silver, AccentInk)
local function makeButton(parent, kind, label, opts)
    opts = opts or {}
    local isPrimary, isQuiet = kind == "Primary", kind == "Quiet"
    local b = new("TextButton", {AutoButtonColor=false, Text=label or "", FontFace=isPrimary and BOLD or SEMI, TextSize=opts.TextSize or (isPrimary and 14 or 13),
        TextColor3=isPrimary and R.AccentInk or isQuiet and R.Secondary or R.Ink,
        BackgroundColor3=isPrimary and Color3.new(1, 1, 1) or R.ButtonBg, BackgroundTransparency=isQuiet and 1 or 0,
        Size=opts.Size or UDim2.new(1, 0, 0, isPrimary and 42 or 34), AutomaticSize=opts.AutoX and Enum.AutomaticSize.X or Enum.AutomaticSize.None,
        Position=opts.Position or UDim2.new(), AnchorPoint=opts.AnchorPoint or Vector2.zero, LayoutOrder=opts.LayoutOrder or 0, Parent=parent},
        {corner(12), pad(opts.PadX or 12, 0)})
    if isPrimary then
        silver().Parent = b
        stroke(R.PrimaryEdge).Parent = b
        -- A UIGradient tints the button's own text too, so the label is a child that mirrors b.Text
        b.TextTransparency = 1
        local lbl = new("TextLabel", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, Text=b.Text, FontFace=b.FontFace, TextSize=b.TextSize,
            TextColor3=R.AccentInk, ZIndex=2, Parent=b})
        b:GetPropertyChangedSignal("Text"):Connect(function() lbl.Text = b.Text end)
    elseif not isQuiet then stroke(R.Line).Parent = b end
    hoverLayer(b, 11, opts.PadX or 12)
    return b
end

---------------------------------------------------------------------------------------------------
-- ScreenGui + notifications
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
local old = parentGui:FindFirstChild("ethereal_ui")
if old then old:Destroy() end
local ScreenGui = new("ScreenGui", {Name="ethereal_ui", IgnoreGuiInset=true, ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    DisplayOrder=1000, Parent=parentGui})
Library.ScreenGui = ScreenGui

-- Phones and tablets: no keyboard, small screens measured in points, so the 1080p rule shrank the
-- window to 40%. There the window uses its minimum size and fills the screen instead.
local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Library.IsTouch = IS_TOUCH
local BASE_W, BASE_H = 900, 600
if IS_TOUCH then BASE_W, BASE_H = 760, 500 end
-- Menu size: a zoom on top of the fitted scale. Phones fill the screen, so dragging the corner there zooms instead.
local ZOOM_FILE = "VXNQR/lib/menu_zoom.json"
Library.Zoom = 1
pcall(function() local z = tonumber(Http:JSONDecode(readfile(ZOOM_FILE)).Z) if z then Library.Zoom = math.clamp(z, 0.4, 1) end end)
local function baseFit(small)
    local vp = workspace.CurrentCamera.ViewportSize
    if IS_TOUCH and not small then
        return math.clamp(math.min(vp.X * 0.97 / BASE_W, vp.Y * 0.95 / BASE_H), 0.4, 1.6)
    end
    -- never shrink below full size just because the screen is under 1080p (emulators report ~600px tall and text went tiny)
    return math.clamp(math.min(math.max(vp.Y / 1080, 1), vp.X * 0.95 / BASE_W, vp.Y * 0.92 / BASE_H), 0.4, 1.6)
end
local function fitScale(small) return baseFit(small) * (small and 1 or Library.Zoom) end
local scales = {}
local function scaled(parent, small)
    local s = new("UIScale", {Scale=fitScale(small), Parent=parent})
    table.insert(scales, {s, small})
    return s
end
track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    for _, u in scales do u[1].Scale = fitScale(u[2]) end
end))
function Library:SetZoom(z, save)
    Library.Zoom = math.clamp(tonumber(z) or 1, 0.4, 1)
    for _, u in scales do u[1].Scale = fitScale(u[2]) end
    if save ~= false then pcall(writefile, ZOOM_FILE, Http:JSONEncode({Z=Library.Zoom})) end
end

local toastHolder = new("Frame", {AnchorPoint=Vector2.new(1, 1), Position=UDim2.new(1, -20, 1, -20), Size=UDim2.fromOffset(320, 600),
    BackgroundTransparency=1, Parent=ScreenGui}, {new("UIListLayout", {Padding=UDim.new(0, 8), SortOrder=Enum.SortOrder.LayoutOrder,
    VerticalAlignment=Enum.VerticalAlignment.Bottom, HorizontalAlignment=Enum.HorizontalAlignment.Right})})
scaled(toastHolder, true)

-- The game scripts' status HUD sits bottom-left, over the touch joystick and the first hotbar slot.
-- On touch devices put it top-centre instead, and never let it take touches.
if IS_TOUCH then
    local function moveHud(c)
        if c.Name ~= "VXNQR_HUD" or not c:IsA("GuiObject") then return end
        task.defer(function()
            c.AnchorPoint = Vector2.new(0.5, 0)
            c.Position = UDim2.new(0.5, 0, 0, 58)
            c.Active = false
            c.ZIndex = 0 -- under the menu window when both are up
            c.BackgroundTransparency = math.max(c.BackgroundTransparency, 0.25)
        end)
    end
    track(ScreenGui.ChildAdded:Connect(moveHud))
end

function Library:Notify(info, time)
    if Library.Unloaded then return end
    if type(info) ~= "table" then info = {Description=tostring(info), Time=time} end
    local title, desc = info.Title or "ethereal.cc", info.Description or info.Text or ""
    local slot = new("Frame", {Size=UDim2.fromOffset(320, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1,
        LayoutOrder=nextOrder(), Parent=toastHolder})
    local card = new("CanvasGroup", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Chrome,
        GroupTransparency=1, Position=UDim2.fromOffset(24, 0), Parent=slot}, {corner(14), rim(), pad(16, 13), list(4)})
    local head = new("Frame", {Size=UDim2.new(1, 0, 0, 18), BackgroundTransparency=1, LayoutOrder=1, Parent=card})
    local logo = drawIcon(head, "Logo", Color3.new(1, 1, 1), 1.4, 0.8)
    if logo.Frame:IsA("ImageLabel") then logoGradient(logo.Frame) end
    logo.Frame.Position = UDim2.fromOffset(0, 3)
    text({Parent=head, Position=UDim2.fromOffset(21, 0), Size=UDim2.new(1, -21, 1, 0), Text=title, TextSize=14, FontFace=SEMI,
        TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
    if desc ~= "" then
        text({Parent=card, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=desc, TextSize=13, TextColor3=R.Muted,
            TextWrapped=true, LayoutOrder=2})
    end
    tween(card, 160, {GroupTransparency=0, Position=UDim2.new()})
    task.delay(info.Time or 5, function()
        if not slot.Parent then return end
        tween(card, 120, {GroupTransparency=1, Position=UDim2.fromOffset(24, 0)}).Completed:Wait()
        slot:Destroy()
    end)
end

---------------------------------------------------------------------------------------------------
-- Keybinds
local capturing
local function keyName(v)
    if typeof(v) == "EnumItem" then return v.Name end
    if type(v) == "table" then return v.Value end
    return v
end

-- Menu extras, each one can be switched off in Settings
Library.Extras = {RunCount=false, Binds=false, BindPopup=false, Reset=false, Fold=false}
Library.ExtrasHooks = {}
local EXTRAS_FILE = "VXNQR/lib/menu_extras.json"
pcall(function() for k, v in Http:JSONDecode(readfile(EXTRAS_FILE)) do if type(v) == "boolean" and Library.Extras[k] ~= nil then Library.Extras[k] = v end end end)
function Library:SetExtra(name, on)
    Library.Extras[name] = on == true
    pcall(function() writefile(EXTRAS_FILE, Http:JSONEncode(Library.Extras)) end)
    for _, fn in Library.ExtrasHooks do task.spawn(safe, fn) end
end
-- Keys bound to toggles with right-click, saved per game
Library.ToggleBinds = (function()
    local file = "VXNQR/lib/binds_" .. tostring(game.GameId) .. ".json"
    local saved, live = {}, {}
    pcall(function() for k, v in Http:JSONDecode(readfile(file)) do if type(v) == "string" then saved[k] = v end end end)
    local B = {}
    function B.Get(id) return saved[id] end
    function B.Attach(id, key, t) live[id] = {Key=key, T=t} end
    function B.Set(id, key, t)
        saved[id] = key
        live[id] = key and {Key=key, T=t} or nil
        pcall(function() writefile(file, Http:JSONEncode(saved)) end)
    end
    table.insert(Library.Connections, UserInputService.InputBegan:Connect(function(input, processed)
        if not Library.Extras.Binds or capturing or processed or UserInputService:GetFocusedTextBox() or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local flipped = {}
        for _, b in live do
            if b.Key == input.KeyCode.Name and not b.T.Disabled then
                b.T:SetValue(not b.T.Value)
                table.insert(flipped, (b.T.Text or "Toggle") .. (b.T.Value and " on" or " off"))
            end
        end
        if #flipped > 0 and Library.Extras.BindPopup then
            Library:Notify({Title=input.KeyCode.Name, Description=table.concat(flipped, ", "), Time=1.5})
        end
    end))
    return B
end)()
function Library:OnUnload(fn) table.insert(Library.UnloadCallbacks, fn) end
function Library:Unload()
    if Library.Unloaded then return end
    Library.Unloaded = true
    for _, fn in Library.UnloadCallbacks do safe(fn) end
    for _, c in Library.Connections do pcall(function() c:Disconnect() end) end
    ScreenGui:Destroy()
end
function Library:UpdateColorsUsingRegistry() end
function Library:SetWatermarkVisibility() end
function Library:SetWatermark() end
function Library:Toggle(show)
    for _, w in Library.Windows do
        if show == nil then w:SetVisible(not w.Visible) else w:SetVisible(show) end
    end
end

---------------------------------------------------------------------------------------------------
-- Window
-- Christmas lights along the top edge of the menu, 1 December to 6 January (the player's own clock).
-- Only an ornament: no colours of the theme change, it never takes clicks, and it stops while the menu is hidden.
local LIGHTS_FILE = "VXNQR/lib/lights.txt"
local lightHolders = {}
Library.LightsSeason = (function() local d = os.date("*t") return d.month == 12 or (d.month == 1 and d.day <= 6) end)()
Library.LightsOn = select(2, pcall(function() return isfile(LIGHTS_FILE) and readfile(LIGHTS_FILE) == "off" end)) ~= true
function Library:SetLights(on)
    Library.LightsOn = on == true
    for _, h in lightHolders do h.Visible = Library.LightsOn end
    pcall(writefile, LIGHTS_FILE, on and "on" or "off")
end
-- Live weather sky behind the Home greeting. Off = the plain card from before.
local LIVESKY_FILE = "VXNQR/lib/livesky.txt"
Library.LiveSkyOn = select(2, pcall(function() return isfile(LIVESKY_FILE) and readfile(LIVESKY_FILE) == "off" end)) ~= true
Library.LiveSkyHooks = {}
function Library:SetLiveSky(on)
    Library.LiveSkyOn = on == true
    pcall(writefile, LIVESKY_FILE, on and "on" or "off")
    for _, fn in Library.LiveSkyHooks do task.spawn(safe, fn, Library.LiveSkyOn) end
end
local function addLights(frame)
    if not Library.LightsSeason then return end
    if not LUCIDE.Image then return end -- the drawings are on the icon sheet
    local COLORS = {Color3.fromRGB(255, 70, 62), Color3.fromRGB(255, 190, 70), Color3.fromRGB(62, 205, 112), Color3.fromRGB(86, 160, 255)}
    local WIRE = Color3.fromRGB(58, 84, 66)
    local holder = new("Frame", {Name="Lights", Size=UDim2.new(1, 0, 0, 1), BackgroundTransparency=1, ZIndex=3, Visible=Library.LightsOn, Parent=frame})
    table.insert(lightHolders, holder)
    local bulbs = {}
    local function picture(name, size, z, parent, color)
        local at = LUCIDE.At[name]
        return new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.fromOffset(size, size), BackgroundTransparency=1,
            Image=LUCIDE.Image, ImageRectOffset=Vector2.new(at[1], at[2]), ImageRectSize=Vector2.new(LUCIDE.Size, LUCIDE.Size),
            ImageColor3=color or Color3.new(1, 1, 1), ZIndex=z, Parent=parent})
    end
    local SIZE, PER, PIECES = 20, 3, 18
    local function build()
        holder:ClearAllChildren()
        table.clear(bulbs)
        local left, right = 14, frame.Size.X.Offset - 14
        local swags = math.max(3, math.floor((right - left) / 132 + 0.5))
        local span = (right - left) / swags
        local function wire(t) return -2 + 5 * 4 * t * (1 - t) end
        for s = 0, swags - 1 do
            local x0 = left + span * s
            for i = 1, PIECES do
                local a, b = (i - 1) / PIECES, i / PIECES
                local dx, dy = span / PIECES, wire(b) - wire(a)
                new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromOffset(x0 + span * (a + b) / 2, (wire(a) + wire(b)) / 2),
                    Size=UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 1.6), Rotation=math.deg(math.atan2(dy, dx)), BackgroundColor3=WIRE, BorderSizePixel=0,
                    ZIndex=4, Parent=holder})
            end
            for i = 1, PER do
                local t = (i - 0.5) / PER
                local n = #bulbs
                local color = COLORS[n % #COLORS + 1]
                -- each one hangs a little differently, so it looks strung by hand
                local tilt = (0.5 - t) * -22 + ((n * 37) % 9 - 4)
                local spot = new("Frame", {AnchorPoint=Vector2.new(0.5, 0), Position=UDim2.fromOffset(x0 + span * t, wire(t) - 1.5), Size=UDim2.fromOffset(SIZE, SIZE),
                    BackgroundTransparency=1, Rotation=tilt, ZIndex=3, Parent=holder})
                local glow = picture("Glow", 46, 3, spot, color)
                glow.Position = UDim2.fromScale(0.5, 0.6)
                local bulb = picture("Bulb", SIZE, 5, spot, color)
                picture("BulbCap", SIZE, 6, spot)
                table.insert(bulbs, {Bulb=bulb, Glow=glow, Color=color, Dim=color:Lerp(Color3.new(0, 0, 0), 0.3)})
            end
        end
    end
    build()
    local built, token = frame.Size.X.Offset, 0
    track(frame:GetPropertyChangedSignal("Size"):Connect(function()
        token += 1
        local mine = token
        task.delay(0.15, function()
            if mine == token and not Library.Unloaded and math.abs(frame.Size.X.Offset - built) > 1 then built = frame.Size.X.Offset build() end
        end)
    end))
    -- A slow twinkle: every other light softens, then they swap.
    task.spawn(function()
        local step = 0
        while not Library.Unloaded and frame.Parent do
            task.wait(1.8)
            if frame.Visible and holder.Visible then
                step = 1 - step
                for i, b in bulbs do
                    local on = i % 2 == step
                    tween(b.Bulb, 1100, {ImageColor3=on and b.Color or b.Dim}, Enum.EasingStyle.Sine)
                    tween(b.Glow, 1100, {ImageTransparency=on and 0.1 or 0.75}, Enum.EasingStyle.Sine)
                end
            end
        end
    end)
end
function Library:CreateWindow(info)
    info = info or {}
    local Window = {Tabs={}, Visible=info.AutoShow ~= false}
    table.insert(Library.Windows, Window)

    local frame = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.fromOffset(BASE_W, BASE_H),
        BackgroundColor3=R.Canvas, Visible=Window.Visible, Parent=ScreenGui}, {corner(15), stroke(R.WindowEdge)})
    local frameScale = scaled(frame)
    Window.MainFrame = frame
    local SIZE_FILE = "VXNQR/lib/window_" .. tostring(info.Title or "ui"):gsub("[^%w]", "") .. ".json"
    pcall(function()
        local saved = Http:JSONDecode(readfile(SIZE_FILE))
        if IS_TOUCH then return end
        frame.Size = UDim2.fromOffset(math.max(760, saved.W), math.max(500, saved.H))
    end)
    Window.Holder = frame

    -- Title row (Height 65, Margin 16,0,12,0): brand pill (CornerRadius 19,9,9,19) + step pill (9,19,19,9)
    local function pill(leftR, rightR)
        local holder = new("Frame", {Position=UDim2.fromOffset(16, 13.5), Size=UDim2.fromOffset(60, 38), BackgroundTransparency=1, Parent=frame})
        local bg = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, Parent=holder})
        local function setWidth(w)
            holder.Size = UDim2.fromOffset(w, 38)
            bg:ClearAllChildren()
            local half = math.floor(w / 2)
            local function side(x, cw, r)
                local clip = new("Frame", {Position=UDim2.fromOffset(x, -3), Size=UDim2.fromOffset(cw, 44), BackgroundTransparency=1, ClipsDescendants=true, Parent=bg})
                new("Frame", {Position=UDim2.fromOffset(-x, 3), Size=UDim2.fromOffset(w, 38), BackgroundColor3=R.Chrome, Parent=clip}, {corner(r), rim()})
            end
            side(-3, half + 3, leftR)
            side(half, w - half + 3, rightR)
        end
        return holder, setWidth
    end
    local title = info.Title or "ethereal.cc"
    local brand, setBrandW = pill(19, 9)
    local logo = drawIcon(brand, "Logo", Color3.new(1, 1, 1), 1.55, 1)
    logo.Frame.Position = UDim2.fromOffset(13, 12)
    if logo.Frame:IsA("ImageLabel") then logoGradient(logo.Frame) end
    text({Parent=brand, Position=UDim2.fromOffset(39, 0), Size=UDim2.new(1, -39, 1, 0), Text=title, TextSize=15, FontFace=SEMI,
        TextYAlignment=Enum.TextYAlignment.Center})
    local brandW = math.ceil(39 + measure(title, 15, SEMI) + 14)
    setBrandW(brandW)
    local step, setStepW = pill(9, 19)
    step.Position = UDim2.fromOffset(16 + brandW + 5, 13.5)
    local stepLabel = text({Parent=step, Position=UDim2.fromOffset(13, 0), Size=UDim2.new(1, -26, 1, 0), Text="", TextSize=13, TextColor3=R.Muted,
        TextYAlignment=Enum.TextYAlignment.Center})
    local function setStep(t)
        stepLabel.Text = t
        task.spawn(function() if stepLabel.Text == t then setStepW(math.ceil(26 + measure(t, 13, REG))) end end)
    end

    local function titleControl(iconName, x)
        local b = new("TextButton", {AutoButtonColor=false, Text="", BackgroundTransparency=1, Size=UDim2.fromOffset(36, 32), AnchorPoint=Vector2.new(1, 0),
            Position=UDim2.new(1, x, 0, 16.5), Parent=frame}, {corner(12)})
        hoverLayer(b, 11)
        local ic = drawIcon(b, iconName, R.Secondary)
        ic.Frame.Position = UDim2.fromOffset(10, 8)
        return b
    end
    local closeBtn = titleControl("X", -12)
    local minBtn = titleControl("Min", -48)
    local searchBtn = titleControl("Search", -84)
    safe(addLights, frame, Window)

    -- Body: sidebar card + scrolling pages
    local TOP, SIDE_W = 65, 196
    local sidebar = new("Frame", {Position=UDim2.fromOffset(16, TOP), Size=UDim2.new(0, SIDE_W, 1, -TOP - 16), BackgroundColor3=R.Panel, Parent=frame},
        {corner(20), rim()})
    local tabList = new("ScrollingFrame", {Position=UDim2.fromOffset(9, 9), Size=UDim2.new(1, -18, 1, -58), BackgroundTransparency=1, BorderSizePixel=0,
        ScrollBarThickness=0, ScrollBarImageTransparency=1, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y, Parent=sidebar}, {list(3), pad(1, 1, 1, 1)})
    local footer = text({Parent=sidebar, AnchorPoint=Vector2.new(0, 1), Position=UDim2.new(0, 18, 1, -14), Size=UDim2.new(1, -36, 0, 30),
        Text=info.Footer or "", TextSize=12, TextColor3=R.Muted, TextWrapped=true, TextYAlignment=Enum.TextYAlignment.Bottom})
    local pagesHolder = new("Frame", {Position=UDim2.fromOffset(16 + SIDE_W + 12, TOP), Size=UDim2.new(1, -(16 + SIDE_W + 12) - 10, 1, -TOP - 34),
        BackgroundTransparency=1, ClipsDescendants=true, Parent=frame})
    local status = text({Parent=frame, AnchorPoint=Vector2.new(1, 1), Position=UDim2.new(1, -30, 1, -9), Size=UDim2.fromOffset(200, 16), Text="", TextSize=12,
        TextColor3=R.Muted, TextXAlignment=Enum.TextXAlignment.Right, TextYAlignment=Enum.TextYAlignment.Center})

    -- Overlay + dialog (Background #A60A0A0A, DialogCard 449 wide, Padding 18, CornerRadius 18)
    local overlay = new("TextButton", {Size=UDim2.fromScale(1, 1), BackgroundColor3=R.Overlay, BackgroundTransparency=1 - 0xA6 / 255, AutoButtonColor=false,
        Text="", Visible=false, ZIndex=50, Parent=frame}, {corner(14)})
    local dialog = new("CanvasGroup", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.fromOffset(449, 300),
        BackgroundColor3=R.Chrome, GroupTransparency=1, Parent=overlay}, {corner(18), rim()})
    local dialogTitle = text({Parent=dialog, Position=UDim2.fromOffset(18, 18), Size=UDim2.new(1, -72, 0, 32), TextSize=22, FontFace=SEMI,
        TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
    local dialogClose = new("TextButton", {AutoButtonColor=false, Text="", BackgroundTransparency=1, Size=UDim2.fromOffset(36, 32), AnchorPoint=Vector2.new(1, 0),
        Position=UDim2.new(1, -18, 0, 18), Parent=dialog}, {corner(12)})
    hoverLayer(dialogClose, 11)
    drawIcon(dialogClose, "X", R.Secondary).Frame.Position = UDim2.fromOffset(10, 8)
    local dialogBody = new("Frame", {Position=UDim2.fromOffset(18, 62), Size=UDim2.new(1, -36, 1, -80), BackgroundTransparency=1, Parent=dialog})
    local dismissing, onDismiss = false, nil
    local function openDialog(title, height)
        dialogTitle.Text = title
        dialog.Size = UDim2.fromOffset(449, math.min(height, 520))
        dismissing = false
        overlay.Visible = true
        tween(dialog, 120, {GroupTransparency=0})
    end
    local function closeDialog()
        if not overlay.Visible or dismissing then return end
        dismissing = true
        local cb = onDismiss
        onDismiss = nil
        safe(cb)
        tween(dialog, 90, {GroupTransparency=1}).Completed:Connect(function()
            if dismissing then overlay.Visible = false dismissing = false dialogBody:ClearAllChildren() end
        end)
    end
    dialogClose.MouseButton1Click:Connect(closeDialog)
    overlay.MouseButton1Click:Connect(function()
        local m = UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
        local a, s = dialog.AbsolutePosition, dialog.AbsoluteSize
        if m.X < a.X or m.X > a.X + s.X or m.Y < a.Y or m.Y > a.Y + s.Y then closeDialog() end
    end)
    track(UserInputService.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.Escape and overlay.Visible then closeDialog() end end))
    Window.CloseDialog = closeDialog
    Window._dialog = {Open=openDialog, Close=closeDialog, Body=dialogBody, SetCleanup=function(fn) onDismiss = fn end}

    -- Search field used by dropdown pickers and the window search
    local function searchField(parent, placeholder)
        local field = new("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundColor3=R.ButtonBg, Parent=parent}, {corner(12)})
        local fs = stroke(R.Line) fs.Parent = field
        local ic = drawIcon(field, "Search", R.Muted)
        ic.Frame.Position = UDim2.fromOffset(12, 10)
        local box = new("TextBox", {Position=UDim2.fromOffset(38, 0), Size=UDim2.new(1, -48, 1, 0), BackgroundTransparency=1, Text="",
            PlaceholderText=placeholder or "Search", PlaceholderColor3=R.Muted, TextColor3=R.Ink, TextSize=13, FontFace=REG, ClearTextOnFocus=false,
            TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, Parent=field})
        box.Focused:Connect(function() fs.Color = R.HoverEdge ic.Tween(R.Ink, 90) end)
        box.FocusLost:Connect(function() fs.Color = R.Line ic.Tween(R.Muted, 90) end)
        return box, field
    end
    -- Debounced text-changed hook
    local function onQuery(box, fn)
        local token = 0
        box:GetPropertyChangedSignal("Text"):Connect(function()
            token += 1
            local mine = token
            task.delay(0.1, function() if mine == token then fn(box.Text:lower()) end end)
        end)
    end
    -- List height that fits n rows of rowH (gap 5, 1px padding top and bottom) up to maxH; scrollbar only when it overflows
    local function listFit(n, rowH, maxH)
        local need = math.max(1, n) * (rowH + 5) - 5 + 2
        return math.min(need, maxH), need > maxH
    end

    -- Dropdown picker dialog (BuildPanel + BuildTemplate)
    local function openPicker(dd)
        dialogBody:ClearAllChildren()
        local info2 = dd.Info
        local y = 0
        local query = ""
        local search
        if info2.Searchable ~= false then
            search = searchField(dialogBody, "Search " .. #dd.Values .. (#dd.Values == 1 and " option" or " options"))
            y = 46
        end
        local listH, overflow = listFit(#dd.Values, 41, 290)
        local scroller = new("ScrollingFrame", {Position=UDim2.fromOffset(0, y), Size=UDim2.new(1, 0, 0, listH), BackgroundTransparency=1, BorderSizePixel=0,
            ScrollBarThickness=overflow and 3 or 0, ScrollBarImageColor3=R.Line, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollingDirection=Enum.ScrollingDirection.Y, Parent=dialogBody}, {list(5), pad(1, 1, overflow and 8 or 1, 1)})
        y += listH + 16
        local status = text({Parent=dialogBody, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -104, 0, y), Size=UDim2.new(1, -190, 0, 42), TextSize=12,
            TextColor3=R.Muted, TextXAlignment=Enum.TextXAlignment.Right, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
        local done = makeButton(dialogBody, "Primary", "Done", {Size=UDim2.fromOffset(90, 42), AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, y)})
        local clear = makeButton(dialogBody, "Quiet", "Clear", {Size=UDim2.fromOffset(0, 34), AutoX=true, PadX=12, Position=UDim2.fromOffset(-12, y + 4)})
        clear.Visible = info2.AllowNull ~= false or info2.Multi
        local LIMIT = 150
        local rows = {}
        local function selected(v) if dd.Multi then return dd.Value[v] == true end return dd.Value == v end
        local function count() local n = 0 if dd.Multi then for _, on in dd.Value do if on then n += 1 end end else n = dd.Value ~= nil and 1 or 0 end return n end
        local function paintRow(r)
            local on = selected(r.Value)
            r.Stroke.Color = on and R.Accent or R.Line
            if r.Box then
                r.Box.BackgroundColor3 = on and Color3.new(1, 1, 1) or R.ButtonBg
                r.BoxGrad.Enabled = on
                r.BoxStroke.Color = on and R.PrimaryEdge or R.Line
                r.Mark.Frame.Visible = on
            else
                r.Mark.Frame.Visible = on
            end
        end
        local function updateStatus(shown, total)
            local parts = {}
            if dd.Multi then table.insert(parts, count() .. " selected") end
            if query ~= "" then table.insert(parts, ("%d of %d match"):format(total, #dd.Values))
            elseif shown < total then table.insert(parts, ("showing %d of %d"):format(shown, total)) end
            status.Text = table.concat(parts, "  Â·  ")
        end
        local function build()
            for _, r in rows do r.Row:Destroy() end
            table.clear(rows)
            local total, shown = 0, 0
            for _, v in dd.Values do
                local s = tostring(v)
                if query == "" or s:lower():find(query, 1, true) then
                    total += 1
                    if shown < LIMIT then
                        shown += 1
                        local row = new("TextButton", {Size=UDim2.new(1, 0, 0, 41), BackgroundColor3=R.Panel, AutoButtonColor=false, Text="",
                            LayoutOrder=shown, Parent=scroller}, {corner(11)})
                        local st = stroke(R.Line) st.Parent = row
                        text({Parent=row, Position=UDim2.fromOffset(14, 0), Size=UDim2.new(1, -56, 1, 0), Text=s, TextSize=14, FontFace=SEMI,
                            TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
                        local r = {Row=row, Stroke=st, Value=v}
                        if dd.Multi then
                            local box = new("Frame", {AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -12, 0.5, 0), Size=UDim2.fromOffset(18, 18),
                                BackgroundColor3=R.ButtonBg, Parent=row}, {corner(6)})
                            r.Box, r.BoxGrad, r.BoxStroke = box, silver(), stroke(R.Line)
                            r.BoxGrad.Parent = box r.BoxStroke.Parent = box
                            r.Mark = drawIcon(box, "Check", R.AccentInk, 1.8, 0.9)
                            r.Mark.Frame.Position = UDim2.fromOffset(1.8, 1.8)
                        else
                            r.Mark = drawIcon(row, "Check", R.Ink, 1.6)
                            r.Mark.Frame.AnchorPoint = Vector2.new(1, 0.5)
                            r.Mark.Frame.Position = UDim2.new(1, -13, 0.5, 0)
                        end
                        row.MouseEnter:Connect(function() row.BackgroundColor3 = R.RowHover end)
                        row.MouseLeave:Connect(function() row.BackgroundColor3 = R.Panel end)
                        row.MouseButton1Click:Connect(function()
                            if dd.Multi then
                                local t = table.clone(dd.Value)
                                t[v] = not t[v] or nil
                                dd:SetValue(t)
                            else
                                if dd.Value == v and info2.AllowNull ~= false then dd:SetValue(nil) else dd:SetValue(v) end
                            end
                            for _, other in rows do paintRow(other) end
                            updateStatus(shown, total)
                            if not dd.Multi then task.delay(0.08, closeDialog) end
                        end)
                        paintRow(r)
                        table.insert(rows, r)
                    end
                end
            end
            if total == 0 then
                local empty = text({Parent=scroller, Size=UDim2.new(1, 0, 0, 41), Text=#dd.Values == 0 and "No options yet." or "No matches.",
                    TextSize=13, TextColor3=R.Muted, TextYAlignment=Enum.TextYAlignment.Center, TextXAlignment=Enum.TextXAlignment.Center})
                table.insert(rows, {Row=empty, Stroke={}, Value=nil, Mark={Frame={}}})
            end
            updateStatus(shown, total)
        end
        if search then
            onQuery(search, function(q) query = q build() end)
            search.FocusLost:Connect(function(enter)
                -- Enter picks the only match in a single-select list
                if enter and not dd.Multi and #rows == 1 and rows[1].Value ~= nil then
                    dd:SetValue(rows[1].Value)
                    closeDialog()
                end
            end)
        end
        done.MouseButton1Click:Connect(closeDialog)
        clear.MouseButton1Click:Connect(function()
            dd:SetValue(dd.Multi and {} or nil)
            for _, r in rows do if r.Stroke.Color then paintRow(r) end end
            build()
        end)
        build()
        openDialog(info2.Text or dd.Idx or "Choose", 62 + y + 42 + 18)
    end

    -- Tabs
    local activeTab
    local function selectTab(tab)
        if activeTab == tab then return end
        if activeTab then
            activeTab.Page.Visible = false
            activeTab.Paint(false)
        end
        activeTab = tab
        if tab.Section and not tab.Section.Open then tab.Section:SetOpen(true) end
        tab.Page.Visible = true
        tab.Page.Position = UDim2.fromOffset(0, 8)
        tween(tab.Page, 160, {Position=UDim2.new()})
        tab.Paint(true)
        setStep(tab.Name)
        if tab.OnOpen then safe(tab.OnOpen) end
    end

    -- Tabs are 36 high; when the window is too short for all of them they shrink (down to 26), after that the list scrolls
    function Window.FitTabs()
        local n, heads = 0, 0
        for _, t in Window.Tabs do if t.Button.Visible then n += 1 end end
        for _ in Window.Sections do heads += 1 end
        if n == 0 then return end
        local avail = tabList.AbsoluteSize.Y / math.max(0.01, frameScale.Scale) - 2 - heads * 31
        local h = math.clamp(math.floor((avail - (n - 1) * 3) / n), 26, 36)
        for _, t in Window.Tabs do
            t.Button.Size = UDim2.new(1, 0, 0, h)
            t.Icon.Frame.Position = UDim2.fromOffset(12, (h - 16) / 2)
        end
    end
    tabList:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Window.FitTabs() end)

    -- Sections: Window:AddSection("World", {Open=true}); every tab added after it sits inside. Click the name to open or close it.
    Window.Sections = {}
    local sideOrder, currentSection = 0, nil
    local SECTION_FILE = "VXNQR/lib/sections_" .. tostring(game.GameId) .. ".json"
    local openState = {}
    pcall(function()
        local saved = Http:JSONDecode(readfile(SECTION_FILE))
        for k, v in saved do if type(v) == "boolean" then openState[k] = v end end
    end)
    Window.FoldFile = "VXNQR/lib/folds_" .. tostring(game.GameId) .. ".json"
    Window.FoldState = {}
    pcall(function() for k, v in Http:JSONDecode(readfile(Window.FoldFile)) do if v == true then Window.FoldState[k] = true end end end)
    function Window:AddSection(name, sInfo)
        local S = {Name=name, Tabs={}, Open=not (sInfo and sInfo.Open == false)}
        if openState[name] ~= nil then S.Open = openState[name] end
        sideOrder += 1
        local head = new("TextButton", {AutoButtonColor=false, Text="", BackgroundTransparency=1, Size=UDim2.new(1, 0, 0, 28), LayoutOrder=sideOrder,
            Parent=tabList})
        local lbl = text({Parent=head, Position=UDim2.fromOffset(12, 0), Size=UDim2.new(1, -40, 1, 0), Text=name, TextSize=12, FontFace=SEMI,
            TextColor3=R.Muted, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
        local ch = drawIcon(head, "Chevron", R.Muted)
        ch.Frame.AnchorPoint = Vector2.new(1, 0.5)
        ch.Frame.Position = UDim2.new(1, -10, 0.5, 0)
        local hovering = false
        function S.Paint()
            local holdsActive = activeTab ~= nil and activeTab.Section == S and not S.Open
            local c = (hovering or holdsActive) and R.Ink or R.Muted
            tween(lbl, 100, {TextColor3=c})
            ch.Tween(c, 100)
        end
        function S:SetOpen(on, remember)
            S.Open = on == true
            for _, t in S.Tabs do t.Button.Visible = S.Open end
            tween(ch.Frame, 120, {Rotation=S.Open and 0 or -90})
            S.Paint()
            Window.FitTabs()
            if remember then
                openState[name] = S.Open
                pcall(function() writefile(SECTION_FILE, Http:JSONEncode(openState)) end)
            end
        end
        head.MouseEnter:Connect(function() hovering = true S.Paint() end)
        head.MouseLeave:Connect(function() hovering = false S.Paint() end)
        head.MouseButton1Click:Connect(function() S:SetOpen(not S.Open, true) end)
        table.insert(Library.ThemeHooks, S.Paint)
        S.Button = head
        ch.Frame.Rotation = S.Open and 0 or -90
        table.insert(Window.Sections, S)
        currentSection = S
        return S
    end

    function Window:AddTab(name, iconName)
        if Window.GameName and not currentSection then Window:AddSection(Window.GameName) end
        local Tab = {Name=name, Groupboxes={}, Section=currentSection}
        sideOrder += 1
        local btn = new("TextButton", {AutoButtonColor=false, Text="", BackgroundColor3=R.ButtonBg, BackgroundTransparency=1, Size=UDim2.new(1, 0, 0, 36),
            LayoutOrder=sideOrder, Visible=currentSection == nil or currentSection.Open, Parent=tabList}, {corner(12)})
        if currentSection then table.insert(currentSection.Tabs, Tab) end
        local bs = stroke(R.Line) bs.Transparency = 1 bs.Parent = btn
        hoverLayer(btn, 11)
        local ic = drawIcon(btn, (GEOMETRY[iconName] or LUCIDE.At[iconName]) and iconName or "Stack", R.Muted)
        ic.Frame.Position = UDim2.fromOffset(12, 10)
        local lbl = text({Parent=btn, Position=UDim2.fromOffset(38, 0), Size=UDim2.new(1, -44, 1, 0), Text=name, TextSize=13, FontFace=SEMI,
            TextColor3=R.Secondary, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
        -- How many features you turned on in this tab: green dot + number on the right
        local runPill = new("Frame", {AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -10, 0.5, 0), Size=UDim2.fromOffset(0, 18), AutomaticSize=Enum.AutomaticSize.X,
            BackgroundColor3=Color3.fromRGB(46, 160, 92), BackgroundTransparency=0.82, Visible=false, Parent=btn}, {corner(9), pad(7, 0, 7, 0)})
        local runDot = new("Frame", {AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.new(0, 0, 0.5, 0), Size=UDim2.fromOffset(6, 6), BackgroundColor3=Color3.fromRGB(74, 222, 128), Parent=runPill}, {corner(3)})
        local runTxt = text({Parent=runPill, Position=UDim2.fromOffset(10, 0), Size=UDim2.new(0, 0, 1, 0), AutomaticSize=Enum.AutomaticSize.X, TextSize=11, FontFace=SEMI,
            TextColor3=Color3.fromRGB(134, 239, 172), TextYAlignment=Enum.TextYAlignment.Center, Text="0"})
        function Tab.RecountRunning()
            local n = 0
            for _, G in Tab.Groupboxes do for _, t in (G.Toggles or {}) do if t.Value and t.Default ~= true then n += 1 end end end
            local show = n > 0 and Library.Extras.RunCount
            runPill.Visible = show
            runTxt.Text = tostring(n)
            lbl.Size = UDim2.new(1, show and -86 or -44, 1, 0)
        end
        table.insert(Library.ExtrasHooks, function() Tab.RecountRunning() end)
        task.spawn(function()
            local on = true
            while runDot.Parent and not Library.Unloaded do
                if runPill.Visible then on = not on tween(runDot, 700, {BackgroundTransparency=on and 0 or 0.55}) end
                task.wait(0.8)
            end
        end)
        function Tab.Paint(on)
            tween(btn, 120, {BackgroundTransparency=on and 0 or 1})
            tween(bs, 120, {Transparency=on and 0 or 1})
            tween(lbl, 120, {TextColor3=on and R.Ink or R.Secondary})
            ic.Tween(on and R.Ink or R.Muted, 120)
        end
        table.insert(Library.ThemeHooks, function() Tab.Paint(activeTab == Tab) end)
        local page = new("ScrollingFrame", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3,
            ScrollBarImageColor3=R.Line, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y,
            Visible=false, Parent=pagesHolder}, {pad(1, 1, 9, 2)})
        Tab.Page = page
        local cols = {}
        for i, side in {"Left", "Right"} do
            cols[side] = new("Frame", {Position=UDim2.new((i - 1) * 0.5, (i - 1) * 6, 0, 0), Size=UDim2.new(0.5, -6, 0, 0), AutomaticSize=Enum.AutomaticSize.Y,
                BackgroundTransparency=1, Parent=page}, {list(12)})
        end
        btn.MouseButton1Click:Connect(function() selectTab(Tab) end)
        Tab.Button, Tab.Icon = btn, ic
        table.insert(Window.Tabs, Tab)
        Window.FitTabs()
        if not activeTab then selectTab(Tab) end

        function Tab:AddGroupbox(gInfo)
            if type(gInfo) ~= "table" then gInfo = {Name=gInfo} end
            local col = cols[gInfo.Side == "Right" and "Right" or "Left"]
            local card = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Panel,
                LayoutOrder=gInfo.Order or nextOrder(), Parent=col}, {corner(18), rim(), pad(16, 15, 16, 16), list(11)})
            local head = new("TextButton", {AutoButtonColor=false, Text="", BackgroundTransparency=1, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y,
                LayoutOrder=1, Parent=card})
            text({Parent=head, Size=UDim2.new(1, -110, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=gInfo.Name or "", TextSize=16, FontFace=SEMI,
                TextWrapped=true})
            local chev = drawIcon(head, "Chevron", R.Muted)
            chev.Frame.AnchorPoint = Vector2.new(1, 0)
            chev.Frame.Position = UDim2.new(1, 0, 0, 1)
            local reset = new("TextButton", {AutoButtonColor=false, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -24, 0, -3), Size=UDim2.fromOffset(62, 24),
                BackgroundColor3=R.ButtonBg, Text="", Visible=false, ZIndex=2, Parent=head}, {corner(8), stroke(R.Line)})
            hoverLayer(reset, 7)
            text({Parent=reset, Size=UDim2.fromScale(1, 1), Text="Reset", TextSize=12, FontFace=SEMI, TextColor3=R.Secondary,
                TextXAlignment=Enum.TextXAlignment.Center, TextYAlignment=Enum.TextYAlignment.Center})
            local box = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Canvas, LayoutOrder=2,
                Parent=card}, {corner(13), stroke(R.Line), list(0)})
            local G = {Card=card, Box=box, Count=0, LastKind=nil, LastRow=nil, Name=gInfo.Name, TabName=Tab.Name, Toggles={}, Tab=Tab, Side=gInfo.Side, NoExtras=gInfo.NoExtras}
            local foldKey = tostring(Tab.Name) .. "/" .. tostring(gInfo.Name)
            function G.SetFolded(on, remember)
                box.Visible = not on
                tween(chev.Frame, 120, {Rotation=on and -90 or 0})
                if remember then
                    Window.FoldState[foldKey] = on or nil
                    pcall(function() writefile(Window.FoldFile, Http:JSONEncode(Window.FoldState)) end)
                end
            end
            function G.OnToggle()
                local changed = false
                for _, t in G.Toggles do if t.Value ~= (t.Default == true) then changed = true break end end
                reset.Visible = changed and Library.Extras.Reset
                Tab.RecountRunning()
            end
            table.insert(Library.ExtrasHooks, function()
                G.OnToggle()
                chev.Frame.Visible = Library.Extras.Fold
                if not Library.Extras.Fold and not box.Visible then G.SetFolded(false) end
                if Library.Extras.Fold and Window.FoldState[foldKey] then G.SetFolded(true) end
            end)
            chev.Frame.Visible = Library.Extras.Fold
            head.MouseButton1Click:Connect(function() if Library.Extras.Fold then G.SetFolded(box.Visible, true) end end)
            reset.MouseButton1Click:Connect(function()
                for _, t in G.Toggles do if t.Value ~= (t.Default == true) then t:SetValue(t.Default == true) end end
                Library:Notify({Title=gInfo.Name or "Reset", Description="Set back to how it started.", Time=2.5})
            end)
            if Window.FoldState[foldKey] and Library.Extras.Fold then G.SetFolded(true) end
            table.insert(Tab.Groupboxes, G)
            return Library._groupbox(G, Window, openPicker)
        end
        function Tab:AddLeftGroupbox(n) return Tab:AddGroupbox({Name=n, Side="Left"}) end
        function Tab:AddRightGroupbox(n) return Tab:AddGroupbox({Name=n, Side="Right"}) end
        return Tab
    end

    -- Window search: every control row in every tab, found by its title, subtitle or groupbox name
    local function collectEntries()
        local out = {}
        for _, tab in Window.Tabs do
            for _, G in tab.Groupboxes do
                local gname = ""
                gname = G.Name or ""
                if gname == "" then for _, c in G.Card:GetChildren() do if c:IsA("TextLabel") then gname = c.Text break end end end
                for _, r in G.Box:GetChildren() do
                    if r:IsA("Frame") and r.Visible and r:FindFirstChildOfClass("UIPadding") then
                        local texts, title = {}, nil
                        for _, d in r:GetDescendants() do
                            if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then
                                table.insert(texts, d.Text)
                                -- control titles are SemiBold; help text is Regular
                                if not title and d.FontFace.Weight ~= Enum.FontWeight.Regular then title = d.Text end
                            end
                        end
                        if #texts > 0 then
                            table.insert(out, {Tab=tab, Row=r, Title=title or texts[1], Plain=title == nil, Group=gname, Order=#out + 1,
                                TitleL=(title or texts[1]):lower(), Hay=(table.concat(texts, " ") .. " " .. gname .. " " .. tab.Name):lower(),
                                Where=(gname .. " " .. tab.Name):lower()})
                        end
                    end
                end
            end
        end
        return out
    end
    local function flashRow(r)
        local p = r:FindFirstChildOfClass("UIPadding")
        local l, t, rr, b = p.PaddingLeft.Offset, p.PaddingTop.Offset, p.PaddingRight.Offset, p.PaddingBottom.Offset
        local hl = new("Frame", {Position=UDim2.fromOffset(-l + 4, -t + 3), Size=UDim2.new(1, l + rr - 8, 1, t + b - 6), BackgroundColor3=R.Accent,
            BackgroundTransparency=0.86, ZIndex=0, Parent=r}, {corner(10)})
        local hs = stroke(R.Accent) hs.Parent = hl
        task.delay(0.9, function()
            tween(hl, 500, {BackgroundTransparency=1})
            tween(hs, 500, {Transparency=1}).Completed:Connect(function() hl:Destroy() end)
        end)
    end
    local function jumpTo(e)
        for _, G in e.Tab.Groupboxes do if G.SetFolded and e.Row:IsDescendantOf(G.Box) and not G.Box.Visible then G.SetFolded(false, true) end end
        selectTab(e.Tab)
        task.wait()
        local page, s = e.Tab.Page, math.max(0.01, frameScale.Scale)
        local rel = (e.Row.AbsolutePosition.Y - page.AbsolutePosition.Y) / s + page.CanvasPosition.Y
        local maxY = math.max(0, page.AbsoluteCanvasSize.Y / s - page.AbsoluteSize.Y / s)
        tween(page, 220, {CanvasPosition=Vector2.new(0, math.clamp(rel - 70, 0, maxY))})
        flashRow(e.Row)
    end
    local function openSearch()
        dialogBody:ClearAllChildren()
        local entries = collectEntries()
        local box = searchField(dialogBody, "Search " .. #entries .. " settings")
        local ROW_H, MAX_H = 46, 306
        local scroller = new("ScrollingFrame", {Position=UDim2.fromOffset(0, 46), Size=UDim2.new(1, 0, 0, MAX_H), BackgroundTransparency=1, BorderSizePixel=0,
            ScrollBarThickness=3, ScrollBarImageColor3=R.Line, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollingDirection=Enum.ScrollingDirection.Y, Parent=dialogBody}, {list(5), pad(1, 1, 8, 1)})
        local hint = text({Parent=dialogBody, Position=UDim2.new(0, 2, 0, 46 + MAX_H + 12), Size=UDim2.new(1, -4, 0, 16), TextSize=12, TextColor3=R.Muted})
        local shownRows, first = {}, nil
        local function build(q)
            for _, r in shownRows do r:Destroy() end
            table.clear(shownRows)
            first = nil
            local words = {}
            for w in q:gmatch("%S+") do table.insert(words, w) end
            local hits = {}
            for _, e in entries do
                local ok = true
                for _, w in words do if not e.Hay:find(w, 1, true) then ok = false break end end
                if ok then
                    -- rank: words in the control title, then in the group/tab name, then only in help text; plain text rows last
                    local score = 0
                    for _, w in words do
                        if (" " .. e.TitleL):find(" " .. w, 1, true) then score += 0
                        elseif e.TitleL:find(w, 1, true) then score += 1
                        elseif e.Where:find(w, 1, true) then score += 3
                        else score += 6 end
                    end
                    if e.Plain then score += 4 end
                    table.insert(hits, {e=e, s=score})
                end
            end
            table.sort(hits, function(a, b) if a.s ~= b.s then return a.s < b.s end return a.e.Order < b.e.Order end)
            for i, h in hits do
                if i > 80 then break end
                local e = h.e
                first = first or e
                local row = new("TextButton", {Size=UDim2.new(1, 0, 0, ROW_H), BackgroundColor3=R.Panel, AutoButtonColor=false, Text="", LayoutOrder=i,
                    Parent=scroller}, {corner(11)})
                local st = stroke(R.Line) st.Parent = row
                text({Parent=row, Position=UDim2.fromOffset(14, 6), Size=UDim2.new(1, -44, 0, 18), Text=e.Title, TextSize=14, FontFace=SEMI,
                    TextTruncate=Enum.TextTruncate.AtEnd})
                text({Parent=row, Position=UDim2.fromOffset(14, 25), Size=UDim2.new(1, -44, 0, 15), Text=e.Tab.Name .. "  â€º  " .. e.Group, TextSize=12,
                    TextColor3=R.Muted, TextTruncate=Enum.TextTruncate.AtEnd})
                local ch = drawIcon(row, "Chevron", R.Muted)
                ch.Frame.AnchorPoint = Vector2.new(1, 0.5)
                ch.Frame.Position = UDim2.new(1, -12, 0.5, 0)
                ch.Frame.Rotation = -90
                row.MouseEnter:Connect(function() row.BackgroundColor3 = R.RowHover st.Color = R.HoverEdge end)
                row.MouseLeave:Connect(function() row.BackgroundColor3 = R.Panel st.Color = R.Line end)
                row.MouseButton1Click:Connect(function() closeDialog() task.spawn(jumpTo, e) end)
                table.insert(shownRows, row)
            end
            if #hits == 0 then
                table.insert(shownRows, text({Parent=scroller, Size=UDim2.new(1, 0, 0, 41), Text="No matches.", TextSize=13, TextColor3=R.Muted,
                    TextXAlignment=Enum.TextXAlignment.Center, TextYAlignment=Enum.TextYAlignment.Center}))
            end
            scroller.CanvasPosition = Vector2.new()
            hint.Text = (q == "" and #entries .. " settings" or #hits .. (#hits == 1 and " match" or " matches")) .. "  Â·  Enter opens the top result"
        end
        onQuery(box, build)
        box.FocusLost:Connect(function(enter)
            if enter and first then local e = first closeDialog() task.spawn(jumpTo, e) end
        end)
        build("")
        openDialog("Search", 62 + 46 + MAX_H + 12 + 16 + 18)
        task.defer(function() box:CaptureFocus() end)
    end
    Window.OpenSearch = openSearch
    searchBtn.MouseButton1Click:Connect(openSearch)
    track(UserInputService.InputBegan:Connect(function(i, processed)
        if processed or not Window.Visible or overlay.Visible then return end
        if i.KeyCode == Enum.KeyCode.F and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
            openSearch()
        end
    end))

    local restorePill
    function Window:SetVisible(on)
        on = on == true
        Window.Visible = on
        frame.Visible = on
        if on and restorePill then restorePill:Destroy() restorePill = nil end
        if not on then closeDialog() end
    end
    function Window:Center() frame.Position = UDim2.fromScale(0.5, 0.5) end
    function Window:SetFooter(t) footer.Text = t end

    -- Minimise to the brand pill, close hides (menu key shows it again).
    -- Touch devices have no menu key, so close also leaves the pill there.
    local function minimise()
        Window:SetVisible(false)
        -- Top-centre: at the bottom it covered the hotbar on phones (abilities couldn't be dragged).
        restorePill = new("TextButton", {AnchorPoint=Vector2.new(0.5, 0), Position=UDim2.new(0.5, 0, 0, 12), Size=UDim2.fromOffset(brandW, 38),
            BackgroundTransparency=1, Text="", AutoButtonColor=false, Parent=ScreenGui})
        scaled(restorePill, true)
        local copy = brand:Clone()
        copy.Position = UDim2.new()
        copy.Parent = restorePill
        restorePill.MouseButton1Click:Connect(function() Window:SetVisible(true) end)
    end
    minBtn.MouseButton1Click:Connect(minimise)
    closeBtn.MouseButton1Click:Connect(function()
        if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then return minimise() end
        Window:SetVisible(false)
        Library:Notify({Title=info.Title or "ethereal.cc", Description="Hidden. Press " .. tostring(keyName(Library.ToggleKeybind) or "the menu key") .. " to show it again.", Time=4})
    end)

    -- Resize grip (bottom-right corner); minimum 760x500, saved for next time
    local resizing = false
    do
        local grip = new("TextButton", {AnchorPoint=Vector2.new(1, 1), Position=UDim2.new(1, -3, 1, -3), Size=UDim2.fromOffset(18, 18),
            BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=40, Parent=frame})
        local gi = drawIcon(grip, "Grip", R.Muted)
        gi.Frame.Position = UDim2.fromOffset(1, 1)
        grip.MouseEnter:Connect(function() gi.Tween(R.Ink, 90) end)
        grip.MouseLeave:Connect(function() if not resizing then gi.Tween(R.Muted, 90) end end)
        local start, startSize, startPos, startZoom, startAbs
        if IS_TOUCH then grip.Size = UDim2.fromOffset(34, 34) gi.Frame.Position = UDim2.fromOffset(17, 17) end
        grip.InputBegan:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
            resizing, start, startSize, startPos = true, i.Position, frame.Size, frame.Position
            startZoom, startAbs = Library.Zoom, frame.AbsoluteSize
        end)
        track(UserInputService.InputEnded:Connect(function(i)
            if resizing and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                resizing = false
                gi.Tween(R.Muted, 90)
                if IS_TOUCH then Library:SetZoom(Library.Zoom) else pcall(writefile, SIZE_FILE, Http:JSONEncode({W=frame.Size.X.Offset, H=frame.Size.Y.Offset})) end
            end
        end))
        track(UserInputService.InputChanged:Connect(function(i)
            if not resizing or (i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch) then return end
            if IS_TOUCH then
                -- phones: the window already fills the screen, so the corner zooms the whole menu
                local raw = i.Position - start
                local f = math.max((startAbs.X + raw.X) / startAbs.X, (startAbs.Y + raw.Y) / startAbs.Y)
                Library:SetZoom(startZoom * f, false)
                local grow = startAbs * (Library.Zoom / startZoom) - startAbs
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + grow.X / 2, startPos.Y.Scale, startPos.Y.Offset + grow.Y / 2)
                return
            end
            local s = frameScale.Scale
            local vp = workspace.CurrentCamera.ViewportSize / s
            local d = (i.Position - start) / s
            local w = math.clamp(startSize.X.Offset + d.X, 760, vp.X - 20)
            local h = math.clamp(startSize.Y.Offset + d.Y, 500, vp.Y - 20)
            frame.Size = UDim2.fromOffset(math.floor(w), math.floor(h))
            -- keep the top-left corner where it was (the window is centre-anchored)
            local dw, dh = (w - startSize.X.Offset) * s, (h - startSize.Y.Offset) * s
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dw / 2, startPos.Y.Scale, startPos.Y.Offset + dh / 2)
        end))
    end

    -- Drag by the caption (CaptionHeight 65)
    do
        local dragging, start, startPos
        frame.InputBegan:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
            if overlay.Visible or resizing or (i.Position.Y - frame.AbsolutePosition.Y) > 65 * frameScale.Scale then return end
            dragging, start, startPos = true, i.Position, frame.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end)
        track(UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
        track(UserInputService.InputChanged:Connect(function(i)
            if dragging and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and i.UserInputType == Enum.UserInputType.MouseMovement then dragging = false end
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - start
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
    end
    if Library._attachHub and info.Hub ~= false then
        local ok, err = pcall(Library._attachHub, {Window=Window, Info=info, searchField=searchField, onQuery=onQuery, openPicker=openPicker, selectTab=selectTab, flashRow=flashRow,
            overlay=overlay, active=function() return activeTab end, Status=status})
        if not ok then warn("[Nightline UI] hub: " .. tostring(err)) end
    end
    return Window
end

-- Menu key
track(UserInputService.InputBegan:Connect(function(input, processed)
    if capturing or UserInputService:GetFocusedTextBox() then return end
    local k = keyName(Library.ToggleKeybind)
    if k and input.KeyCode.Name == k then Library:Toggle() end
end))

---------------------------------------------------------------------------------------------------
-- Groupbox elements
local function element(kind, idx, info)
    local e = {Type=kind, Idx=idx, Info=info, Changed=nil, Callback=info.Callback}
    function e:OnChanged(fn) e.Changed = fn end
    function e:_fire()
        safe(e.Changed, e.Value)
        safe(e.Callback, e.Value)
        if e._fav then safe(e._fav, e.Value) end
    end
    return e
end

function Library._groupbox(G, Window, openPicker)
    -- A row inside the inner box; rows after the first get a 1px divider inset 15 (Margin 15,0)
    local function row(kind, padY)
        local tight = kind == "Button" and G.LastKind == "Button"
        local divider
        if G.Count > 0 and not tight then
            divider = new("Frame", {Size=UDim2.new(1, 0, 0, 1), BackgroundTransparency=1, LayoutOrder=nextOrder(), Parent=G.Box},
                {new("Frame", {Position=UDim2.fromOffset(15, 0), Size=UDim2.new(1, -30, 1, 0), BackgroundColor3=R.Line, BorderSizePixel=0})})
        end
        padY = padY or 11
        local r = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=nextOrder(), Parent=G.Box})
        local p = pad(kind == "Button" and 10 or 15, padY)
        p.Parent = r
        if tight and G.LastPad then G.LastPad.PaddingBottom = UDim.new(0, 4) p.PaddingTop = UDim.new(0, 4) end
        G.Count += 1
        G.LastKind, G.LastPad = kind, p
        return r, divider
    end
    local function visibility(e, r, divider)
        function e:SetVisible(on) r.Visible = on if divider then divider.Visible = on end end
        if Library._register then Library._register(e, r, G) end
    end
    -- Left text column: title + optional muted subtitle
    local function textColumn(r, title, sub, rightWidth)
        local col = new("Frame", {Size=UDim2.new(1, -rightWidth, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Parent=r}, {list(3)})
        local t = text({Parent=col, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=title or "", TextSize=13, FontFace=SEMI,
            TextWrapped=true, LayoutOrder=1})
        local s = text({Parent=col, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=sub or "", TextSize=12, TextColor3=R.Muted,
            TextWrapped=true, LayoutOrder=2, Visible=(sub or "") ~= ""})
        return col, t, s
    end
    -- Key picker chip, attached to the right side of a label or toggle row
    local function keyPicker(r, rightOffset, idx, kInfo)
        kInfo = kInfo or {}
        local kp = element("KeyPicker", idx, kInfo)
        kp.Value = keyName(kInfo.Default) or "None"
        kp.Mode = kInfo.Mode or "Toggle"
        local chip = new("TextButton", {AutoButtonColor=false, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -rightOffset, 0, -4),
            Size=UDim2.fromOffset(96, 26), BackgroundColor3=R.ButtonBg, Text="", Parent=r}, {corner(9)})
        local cs = stroke(R.Line) cs.Parent = chip
        hoverLayer(chip, 8)
        local ic = drawIcon(chip, "Keyboard", R.Muted, 1.3, 0.8)
        ic.Frame.Position = UDim2.fromOffset(9, 6.6)
        local lbl = text({Parent=chip, Position=UDim2.fromOffset(28, 0), Size=UDim2.new(1, -34, 1, 0), TextSize=12, FontFace=SEMI, TextColor3=R.Secondary,
            TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
        local function paint() lbl.Text = kp.Value end
        function kp:SetValue(v)
            if type(v) == "table" then kp.Mode = v[2] or kp.Mode v = v[1] end
            kp.Value = keyName(v) or "None"
            paint()
            kp:_fire()
        end
        function kp:OnClick(fn) kp.Clicked = fn end
        function kp:GetState() return kp.Toggled == true end
        chip.MouseButton1Click:Connect(function()
            if capturing then return end
            capturing = kp
            lbl.Text = "Press a keyâ€¦"
            cs.Color = R.Ink
            local conn
            conn = UserInputService.InputBegan:Connect(function(input)
                local key
                if input.UserInputType == Enum.UserInputType.Keyboard then key = input.KeyCode.Name
                elseif input.UserInputType == Enum.UserInputType.MouseButton2 then key = "MB2"
                else return end
                conn:Disconnect()
                cs.Color = R.Line
                if key == "Escape" then paint() else kp:SetValue(key == "Backspace" and "None" or key) end
                task.defer(function() capturing = nil end)
            end)
        end)
        track(UserInputService.InputBegan:Connect(function(input, processed)
            if capturing or processed or UserInputService:GetFocusedTextBox() then return end
            if input.KeyCode.Name == kp.Value then
                kp.Toggled = not kp.Toggled
                safe(kp.Clicked, kp.Toggled)
            end
        end))
        paint()
        if idx then Library.Options[idx] = kp end
        return kp, chip
    end

    local G2 = {}

    local function addToggle(idx, info, style)
        info = info or {}
        local isSwitch = style ~= "Checkbox"
        local r, divider = row("Toggle")
        local ctrlW = isSwitch and 36 or 18
        local _, title, sub = textColumn(r, info.Text or idx, info.Tooltip, ctrlW + 14)
        local t = element("Toggle", idx, info)
        t.Value = info.Default == true
        local hit = new("TextButton", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, Text="", ZIndex=2, Parent=r})
        local ctrl, knob, grad, cstroke, mark, markScale
        if isSwitch then
            ctrl = new("Frame", {AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, -1.5), Size=UDim2.fromOffset(36, 20), BackgroundColor3=R.ButtonBg, Parent=r}, {corner(10)})
            grad = silver() grad.Parent = ctrl
            cstroke = stroke(R.Line) cstroke.Parent = ctrl
            knob = new("Frame", {AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.new(0, 3, 0.5, 0), Size=UDim2.fromOffset(14, 14), BackgroundColor3=R.Muted, Parent=ctrl}, {corner(7)})
        else
            ctrl = new("Frame", {AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, -0.5), Size=UDim2.fromOffset(18, 18), BackgroundColor3=R.ButtonBg, Parent=r}, {corner(6)})
            grad = silver() grad.Parent = ctrl
            cstroke = stroke(R.Line) cstroke.Parent = ctrl
            mark = drawIcon(ctrl, "Check", R.AccentInk, 1.8, 0.9)
            mark.Frame.Position = UDim2.fromOffset(1.8, 1.8)
            markScale = new("UIScale", {Parent=mark.Frame})
        end
        local over = false
        local function paint(animate)
            local on, ms = t.Value, animate and 140 or 0
            grad.Enabled = on
            local bg = on and Color3.new(1, 1, 1) or (over and R.RowHover or R.ButtonBg)
            if ms > 0 then tween(ctrl, ms, {BackgroundColor3=bg}) else ctrl.BackgroundColor3 = bg end
            cstroke.Color = on and R.PrimaryEdge or (over and R.HoverEdge or R.Line)
            if knob then
                local pos = UDim2.new(0, on and 19 or 3, 0.5, 0)
                local kc = on and R.AccentInk or (over and R.Secondary or R.Muted)
                if ms > 0 then tween(knob, ms, {Position=pos, BackgroundColor3=kc}, Enum.EasingStyle.Back) else knob.Position = pos knob.BackgroundColor3 = kc end
            else
                mark.Frame.Visible = on
                if on and ms > 0 then markScale.Scale = 0.5 tween(markScale, 160, {Scale=1}, Enum.EasingStyle.Back) end
            end
        end
        table.insert(Library.ThemeHooks, function() paint(false) end)
        hit.MouseEnter:Connect(function() over = true paint(false) end)
        hit.MouseLeave:Connect(function() over = false paint(false) end)
        function t:SetValue(v)
            v = v == true
            if t.Value == v then paint(false) return end
            t.Value = v
            paint(true)
            t:_fire()
            if G.OnToggle then G.OnToggle() end
        end
        t.Default, t.Text = info.Default == true, info.Text or idx
        if G.Toggles and not G.NoExtras then table.insert(G.Toggles, t) end
        -- Right-click binds a key to this toggle; the key shows next to its name.
        -- Keybind: a small key button left of the switch (hover to see it). Right-click stays for Favorites.
        if G.TabName and not G.NoExtras then
            local bindKey = tostring(G.TabName) .. "/" .. tostring(G.Name) .. "/" .. tostring(info.Text or idx)
            local textCol = title.Parent
            local keyBtn = new("TextButton", {AutoButtonColor=false, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -(ctrlW + 8), 0, -1), Size=UDim2.fromOffset(22, 22),
                BackgroundColor3=R.ButtonBg, BackgroundTransparency=1, Text="", Visible=false, ZIndex=3, Parent=r}, {corner(7)})
            local kStroke = stroke(R.Line) kStroke.Transparency = 1 kStroke.Parent = keyBtn
            local kIcon = drawIcon(keyBtn, "Keyboard", R.Muted, 1.3, 0.8)
            kIcon.Frame.Position = UDim2.fromOffset(4, 4)
            local kLbl = text({Parent=keyBtn, Size=UDim2.fromScale(1, 1), TextSize=11, FontFace=SEMI, TextColor3=R.Secondary, ZIndex=4,
                TextXAlignment=Enum.TextXAlignment.Center, TextYAlignment=Enum.TextYAlignment.Center, Text=""})
            local overRow, overKey, waiting = false, false, false
            local function paintKey()
                local on = Library.Extras.Binds
                local k = Library.ToggleBinds.Get(bindKey)
                local label = waiting and "Press a key" or k
                keyBtn.Visible = on and (label ~= nil or overRow or overKey)
                kIcon.Frame.Visible = label == nil
                kLbl.Text = label or ""
                local w = label and (#label * 7 + 16) or 22
                keyBtn.Size = UDim2.fromOffset(w, 22)
                keyBtn.BackgroundTransparency = (label or overKey) and 0 or 1
                kStroke.Transparency = (label or overKey) and 0 or 1
                kStroke.Color = waiting and R.Ink or R.Line
                textCol.Size = UDim2.new(1, -(ctrlW + 14 + (on and (w + 10) or 0)), 0, 0)
            end
            local k = Library.ToggleBinds.Get(bindKey)
            if k then Library.ToggleBinds.Attach(bindKey, k, t) end
            hit.MouseEnter:Connect(function() overRow = true paintKey() end)
            hit.MouseLeave:Connect(function() overRow = false task.defer(paintKey) end)
            keyBtn.MouseEnter:Connect(function() overKey = true paintKey() end)
            keyBtn.MouseLeave:Connect(function() overKey = false paintKey() end)
            table.insert(Library.ExtrasHooks, paintKey)
            keyBtn.MouseButton1Click:Connect(function()
                if capturing then return end
                capturing, waiting = t, true
                paintKey()
                local conn, done
                local function finish(key)
                    if done then return end
                    done = true
                    if conn then conn:Disconnect() end
                    if key == "Backspace" then Library.ToggleBinds.Set(bindKey, nil, t)
                    elseif key and key ~= "Escape" then Library.ToggleBinds.Set(bindKey, key, t) end
                    waiting = false
                    paintKey()
                    task.defer(function() if capturing == t then capturing = nil end end)
                end
                task.defer(function()
                    conn = UserInputService.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.Keyboard then finish(input.KeyCode.Name)
                        elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then finish(nil) end
                    end)
                end)
                task.delay(6, function() finish(nil) end)
            end)
            paintKey()
        end
        function t:SetText(s) title.Text = s end
        function t:SetDisabled(d) t.Disabled = d hit.Active = not d ctrl.BackgroundTransparency = d and 0.5 or 0 end
        function t:AddKeyPicker(kidx, kInfo)
            local kp = keyPicker(r, ctrlW + 10, kidx, kInfo)
            title.Parent.Size = UDim2.new(1, -(ctrlW + 14 + 106), 0, 0)
            local prev = kp.Clicked
            kp:OnClick(function(state) if kInfo and kInfo.SyncToggleState then t:SetValue(not t.Value) end safe(prev, state) end)
            return kp
        end
        hit.MouseButton1Click:Connect(function() if not t.Disabled then t:SetValue(not t.Value) end end)
        visibility(t, r, divider)
        paint(false)
        if idx then Library.Toggles[idx] = t end
        return t
    end
    function G2:AddToggle(idx, info) return addToggle(idx, info, info and info.Style) end
    function G2:AddCheckbox(idx, info) return addToggle(idx, info, "Checkbox") end
    function G2:AddSwitch(idx, info) return addToggle(idx, info, "Switch") end

    function G2:AddSlider(idx, info)
        info = info or {}
        local r, divider = row("Slider")
        list(10).Parent = r
        local s = element("Slider", idx, info)
        local min, max, rounding = info.Min or 0, info.Max or 100, info.Rounding or 0
        local head = new("Frame", {Size=UDim2.new(1, 0, 0, 17), BackgroundTransparency=1, LayoutOrder=1, Parent=r})
        local title = text({Parent=head, Size=UDim2.new(1, -80, 1, 0), Text=info.Text or idx, TextSize=13, FontFace=SEMI, TextTruncate=Enum.TextTruncate.AtEnd})
        local valueLbl = text({Parent=head, AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0), Size=UDim2.new(0, 80, 1, 0), TextSize=13,
            TextColor3=R.Muted, TextXAlignment=Enum.TextXAlignment.Right})
        local area = new("TextButton", {Size=UDim2.new(1, 0, 0, 18), BackgroundTransparency=1, Text="", AutoButtonColor=false, LayoutOrder=2, Parent=r})
        local rail = new("Frame", {AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.new(0, 7, 0.5, 0), Size=UDim2.new(1, -14, 0, 4), BackgroundColor3=R.Line, Parent=area}, {corner(2)})
        local fill = new("Frame", {Size=UDim2.fromScale(0, 1), BackgroundColor3=Color3.new(1, 1, 1), Parent=rail}, {corner(2), silver()})
        local knob = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0, 0.5), Size=UDim2.fromOffset(14, 14), BackgroundColor3=Color3.new(1, 1, 1),
            Parent=rail}, {corner(7), silver(), stroke(R.PrimaryEdge)})
        local knobScale = new("UIScale", {Parent=knob})
        local function fmt(v)
            local str = rounding > 0 and string.format("%." .. rounding .. "f", v) or tostring(math.floor(v + 0.5))
            if math.abs(v) >= 10000 and (info.Compact ~= false) then
                local a = math.abs(v)
                for _, u in {{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}} do
                    if a >= u[1] then str = (string.format("%.2f", v / u[1]):gsub("%.?0+$", "")) .. u[2] break end
                end
            end
            return str .. (info.Suffix or "")
        end
        local function round(v)
            local m = 10 ^ rounding
            return math.clamp(math.floor(v * m + 0.5) / m, min, max)
        end
        local function paint()
            local a = max > min and (s.Value - min) / (max - min) or 0
            fill.Size = UDim2.fromScale(a, 1)
            knob.Position = UDim2.fromScale(a, 0.5)
            valueLbl.Text = fmt(s.Value)
        end
        s.Value = round(info.Default or min)
        s.Min, s.Max = min, max
        function s:SetValue(v)
            v = round(tonumber(v) or min)
            if v == s.Value then paint() return end
            s.Value = v
            paint()
            s:_fire()
        end
        function s:SetMin(v) min = v s.Min = v s:SetValue(s.Value) end
        function s:SetMax(v) max = v s.Max = v s:SetValue(s.Value) end
        function s:SetText(t) title.Text = t end
        local dragging = false
        local function setFrom(x)
            local a = math.clamp((x - rail.AbsolutePosition.X) / math.max(1, rail.AbsoluteSize.X), 0, 1)
            s:SetValue(min + (max - min) * a)
        end
        area.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                tween(knobScale, 100, {Scale=1.15})
                setFrom(i.Position.X)
            end
        end)
        track(UserInputService.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setFrom(i.Position.X) end
        end))
        track(UserInputService.InputEnded:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                tween(knobScale, 100, {Scale=1})
            end
        end))
        visibility(s, r, divider)
        paint()
        if idx then Library.Options[idx] = s end
        return s
    end

    function G2:AddDropdown(idx, info)
        info = info or {}
        local r, divider = row("Dropdown")
        local d = element("Dropdown", idx, info)
        d.Multi = info.Multi == true
        d.Values = table.clone(info.Values or {})
        d.Value = d.Multi and {} or nil
        local _, title, sub = textColumn(r, info.Text or idx, "", 96)
        sub.Visible = true
        sub.TextSize = 13
        sub.TextWrapped = false
        sub.TextTruncate = Enum.TextTruncate.AtEnd
        sub.AutomaticSize = Enum.AutomaticSize.None
        sub.Size = UDim2.new(1, 0, 0, 16)
        local btn = makeButton(r, "Quiet", "Choose", {Size=UDim2.fromOffset(0, 30), AutoX=true, PadX=9, AnchorPoint=Vector2.new(1, 0.5),
            Position=UDim2.new(1, 6, 0.5, 0)})
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Text = "Choose   "
        local chev = drawIcon(btn, "Chevron", R.Secondary, 1.45, 0.85)
        chev.Frame.AnchorPoint = Vector2.new(1, 0.5)
        chev.Frame.Position = UDim2.new(1, 4, 0.5, 0)
        local hit = new("TextButton", {Size=UDim2.new(1, -110, 1, 0), BackgroundTransparency=1, Text="", Parent=r})
        local function exists(v) for _, x in d.Values do if x == v then return true end end return false end
        local function display()
            if d.Multi then
                local keys = {}
                for k, on in d.Value do if on then table.insert(keys, tostring(k)) end end
                table.sort(keys)
                sub.Text = #keys == 0 and "None" or #keys <= 2 and table.concat(keys, ", ") or (keys[1] .. ", " .. keys[2] .. " +" .. (#keys - 2))
                btn.Text = (#keys == 0 and "Choose" or "Change") .. "   "
            else
                sub.Text = d.Value ~= nil and tostring(d.Value) or (info.NullText or "None")
                btn.Text = (d.Value == nil and "Choose" or "Change") .. "   "
            end
        end
        function d:SetValue(v)
            if d.Multi then
                if type(v) == "string" then v = v == "" and {} or {[v]=true} end
                local t = {}
                for k, on in v or {} do
                    if type(on) ~= "boolean" then t[on] = true elseif on and exists(k) then t[k] = true end
                end
                d.Value = t
            else
                if v == nil then d.Value = nil elseif exists(v) then d.Value = v else return end
            end
            display()
            d:_fire()
        end
        function d:SetValues(values)
            d.Values = table.clone(values or {})
            if d.Multi then
                for k in d.Value do if not exists(k) then d.Value[k] = nil end end
            end
            display()
        end
        function d:AddValues(values) for _, v in values do table.insert(d.Values, v) end display() end
        function d:GetActiveValues()
            if not d.Multi then return d.Value end
            local out = {}
            for k, on in d.Value do if on then table.insert(out, k) end end
            return out
        end
        function d:SetText(t) title.Text = t end
        local function open() openPicker(d) end
        btn.MouseButton1Click:Connect(open)
        hit.MouseButton1Click:Connect(open)
        if info.Default ~= nil then
            if d.Multi then d:SetValue(info.Default) elseif type(info.Default) == "number" and d.Values[info.Default] then d.Value = d.Values[info.Default] else d.Value = exists(info.Default) and info.Default or nil end
        end
        display()
        visibility(d, r, divider)
        if idx then Library.Options[idx] = d end
        return d
    end

    function G2:AddInput(idx, info)
        info = info or {}
        local r, divider = row("Input")
        list(8).Parent = r
        local e = element("Input", idx, info)
        e.Value = tostring(info.Default or "")
        local title = text({Parent=r, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=info.Text or idx, TextSize=13, FontFace=SEMI,
            TextWrapped=true, LayoutOrder=1})
        local field = new("Frame", {Size=UDim2.new(1, 0, 0, 32), BackgroundColor3=R.ButtonBg, LayoutOrder=2, Parent=r}, {corner(10)})
        local fs = stroke(R.Line) fs.Parent = field
        local box = new("TextBox", {Position=UDim2.fromOffset(11, 0), Size=UDim2.new(1, -22, 1, 0), BackgroundTransparency=1, Text=e.Value,
            PlaceholderText=info.Placeholder or "", PlaceholderColor3=R.Muted, TextColor3=R.Ink, TextSize=13, FontFace=REG,
            ClearTextOnFocus=info.ClearTextOnFocus == true, TextXAlignment=Enum.TextXAlignment.Left, ClipsDescendants=true, Parent=field})
        local function commit()
            local v = box.Text
            if info.Numeric then v = tostring(tonumber(v) or tonumber(e.Value) or 0) box.Text = v end
            if info.MaxLength then v = v:sub(1, info.MaxLength) box.Text = v end
            if v == e.Value then return end
            e.Value = v
            e:_fire()
        end
        box.Focused:Connect(function() tween(fs, 100, {Color=R.Ink}) end)
        box.FocusLost:Connect(function() tween(fs, 100, {Color=R.Line}) commit() end)
        if not info.Finished then box:GetPropertyChangedSignal("Text"):Connect(function() if box:IsFocused() then commit() end end) end
        function e:SetValue(v) e.Value = tostring(v or "") box.Text = e.Value e:_fire() end
        function e:SetText(t) title.Text = t end
        visibility(e, r, divider)
        if idx then Library.Options[idx] = e end
        return e
    end

    function G2:AddButton(info, func)
        if type(info) ~= "table" then info = {Text=info, Func=func} end
        local r, divider = row("Button", 10)
        local b = makeButton(r, info.Primary and "Primary" or "Default", info.Text or "Button", {Size=UDim2.new(1, 0, 0, info.Primary and 38 or 34)})
        local e = {Type="Button", Button=b, Info=info}
        b.MouseButton1Click:Connect(function()
            if info.DoubleClick then
                if e.Armed and os.clock() - e.Armed < 1.5 then e.Armed = nil b.Text = info.Text safe(info.Func) return end
                e.Armed = os.clock()
                b.Text = "Click again to confirm"
                task.delay(1.5, function() if e.Armed then e.Armed = nil b.Text = info.Text end end)
                return
            end
            safe(info.Func)
        end)
        function e:SetText(t) b.Text = t end
        function e:AddButton(i2, f2) return G2:AddButton(i2, f2) end
        visibility(e, r, divider)
        return e
    end

    function G2:AddLabel(info, wrap)
        if type(info) ~= "table" then info = {Text=info, DoesWrap=wrap} end
        local wraps = info.DoesWrap == true or wrap == true
        local r, divider = row("Label")
        local lbl = text({Parent=r, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=info.Text or "", TextSize=13,
            FontFace=wraps and REG or SEMI, TextColor3=wraps and R.Muted or R.Ink, TextWrapped=true, RichText=true})
        local e = {Type="Label", Label=lbl, Text=lbl.Text}
        function e:SetText(t) e.Text = tostring(t) lbl.Text = e.Text end
        function e:AddKeyPicker(kidx, kInfo)
            lbl.Size = UDim2.new(1, -106, 0, 0)
            return keyPicker(r, 0, kidx, kInfo)
        end
        visibility(e, r, divider)
        return e
    end

    -- Info row (the Nightline DockPanel rows): icon, title, muted text, optional right-side value
    function G2:AddInfo(info)
        info = info or {}
        local r, divider = row("Info", 12)
        local iconName = info.Icon or "Stack"
        local ic = drawIcon(r, iconName, iconName == "Logo" and Color3.new(1, 1, 1) or R.Muted, 1.45, iconName == "Logo" and 1 or 1)
        ic.Frame.Position = UDim2.fromOffset(1, iconName == "Logo" and 10 or 9)
        if iconName == "Logo" and ic.Frame:IsA("ImageLabel") then logoGradient(ic.Frame) end
        local col = new("Frame", {Position=UDim2.fromOffset(29, 0), Size=UDim2.new(1, -29 - (info.Value and 56 or 0), 0, 0), AutomaticSize=Enum.AutomaticSize.Y,
            BackgroundTransparency=1, Parent=r}, {list(3)})
        local t = text({Parent=col, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=info.Title or "", TextSize=13, FontFace=SEMI,
            TextWrapped=true, LayoutOrder=1})
        local d = text({Parent=col, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=info.Text or "", TextSize=13, TextColor3=R.Muted,
            TextWrapped=true, LayoutOrder=2, RichText=true})
        local v
        if info.Value then
            v = text({Parent=r, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, 0), Size=UDim2.fromOffset(52, 17), Text=info.Value, TextSize=12,
                FontFace=SEMI, TextColor3=R.Secondary, TextXAlignment=Enum.TextXAlignment.Right})
        end
        local e = {Type="Info"}
        function e:SetText(x) d.Text = x end
        function e:SetTitle(x) t.Text = x end
        function e:SetValue(x) if v then v.Text = x end end
        visibility(e, r, divider)
        return e
    end

    -- Colour picker: swatch + hex on the row; the dialog has a saturation/value square, a hue bar and a hex box
    function G2:AddColorPicker(idx, info)
        info = info or {}
        local r, divider = row("Color")
        local e = element("ColorPicker", idx, info)
        e.Value = info.Default or Color3.new(1, 1, 1)
        local _, title = textColumn(r, info.Text or info.Title or idx, nil, 120)
        local hexLbl = text({Parent=r, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -38, 0, 0), Size=UDim2.fromOffset(76, 17), TextSize=12,
            TextColor3=R.Muted, TextXAlignment=Enum.TextXAlignment.Right})
        local sw = new("TextButton", {AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, -2.5), Size=UDim2.fromOffset(28, 22), Text="",
            AutoButtonColor=false, Parent=r}, {corner(7), stroke(R.Line)})
        local hit = new("TextButton", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, Text="", ZIndex=2, Parent=r})
        local function paint() sw.BackgroundColor3 = e.Value hexLbl.Text = "#" .. e.Value:ToHex():upper() end
        function e:Set(c, silent)
            e.Value = c
            paint()
            if not silent then e:_fire() end
        end
        function e:SetValueRGB(c) e:Set(c) end
        function e:SetValue(hsv) if typeof(hsv) == "Color3" then e:Set(hsv) elseif type(hsv) == "table" then e:Set(Color3.fromHSV(hsv[1], hsv[2], hsv[3])) end end
        function e:SetText(t) title.Text = t end
        local function open()
            local D = Window._dialog
            local body = D.Body
            body:ClearAllChildren()
            local original = e.Value
            local h, sat, val = e.Value:ToHSV()
            local sq = new("TextButton", {Size=UDim2.new(1, 0, 0, 150), Text="", AutoButtonColor=false, Parent=body}, {corner(10)})
            new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=Color3.new(1, 1, 1), Parent=sq},
                {corner(10), new("UIGradient", {Transparency=NumberSequence.new(0, 1)})})
            new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=Color3.new(0, 0, 0), Parent=sq},
                {corner(10), new("UIGradient", {Transparency=NumberSequence.new(1, 0), Rotation=90})})
            local ring = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(14, 14), BackgroundTransparency=1, Parent=sq},
                {corner(7), new("UIStroke", {Color=Color3.new(1, 1, 1), Thickness=2})})
            local keys = {}
            for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1))) end
            local hueBar = new("TextButton", {Position=UDim2.fromOffset(0, 162), Size=UDim2.new(1, 0, 0, 14), Text="", AutoButtonColor=false,
                BackgroundColor3=Color3.new(1, 1, 1), Parent=body}, {corner(7), new("UIGradient", {Color=ColorSequence.new(keys)})})
            local knob = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0, 0.5), Size=UDim2.fromOffset(8, 20),
                BackgroundColor3=Color3.new(1, 1, 1), Parent=hueBar}, {corner(4), new("UIStroke", {Color=Color3.new(0, 0, 0), Transparency=0.5})})
            local preview = new("Frame", {Position=UDim2.fromOffset(0, 190), Size=UDim2.fromOffset(34, 34), Parent=body}, {corner(10), stroke(R.Line)})
            local field = new("Frame", {Position=UDim2.fromOffset(44, 190), Size=UDim2.new(1, -44, 0, 34), BackgroundColor3=R.ButtonBg, Parent=body}, {corner(12)})
            local fs = stroke(R.Line) fs.Parent = field
            local box = new("TextBox", {Position=UDim2.fromOffset(12, 0), Size=UDim2.new(1, -24, 1, 0), BackgroundTransparency=1, Text="",
                TextColor3=R.Ink, TextSize=13, FontFace=REG, ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Left, Parent=field})
            local lastFire = 0
            local function update(fire)
                sq.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                ring.Position = UDim2.fromScale(sat, 1 - val)
                knob.Position = UDim2.fromScale(h, 0.5)
                local c = Color3.fromHSV(h, sat, val)
                preview.BackgroundColor3 = c
                if not box:IsFocused() then box.Text = "#" .. c:ToHex():upper() end
                if fire == true or (fire and os.clock() - lastFire > 0.06) then lastFire = os.clock() e:Set(c) end
            end
            local mode
            local function drag(pos)
                if mode == "sv" then
                    sat = math.clamp((pos.X - sq.AbsolutePosition.X) / sq.AbsoluteSize.X, 0, 1)
                    val = 1 - math.clamp((pos.Y - sq.AbsolutePosition.Y) / sq.AbsoluteSize.Y, 0, 1)
                elseif mode == "hue" then
                    h = math.clamp((pos.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 0.999)
                end
                update("throttle")
            end
            local conns = {}
            local function begin(m) return function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then mode = m drag(i.Position) end
            end end
            table.insert(conns, sq.InputBegan:Connect(begin("sv")))
            table.insert(conns, hueBar.InputBegan:Connect(begin("hue")))
            table.insert(conns, UserInputService.InputChanged:Connect(function(i)
                if mode and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then drag(i.Position) end
            end))
            table.insert(conns, UserInputService.InputEnded:Connect(function(i)
                if mode and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then mode = nil update(true) end
            end))
            box.Focused:Connect(function() fs.Color = R.Ink end)
            box.FocusLost:Connect(function()
                fs.Color = R.Line
                local ok, c = pcall(Color3.fromHex, (box.Text:gsub("[^%x]", "")))
                if ok and c then h, sat, val = c:ToHSV() end
                update(true)
            end)
            local cancel = makeButton(body, "Quiet", "Cancel", {Size=UDim2.fromOffset(0, 34), AutoX=true, PadX=12, Position=UDim2.fromOffset(-12, 240)})
            local done = makeButton(body, "Primary", "Done", {Size=UDim2.fromOffset(90, 42), AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, 236)})
            cancel.MouseButton1Click:Connect(function() e:Set(original) D.Close() end)
            done.MouseButton1Click:Connect(function() update(true) D.Close() end)
            D.SetCleanup(function() for _, c in conns do c:Disconnect() end end)
            update(false)
            D.Open(info.Text or info.Title or "Colour", 62 + 236 + 42 + 18)
        end
        sw.MouseButton1Click:Connect(open)
        hit.MouseButton1Click:Connect(open)
        paint()
        visibility(e, r, divider)
        if idx then Library.Options[idx] = e end
        return e
    end
    function G2:AddLabelColorPicker(idx, info) return G2:AddColorPicker(idx, info) end

    -- Theme manager: presets plus a custom editor (Background, panels, text, accent pair, logo pair)
    function G2:AddThemeManager()
        local names = {}
        for _, p in PRESETS do table.insert(names, p.Name) end
        local dd = G2:AddDropdown(nil, {Text="Theme", Values=names, AllowNull=false, NullText="Custom"})
        dd.Value = Library.ThemeName ~= "Custom" and Library.ThemeName or nil
        dd:SetValues(names)
        local FIELDS = {{"Background", "Background"}, {"Surface", "Cards & panels"}, {"Text", "Text"}, {"Accent", "Accent"},
            {"AccentShade", "Accent shade"}, {"Logo", "Logo colour"}, {"LogoShade", "Logo shade"}}
        local pickers = {}
        local syncing = false
        local function sync()
            syncing = true
            for _, f in FIELDS do pickers[f[1]]:Set(hex(Library.ThemeSeeds[f[1]]), true) end
            syncing = false
        end
        for _, f in FIELDS do
            local pk = G2:AddColorPicker(nil, {Text=f[2], Default=hex(Library.ThemeSeeds[f[1]])})
            pk:OnChanged(function(c)
                if syncing then return end
                local seeds = table.clone(Library.ThemeSeeds)
                seeds[f[1]] = "#" .. c:ToHex():upper()
                Library:SetTheme({Seeds=seeds})
                if dd.Value ~= nil then dd.Value = nil dd:SetValues(names) end
            end)
            pickers[f[1]] = pk
        end
        dd:OnChanged(function(v) if v then Library:SetTheme(v) sync() end end)
        -- follow theme changes made anywhere (other windows, scripts)
        table.insert(Library.ThemeHooks, function()
            sync()
            local want = Library.ThemeName ~= "Custom" and Library.ThemeName or nil
            if dd.Value ~= want then dd.Value = want dd:SetValues(names) end
        end)
        G2:AddButton({Text="Reset to Nightline", Func=function() Library:SetTheme("Nightline") dd.Value = "Nightline" dd:SetValues(names) sync() end})
        -- Look and extras get their own boxes on the Settings tab
        local look, extras = G2, G2
        if G.Tab then
            look = G.Tab:AddGroupbox({Name="Menu look", Side=G.Side or "Left", NoExtras=true})
            extras = G.Tab:AddGroupbox({Name="Menu extras", Side=(G.Side == "Right") and "Left" or "Right", NoExtras=true})
        end
        if Library.LightsSeason then
            look:AddToggle(nil, {Text="Christmas lights", Default=Library.LightsOn, Callback=function(v) Library:SetLights(v) end})
        end
        look:AddToggle(nil, {Text="Live weather on Home", Default=Library.LiveSkyOn, Tooltip="The game's sky and weather behind the greeting.",
            Callback=function(v) Library:SetLiveSky(v) end})
        -- Same file the ethereal.cc loader reads: on = skip the loader window next time
        local AUTO_FILE = "VXNQR/autolaunch.txt"
        local autoNow = false
        pcall(function() autoNow = isfile(AUTO_FILE) and readfile(AUTO_FILE) == "1" end)
        look:AddToggle(nil, {Text="Auto launch", Default=autoNow, Tooltip="Skip the loader window next time.",
            Callback=function(v) pcall(function() if not isfolder("VXNQR") then makefolder("VXNQR") end writefile(AUTO_FILE, v and "1" or "0") end) end})
        do
            local token = 0
            look:AddSlider(nil, {Text="Menu size", Default=math.floor(Library.Zoom * 100 + 0.5), Min=40, Max=100, Rounding=0, Suffix="%",
                Callback=function(v)
                    token += 1
                    local me = token
                    task.delay(0.35, function() if me == token then Library:SetZoom(v / 100) end end)
                end})
        end
        for _, x in {
            {"RunCount", "Running count", "Green number next to each tab: how many of its features are on."},
            {"Binds", "Keybinds", "Hover a switch and click the key button next to it, then press a key."},
            {"BindPopup", "Keybind popup", "Small popup when a key turns something on or off."},
            {"Reset", "Reset buttons", "Puts a section back how it started."},
            {"Fold", "Fold sections", "Click a section's title to hide it."},
        } do
            extras:AddToggle(nil, {Text=x[2], Default=Library.Extras[x[1]], Tooltip=x[3], Callback=function(v) Library:SetExtra(x[1], v) end})
        end
        return dd
    end

    function G2:AddDivider()
        -- An empty spacer row: the next row draws its own divider
        local spacer = new("Frame", {Size=UDim2.new(1, 0, 0, 6), BackgroundTransparency=1, LayoutOrder=nextOrder(), Parent=G.Box})
        return {SetVisible=function(_, on) spacer.Visible = on end}
    end

    G2.Container = G.Box
    return G2
end

---------------------------------------------------------------------------------------------------
-- Hub pages every script gets: Home, Changelog, Feedback, Favorites and Cloud.
-- Source: lib/src/hub.lua, put into Nightline.lua by lib/_build.py. A problem in here never stops a script from loading.
local HUB_GAMES = {
    {Id=5750914919, Slug="fisch", Name="Fisch", Place=16732694052},
    {Id=7671049560, Slug="the-forge", Name="The Forge"},
    {Id=994732206, Slug="blox-fruits", Name="Blox Fruits"},
    {Id=3317771874, Slug="pet-simulator-99", Name="Pet Simulator 99"},
    {Id=7326934954, Slug="99-nights", Name="99 Nights"},
    {Id=383310974, Slug="adopt-me", Name="Adopt Me!"},
    {Id=10563114921, Slug="steal-an-egg", Name="Steal An Egg"},
    {Id=10776692342, Slug="snipe-for-animals", Name="Snipe For Animals"},
}

local Hub = {Env=(getgenv and getgenv()) or _G}
Hub.Site = type(Hub.Env.VXNQRSite) == "string" and Hub.Env.VXNQRSite or "https://etherealhub.cc"
Hub.Discord = "https://discord.gg/cxmDRd7Wtu"
Hub.Players = game:GetService("Players")
Hub.Player = Hub.Players.LocalPlayer
Hub.Started = os.clock()
for _, g in HUB_GAMES do if g.Id == game.GameId then Hub.Game = g end end
Hub.Slug = Hub.Game and Hub.Game.Slug or nil
Hub.GameName = Hub.Game and Hub.Game.Name or "This game"

function Hub.elevate() if setthreadidentity then pcall(setthreadidentity, 8) end end
function Hub.say(msg) Library:Notify({Description=msg, Time=5}) end
function Hub.read(path)
    local ok, t = pcall(function() return Http:JSONDecode(readfile(path)) end)
    return ok and type(t) == "table" and t or nil
end
function Hub.write(path, t) pcall(function() writefile(path, Http:JSONEncode(t)) end) end
function Hub.copy(value, done)
    local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if type(fn) == "function" and pcall(fn, value) then Hub.say(done) else Hub.say("Your executor can't copy. It's " .. value) end
end
-- One web request to the site. Returns the answer, or nil and something a person can read.
function Hub.call(path, body)
    local send = (type(request) == "function" and request) or (type(http_request) == "function" and http_request) or (syn and syn.request) or nil
    if not send then return nil, "Your executor can't send web requests" end
    local ok, res = pcall(send, {Url=Hub.Site .. path, Method=body and "POST" or "GET", Headers={["Content-Type"]="application/json"},
        Body=body and Http:JSONEncode(body) or nil})
    Hub.elevate()
    if not ok or type(res) ~= "table" then return nil, "Couldn't reach the site. Check your internet and try again." end
    local good, data = pcall(function() return Http:JSONDecode(res.Body) end)
    if not good or type(data) ~= "table" then return nil, "The site is down right now. Try again later." end
    if data.error then return nil, tostring(data.error) end
    return data
end
-- "AquaBestMinutes" -> "Aqua best minutes"
function Hub.readable(key)
    local s = key:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2")
    return s:sub(1, 1) .. s:sub(2):gsub("%f[%a]%u%l", string.lower)
end
function Hub.shown(v)
    if v == true then return "On" elseif v == false then return "Off" end
    if type(v) == "table" then
        local t = {}
        for k in v do table.insert(t, tostring(k)) end
        table.sort(t)
        return #t == 0 and "None" or table.concat(t, ", ")
    end
    return v == "" and "Not set" or tostring(v)
end

-- Building blocks -------------------------------------------------------------------------------
local function flow(parent, gap, order, dir)
    return new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=order or 0, Parent=parent}, {list(gap or 8, dir)})
end
local function say(parent, str, size, face, color, order)
    return text({Parent=parent, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=str, TextSize=size or 13, FontFace=face or REG,
        TextColor3=color or R.Ink, TextWrapped=true, LayoutOrder=order or 0})
end
local function panel(parent, order, gap)
    return new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Panel, LayoutOrder=order or 0, Parent=parent},
        {corner(18), rim(), pad(16, 15, 16, 16), list(gap or 11)})
end
-- A whole-width area on a tab page, for layouts that aren't two columns of boxes
local function canvas(tab, gap)
    return new("Frame", {Size=UDim2.new(1, -3, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Parent=tab.Page}, {list(gap or 12)})
end
local function fact(parent, label, order, split)
    split = split or 0.4
    local r = new("Frame", {Size=UDim2.new(1, 0, 0, 22), BackgroundTransparency=1, LayoutOrder=order, Parent=parent})
    text({Parent=r, Size=UDim2.new(split, 0, 1, 0), Text=label, TextSize=13, TextColor3=R.Muted, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
    return text({Parent=r, Position=UDim2.new(split, 8, 0, 0), Size=UDim2.new(1 - split, -8, 1, 0), Text="", TextSize=13, FontFace=SEMI,
        TextXAlignment=Enum.TextXAlignment.Right, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
end
-- Button with an icon in front; sized to its text unless a size is given
local function iconButton(parent, kind, icon, label, opts)
    opts = opts or {}
    local wide = measure(label, 13, SEMI)
    local b = makeButton(parent, kind, "", {Size=opts.Size or UDim2.fromOffset(math.ceil(wide) + 54, 34), LayoutOrder=opts.LayoutOrder, Position=opts.Position,
        AnchorPoint=opts.AnchorPoint})
    local ink = kind == "Primary" and R.AccentInk or kind == "Quiet" and R.Secondary or R.Ink
    local inner = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.fromOffset(math.ceil(wide) + 24, 16), BackgroundTransparency=1,
        ZIndex=2, Parent=b})
    drawIcon(inner, icon, ink)
    local l = text({Parent=inner, Position=UDim2.fromOffset(23, 0), Size=UDim2.new(1, 10, 1, 0), Text=label, TextSize=13, FontFace=SEMI, TextColor3=ink,
        TextYAlignment=Enum.TextYAlignment.Center, ZIndex=2})
    local api = {Button=b}
    function api.SetText(s)
        l.Text = s
        inner.Size = UDim2.fromOffset(math.ceil(measure(s, 13, SEMI)) + 24, 16)
    end
    return api
end
local function bubble(parent, icon, size)
    size = size or 34
    local f = new("Frame", {Size=UDim2.fromOffset(size, size), BackgroundColor3=R.ButtonBg, Parent=parent}, {corner(math.floor(size * 0.3)), stroke(R.Line)})
    local ic = drawIcon(f, icon, R.Secondary)
    ic.Frame.AnchorPoint, ic.Frame.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
    return f
end
-- Row of choices, one picked: a segmented switch
local function segments(parent, names, picked, fn, order)
    local box = new("Frame", {Size=UDim2.fromOffset(0, 36), AutomaticSize=Enum.AutomaticSize.X, BackgroundColor3=R.Canvas, LayoutOrder=order or 0, Parent=parent},
        {corner(12), stroke(R.Line), pad(3, 3), list(2, Enum.FillDirection.Horizontal)})
    local all, api = {}, {Frame=box, Value=picked}
    local function paint()
        for name, b in all do
            tween(b, 110, {BackgroundTransparency=name == api.Value and 0 or 1, TextColor3=name == api.Value and R.Ink or R.Muted})
        end
    end
    for i, name in names do
        local b = new("TextButton", {AutoButtonColor=false, Text=name, TextSize=13, FontFace=SEMI, TextColor3=R.Muted, BackgroundColor3=R.ButtonBg, BackgroundTransparency=1,
            Size=UDim2.fromOffset(math.ceil(measure(name, 13, SEMI)) + 24, 30), LayoutOrder=i, Parent=box}, {corner(9)})
        all[name] = b
        b.MouseButton1Click:Connect(function()
            if api.Value == name then return end
            api.Value = name
            paint()
            safe(fn, name)
        end)
    end
    table.insert(Library.ThemeHooks, paint)
    paint()
    return api
end
-- Text box with its own label, counter and more than one line if you want
local function field(parent, label, placeholder, max, lines, order)
    local h = lines and lines > 1 and lines * 17 + 20 or 38
    local box = flow(parent, 6, order)
    local head = new("Frame", {Size=UDim2.new(1, 0, 0, 16), BackgroundTransparency=1, Parent=box})
    text({Parent=head, Size=UDim2.new(1, -70, 1, 0), Text=label, TextSize=13, FontFace=SEMI, TextColor3=R.Secondary})
    local left = text({Parent=head, AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0), Size=UDim2.new(0, 70, 1, 0), Text="", TextSize=12, TextColor3=R.Muted,
        TextXAlignment=Enum.TextXAlignment.Right})
    local frame = new("Frame", {Size=UDim2.new(1, 0, 0, h), BackgroundColor3=R.Canvas, LayoutOrder=2, ClipsDescendants=true, Parent=box}, {corner(11)})
    local edge = stroke(R.Line) edge.Parent = frame
    local multi = lines ~= nil and lines > 1
    local t = new("TextBox", {Position=UDim2.fromOffset(12, multi and 10 or 0), Size=UDim2.new(1, -24, 1, multi and -20 or 0), BackgroundTransparency=1, Text="",
        PlaceholderText=placeholder or "", PlaceholderColor3=R.Muted, TextColor3=R.Ink, TextSize=13, FontFace=REG, ClearTextOnFocus=false, MultiLine=multi, TextWrapped=multi,
        TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center, ClipsDescendants=true, Parent=frame})
    local function count() left.Text = #t.Text > max * 0.6 and ("%d / %d"):format(#t.Text, max) or "" end
    t:GetPropertyChangedSignal("Text"):Connect(function()
        if #t.Text > max then t.Text = t.Text:sub(1, max) end
        count()
    end)
    t.Focused:Connect(function() tween(edge, 100, {Color=R.Accent}) end)
    t.FocusLost:Connect(function() tween(edge, 100, {Color=R.Line}) end)
    return {Box=t, Get=function() return (t.Text:gsub("^%s+", ""):gsub("%s+$", "")) end, Frame=box}
end
-- What a page shows when there's nothing in it
local function emptyState(parent, icon, title, line, order)
    local card = panel(parent, order, 6)
    card.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    card.UIPadding.PaddingTop, card.UIPadding.PaddingBottom = UDim.new(0, 30), UDim.new(0, 32)
    bubble(card, icon, 44).LayoutOrder = 1
    new("Frame", {Size=UDim2.fromOffset(1, 2), BackgroundTransparency=1, LayoutOrder=2, Parent=card})
    say(card, title, 15, SEMI, R.Ink, 3).TextXAlignment = Enum.TextXAlignment.Center
    say(card, line, 13, REG, R.Muted, 4).TextXAlignment = Enum.TextXAlignment.Center
    return card
end
local function clearKids(frame) for _, c in frame:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end end

-- Weather sky behind the Home greeting ---------------------------------------------------------
local WeatherSky = (function()
-- WeatherSky: an animated sky that follows the game's own time of day and weather.
    -- Drawn from real textures (cloud decks, rain and snow sheets, star field) that scroll and fade.
    --   local sky = WeatherSky(parent, {Height=128, Textures={clouds_near=assetId, ...}, State=function() return {Weather=, Clock=, Season=} end})
    --   sky.Content  -- frame on top of the sky for text and buttons
    --   sky.Info     -- latest {Weather, Clock, Season}
    --   sky.Override -- table merged into Info (preview)
    --   sky.SetVisible(bool) / sky.Destroy()
    local Run = game:GetService("RunService")
    local Lighting = game:GetService("Lighting")
    local RS = game:GetService("ReplicatedStorage")
    
    local function hex(h) return Color3.fromHex(h) end
    local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
    
    -- Sky colours over a day: hour, top, bottom
    local SKY = {
        {0, hex"#060A18", hex"#121A33"},
        {4.6, hex"#0A1130", hex"#1B2146"},
        {5.7, hex"#2A2C5C", hex"#C9706A"},
        {6.6, hex"#4A6FBF", hex"#F3B98E"},
        {8.5, hex"#2F79DE", hex"#8CC3F1"},
        {15.5, hex"#2B74D8", hex"#97C9F2"},
        {17.4, hex"#3D5DAA", hex"#F2A56E"},
        {18.4, hex"#2B2757", hex"#DC705A"},
        {19.6, hex"#0D1332", hex"#272350"},
        {24, hex"#060A18", hex"#121A33"},
    }
    local function skyAt(h)
        for i = 1, #SKY - 1 do
            local a, b = SKY[i], SKY[i + 1]
            if h >= a[1] and h <= b[1] then
                local t = (h - a[1]) / (b[1] - a[1])
                return a[2]:Lerp(b[2], t), a[3]:Lerp(b[3], t)
            end
        end
        return SKY[1][2], SKY[1][3]
    end
    local function daylight(h)
        if h < 5 or h > 19.6 then return 0 end
        if h < 7 then return (h - 5) / 2 end
        if h > 17.6 then return 1 - (h - 17.6) / 2 end
        return 1
    end
    
    -- How each weather looks. cloud = fair-weather cloud amount 0..1, deck = overcast 0..1, rain/snow 0..1.
    local KIND = {
        Clear={cloud=0.35}, ["Tropical Sun"]={cloud=0.2, tint=hex"#FFB347", tintAmt=0.15},
        Rain={cloud=0.6, deck=0.85, rain=0.7}, Stormy={cloud=0.5, deck=1, rain=1, lightning=true, wind=1.8},
        ["Raging Squall"]={cloud=0.6, deck=1, rain=1, wind=3}, ["Tropical Squall"]={cloud=0.7, deck=0.75, rain=0.85, wind=2.4},
        ["Sovereign Storm"]={cloud=0.5, deck=1, rain=0.9, lightning=true, tint=hex"#6B3FA0", tintAmt=0.3},
        Tornado={cloud=0.6, deck=1, rain=0.5, wind=4}, Windy={cloud=0.85, wind=4},
        Foggy={cloud=0.3, deck=0.4, fog=1},
        ["Aurora Borealis"]={cloud=0.15, aurora={hex"#3BE3A0", hex"#40C8E8", hex"#9B6BFF"}},
        ["Northstar Borealis"]={cloud=0.15, aurora={hex"#7FB8FF", hex"#B9F3FF", hex"#3BE3A0"}},
        ["Frost Moon"]={cloud=0.4, deck=0.4, snow=1, tint=hex"#9CC9FF", tintAmt=0.2},
        Eclipse={cloud=0.3, eclipse=hex"#FFB070"}, ["Lunar Eclipse"]={cloud=0.3, eclipse=hex"#D0442F", tint=hex"#7A1F18", tintAmt=0.25},
        ["Evershifting Eclipse"]={cloud=0.3, eclipse=hex"#A070FF", tint=hex"#3C2470", tintAmt=0.3},
        Starfall={cloud=0.15, meteors=1.2}, ["Meteoric Outburst"]={cloud=0.25, meteors=2.2, tint=hex"#FF7A3D", tintAmt=0.15},
        ["Celestial Congregation"]={cloud=0.15, meteors=1.5, tint=hex"#B48CFF", tintAmt=0.2},
        Rainbow={cloud=0.5, rainbow=true}, ["Jack-o-Moon"]={cloud=0.3, tint=hex"#FF7A1A", tintAmt=0.22},
        ["Abyssal Alignment"]={cloud=0.3, tint=hex"#1E3A8A", tintAmt=0.3},
        -- Fisch's Sovereign Reckoning: purple cosmic sky, a glowing arc and falling shards, day or night
        ["Sovereign Reckoning"]={cloud=0.05, cosmic=1, shards=1},
        ["Sovereign Surge"]={cloud=0.6, wind=2.4, tint=hex"#3DD6C6", tintAmt=0.18},
    }
    
    -- Default state: Lighting time, plus ReplicatedStorage.world.weather / season when the game has them (Fisch does).
    local Shared, Library
    local function defaultState(elevate)
        local w = RS:FindFirstChild("world")
        local wv, sv = w and w:FindFirstChild("weather"), w and w:FindFirstChild("season")
        local weather = wv and wv:IsA("ValueBase") and tostring(wv.Value) or nil
        -- Fisch runs special weathers (Sovereign Reckoning, eclipses...) next to the normal one; show the special one.
        local mods = RS:FindFirstChild("shared") and RS.shared:FindFirstChild("modules")
        if mods and mods:FindFirstChild("SharedWeather") then
            pcall(function()
                Shared = Shared or require(mods.SharedWeather)
                Library = Library or require(mods.library.weathers)
                for _, name in Shared.GetAllActive() do
                    local def = Library[tostring(name)]
                    if type(def) == "table" and def.Group and def.Group ~= "main" then weather = tostring(name) break end
                end
            end)
            if elevate then elevate() end
        end
        return {Weather=weather, Season=sv and sv:IsA("ValueBase") and tostring(sv.Value) or nil, Clock=Lighting.ClockTime}
    end
    
    return function(parent, opts)
        opts = opts or {}
        local H = opts.Height or 128
        local TX = opts.Textures or {}
        local getState = opts.State or function() return defaultState(opts.Elevate) end
        local function new(class, props)
            local o = Instance.new(class)
            for k, v in props do if k ~= "Parent" then o[k] = v end end
            o.Parent = props.Parent
            return o
        end
        -- A texture that repeats; scrolled by moving it inside the card. tw/th = size of one tile in pixels.
        local function layer(tex, tw, th, z, p)
            local img = new("ImageLabel", {BackgroundTransparency=1, Image=TX[tex] or "", ScaleType=Enum.ScaleType.Tile, TileSize=UDim2.fromOffset(tw, th),
                ImageTransparency=1, ZIndex=z, Parent=p or nil})
            return {Img=img, W=tw, H=th}
        end
    
        local root = new("CanvasGroup", {Size=UDim2.new(1, 0, 0, H), BackgroundColor3=hex"#101522", BorderSizePixel=0, Parent=parent})
        new("UICorner", {CornerRadius=UDim.new(0, 18), Parent=root})
        new("UIStroke", {Color=WHITE, Transparency=0.88, Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=root})
        local sky = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=WHITE, BorderSizePixel=0, ZIndex=1, Parent=root})
        local skyGrad = new("UIGradient", {Rotation=90, Parent=sky})
        local tintF = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=WHITE, BackgroundTransparency=1, BorderSizePixel=0, ZIndex=2, Parent=root})
        new("UIGradient", {Rotation=90, Transparency=NumberSequence.new(0, 0.6), Parent=tintF})
    
        -- Night sky
        local stars = layer("stars", 512, 128, 3, root)
        stars.Img.Size = UDim2.new(1, 512, 1, 0)
        -- Aurora: two curtain layers drifting against each other so the light shimmers
        local auroraA = layer("aurora", 720, 180, 3, root)
        auroraA.Img.Size, auroraA.Img.Position = UDim2.new(1, 720, 0, 180), UDim2.fromOffset(0, -40)
        local auroraB = layer("aurora", 560, 140, 3, root)
        auroraB.Img.Size, auroraB.Img.Position = UDim2.new(1, 560, 0, 140), UDim2.fromOffset(0, -30)
        -- Cosmic arc and nebula (Sovereign Reckoning)
        local nebula = layer("nebula", 760, 190, 4, root)
        nebula.Img.Size, nebula.Img.Position = UDim2.new(1, 760, 0, 190), UDim2.fromOffset(0, -34)
        -- Meteors: glowing head with a burning tail
        local meteors = {}
        for i = 1, 4 do
            local f = new("ImageLabel", {AnchorPoint=Vector2.new(1, 0.5), Size=UDim2.fromOffset(150, 18), BackgroundTransparency=1, Image=TX.meteor or "",
                ImageTransparency=1, Rotation=28, ZIndex=5, Parent=root})
            meteors[i] = {F=f, Life=0}
        end
        -- Rainbow: soft and see-through, with the faint second bow above it
        local bow = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0), Size=UDim2.fromOffset(H * 4.6, H * 1.72), Position=UDim2.new(0.6, 0, 0, -2),
            BackgroundTransparency=1, Image=TX.rainbow or "", ImageTransparency=1, ZIndex=3, Parent=root})
        -- Sun and moon
        local sun = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(H * 1.3, H * 1.3), BackgroundTransparency=1, Image=TX.sun or "", ImageTransparency=1, ZIndex=4, Parent=root})
        local moonGlow = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(H * 0.7, H * 0.7), BackgroundTransparency=1, Image=TX.sun or "", ImageTransparency=1, ImageColor3=hex"#BFD3FF", ZIndex=4, Parent=root})
        local moon = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(20, 20), BackgroundTransparency=1, Image=TX.moon or "", ImageTransparency=1, ImageColor3=hex"#F1F4FA", ZIndex=5, Parent=root})
        local eclipseImg = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(H * 0.95, H * 0.95), BackgroundTransparency=1, Image=TX.eclipse or "", ImageTransparency=1, ZIndex=5, Parent=root})
        -- Clouds: far deck, near cumulus, overcast, fog
        local far = layer("clouds_far", 640, 120, 6, root)
        far.Img.Size, far.Img.Position = UDim2.new(1, 640, 0, 120), UDim2.fromOffset(0, -18)
        local near = layer("clouds_near", 680, 170, 7, root)
        near.Img.Size, near.Img.Position = UDim2.new(1, 680, 0, 170), UDim2.fromOffset(0, -22)
        local deck = layer("overcast", 560, 140, 8, root)
        deck.Img.Size, deck.Img.Position = UDim2.new(1, 560, 0, 140), UDim2.fromOffset(0, -6)
        local fog = layer("fog", 700, 175, 9, root)
        fog.Img.Size, fog.Img.Position = UDim2.new(1, 700, 0, 175), UDim2.fromOffset(0, -20)
        -- Rain and snow sheets, in a tilted holder so wind can slant them
        local precip = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.new(1.3, 0, 0, H * 2.2), BackgroundTransparency=1, ZIndex=10, Parent=root})
        local rainFar = layer("rain_far", 200, 200, 10, precip)
        local rainNear = layer("rain_near", 340, 340, 11, precip)
        local snowFar = layer("snow_far", 140, 140, 10, precip)
        local snowNear = layer("snow_near", 220, 220, 11, precip)
        local shardFar = layer("shards", 170, 170, 10, precip)
        local shardNear = layer("shards", 280, 280, 11, precip)
        for _, l in {rainFar, rainNear, snowFar, snowNear, shardFar, shardNear} do l.Img.Size = UDim2.new(1, 0, 1, l.H) end
        local bolts = {}
        for i = 1, 3 do
            bolts[i] = new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0), Size=UDim2.fromOffset(H * 0.42, H * 1.1), Position=UDim2.fromOffset(0, -6), BackgroundTransparency=1,
                Image=TX["bolt" .. i] or "", ImageTransparency=1, ZIndex=9, Parent=root})
        end
        local boltI, boltA = 1, 0
        local flash = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=hex"#E8EEFF", BackgroundTransparency=1, BorderSizePixel=0, ZIndex=12, Parent=root})
        -- Keeps the text readable
        local scrim = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundColor3=BLACK, BackgroundTransparency=0, BorderSizePixel=0, ZIndex=13, Parent=root})
        local scrimGrad = new("UIGradient", {Parent=scrim})
        local content = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, ZIndex=20, Parent=root})
    
        -- Animation -----------------------------------------------------------------------------------
        local api = {Root=root, Content=content, Info=getState(), Override=nil}
        local t, acc, readAt = 0, 0, -1
        local cur = {cloud=0.35, deck=0, rain=0, snow=0, fog=0, aurora=0, bow=0, tintAmt=0, tint=WHITE, wind=1, eclipse=0, cosmic=0, shards=0}
        local off = {far=0, near=0, deck=0, fog=0, stars=0, rf=0, rn=0, sf=0, sn=0, neb=0, hf=0, hn=0}
        local flashA, nextFlash, nextMeteor = 0, 3, 2
        local visible = true
        local function approach(a, b, k) return a + (b - a) * k end
        local function scrollX(l, o) l.Img.Position = UDim2.fromOffset(-(o % l.W), l.Img.Position.Y.Offset) end
        local function scrollY(l, o) l.Img.Position = UDim2.fromOffset(0, (o % l.H) - l.H) end
        local function arc(p) return UDim2.fromScale(0.08 + 0.84 * p, 0.95 - math.sin(math.pi * p) * 0.72) end
        local function step(dt)
            t += dt
            if t - readAt > 1 then
                readAt = t
                local ok, s = pcall(getState)
                if ok and type(s) == "table" then api.Info = s end
                if api.Override then for k, v in api.Override do api.Info[k] = v end end
            end
            local info = api.Info
            local clock = tonumber(info.Clock) or 12
            local kind = KIND[tostring(info.Weather)] or {cloud=0.45}
            local k = math.min(1, dt * 1.2)
            for _, key in {"cloud", "deck", "rain", "snow", "fog", "tintAmt", "cosmic", "shards"} do cur[key] = approach(cur[key], kind[key] or 0, k) end
            cur.cloud = approach(cur.cloud, kind.cloud or 0.45, 0)
            cur.aurora = approach(cur.aurora, kind.aurora and 1 or 0, k)
            cur.bow = approach(cur.bow, kind.rainbow and 1 or 0, k)
            cur.eclipse = approach(cur.eclipse, kind.eclipse and 1 or 0, k)
            cur.wind = approach(cur.wind, kind.wind or 1, k)
            if kind.tint then cur.tint = cur.tint:Lerp(kind.tint, k) end
            if kind.aurora then cur.auroraCols = kind.aurora end
            local day = daylight(clock)
            local night = 1 - day
            local top, bottom = skyAt(clock)
            local grey = cur.deck * 0.85 + cur.fog * 0.35
            top = top:Lerp(hex"#39414E":Lerp(hex"#0D1017", night), grey)
            bottom = bottom:Lerp(hex"#6A7484":Lerp(hex"#1A1F2A", night), grey)
            if cur.eclipse > 0.01 then top, bottom = top:Lerp(hex"#120A14", cur.eclipse * 0.7 * day), bottom:Lerp(hex"#2A1420", cur.eclipse * 0.6 * day) end
            top = top:Lerp(hex"#1A104C", cur.cosmic)
            bottom = bottom:Lerp(hex"#5B42C4", cur.cosmic)
            skyGrad.Color = ColorSequence.new(top, bottom)
            root.BackgroundColor3 = bottom
            tintF.BackgroundColor3 = cur.tint
            tintF.BackgroundTransparency = 1 - cur.tintAmt
            -- Stars and auroras
            off.stars += dt * 2
            scrollX(stars, off.stars)
            stars.Img.ImageTransparency = 1 - math.max(night * (1 - grey), cur.cosmic * 0.9) * (0.85 + 0.15 * math.sin(t * 0.7))
            off.neb += dt * 3
            scrollX(nebula, off.neb)
            nebula.Img.ImageTransparency = 1 - cur.cosmic * (0.82 + 0.1 * math.sin(t * 0.8))
            local aur = cur.aurora * (0.35 + 0.65 * night)
            off.auroraA = (off.auroraA or 0) + dt * 6
            off.auroraB = (off.auroraB or 0) - dt * 4
            scrollX(auroraA, off.auroraA) scrollX(auroraB, off.auroraB)
            local cols = cur.auroraCols or {WHITE, WHITE, WHITE}
            auroraA.Img.ImageColor3 = WHITE:Lerp(cols[1], 0.35)
            auroraB.Img.ImageColor3 = WHITE:Lerp(cols[3], 0.45)
            auroraA.Img.ImageTransparency = 1 - aur * (0.75 + 0.2 * math.sin(t * 0.7))
            auroraB.Img.ImageTransparency = 1 - aur * (0.45 + 0.2 * math.sin(t * 0.9 + 2))
            bow.ImageTransparency = 1 - cur.bow * 0.62 * day * (1 - cur.deck)
            -- Sun 6 -> 18 and moon 18 -> 6, on an arc. Hidden behind heavy cloud.
            local clear = math.clamp(1 - cur.deck * 0.9 - cur.fog * 0.6, 0, 1)
            local sp = (clock - 6) / 12
            local sup = (sp > 0 and sp < 1) and math.clamp(math.sin(math.pi * sp) * 4, 0, 1) or 0
            local low = 1 - math.clamp(math.sin(math.pi * math.clamp(sp, 0, 1)) * 2, 0, 1)
            sun.Position = arc(math.clamp(sp, 0, 1))
            sun.ImageColor3 = hex"#FFF3D6":Lerp(hex"#FF9A55", low):Lerp(kind.eclipse or WHITE, cur.eclipse)
            sun.ImageTransparency = 1 - sup * clear * (1 - cur.eclipse * 0.85)
            eclipseImg.Position = sun.Position
            eclipseImg.ImageColor3 = WHITE:Lerp(kind.eclipse or WHITE, 0.35)
            eclipseImg.ImageTransparency = 1 - cur.eclipse * math.max(sup, 0.6) * clear
            local mp = ((clock - 18) % 24) / 12
            local mup = (mp > 0 and mp < 1) and math.clamp(math.sin(math.pi * mp) * 4, 0, 1) or 0
            moon.Position, moonGlow.Position = arc(math.clamp(mp, 0, 1)), arc(math.clamp(mp, 0, 1))
            moon.ImageTransparency = 1 - mup * clear
            moonGlow.ImageTransparency = 1 - mup * clear * 0.35
            -- Meteors
            if kind.meteors and t > nextMeteor then
                nextMeteor = t + (1.6 + math.random() * 2.4) / kind.meteors
                for _, m in meteors do
                    if m.Life <= 0 then m.Life, m.X, m.Y, m.Speed = 1, 0.25 + math.random() * 0.55, -0.1 + math.random() * 0.25, 0.8 + math.random() * 0.6 break end
                end
            end
            local mCol = (kind.tint and WHITE:Lerp(kind.tint, 0.5)) or WHITE
            for _, m in meteors do
                if m.Life > 0 then
                    m.Life -= dt * m.Speed
                    local p = 1 - m.Life
                    -- moves along its own tail direction (28 degrees down to the right)
                    m.F.Position = UDim2.new(m.X, p * 230, m.Y, p * 122)
                    m.F.ImageColor3 = mCol
                    m.F.ImageTransparency = 1 - math.sin(math.pi * math.clamp(p, 0, 1)) * (0.65 + 0.35 * night) * (1 - grey * 0.8)
                else m.F.ImageTransparency = 1 end
            end
            -- Cloud colour follows the light: white by day, warm at sunrise and sunset, blue-grey at night, slate in storms
            local warm = low * day
            local lit = WHITE:Lerp(hex"#FFC7A0", warm * 0.8):Lerp(hex"#3A4462", night * 0.9)
            local stormy = hex"#8D96A6":Lerp(hex"#2A3040", night)
            local wind = cur.wind
            off.far += dt * 3 * wind
            off.near += dt * 7 * wind
            off.deck += dt * 4 * wind
            off.fog += dt * 5 * wind
            scrollX(far, off.far) scrollX(near, off.near) scrollX(deck, off.deck) scrollX(fog, off.fog)
            far.Img.ImageColor3 = lit:Lerp(stormy, cur.deck * 0.8)
            near.Img.ImageColor3 = lit:Lerp(stormy, cur.deck * 0.9)
            far.Img.ImageTransparency = 1 - math.clamp(cur.cloud * 1.4, 0, 1) * 0.75
            near.Img.ImageTransparency = 1 - math.clamp(cur.cloud * 1.2, 0, 1) * 0.95
            deck.Img.ImageColor3 = hex"#7C8696":Lerp(hex"#1C212C", night):Lerp(hex"#C8D2E8", flashA * 0.8)
            deck.Img.ImageTransparency = 1 - cur.deck * 0.97
            fog.Img.ImageColor3 = hex"#D5DCE5":Lerp(hex"#3A4252", night)
            fog.Img.ImageTransparency = 1 - cur.fog * 0.75
            -- Rain and snow
            precip.Rotation = 8 * wind
            off.rf += dt * 260 off.rn += dt * 420 off.sf += dt * 18 off.sn += dt * 30
            scrollY(rainFar, off.rf) scrollY(rainNear, off.rn) scrollY(snowFar, off.sf) scrollY(snowNear, off.sn)
            snowFar.Img.Position += UDim2.fromOffset(math.sin(t * 0.8) * 6, 0)
            snowNear.Img.Position += UDim2.fromOffset(math.sin(t * 0.6 + 1) * 10, 0)
            local rainCol = hex"#D6E4FF":Lerp(hex"#8C9BB8", night)
            rainFar.Img.ImageColor3, rainNear.Img.ImageColor3 = rainCol, rainCol
            rainFar.Img.ImageTransparency = 1 - cur.rain * 0.55
            rainNear.Img.ImageTransparency = 1 - cur.rain * 0.7
            off.hf += dt * 22 off.hn += dt * 38
            scrollY(shardFar, off.hf) scrollY(shardNear, off.hn)
            shardFar.Img.Position += UDim2.fromOffset(math.sin(t * 0.5) * 8, 0)
            shardNear.Img.Position += UDim2.fromOffset(math.sin(t * 0.4 + 2) * 12, 0)
            shardFar.Img.ImageTransparency = 1 - cur.shards * 0.55
            shardNear.Img.ImageTransparency = 1 - cur.shards * (0.8 + 0.15 * math.sin(t * 2))
            snowFar.Img.ImageTransparency = 1 - cur.snow * 0.6
            snowNear.Img.ImageTransparency = 1 - cur.snow * 0.9
            -- Lightning: a double flicker every few seconds that lights up the cloud deck
            if kind.lightning and t > nextFlash then
                nextFlash = t + 3 + math.random() * 6
                flashA = 1
                bolts[boltI].ImageTransparency = 1
                boltI = math.random(1, #bolts)
                bolts[boltI].Position = UDim2.new(0.3 + math.random() * 0.6, 0, 0, -6)
                boltA = 1
                task.delay(0.14, function() flashA = math.max(flashA, 0.75) boltA = math.max(boltA, 0.9) end)
            end
            flashA = math.max(0, flashA - dt * 4.5)
            boltA = math.max(0, boltA - dt * 5)
            bolts[boltI].ImageTransparency = 1 - boltA
            flash.BackgroundTransparency = 1 - flashA * 0.35
            -- Scrim: a soft dark wash behind the text on each side
            local strength = 0.22 + day * (1 - grey) * 0.2
            scrimGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1 - strength), NumberSequenceKeypoint.new(0.45, 1),
                NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1 - strength * 0.85)})
        end
        -- 30 frames a second, and nothing at all while the card can't be seen.
        local conn = Run.RenderStepped:Connect(function(dt)
            if not visible then return end
            acc += dt
            if acc < 1 / 30 then return end
            local d = math.min(acc, 0.2)
            acc = 0
            step(d)
        end)
        step(0)
        function api.SetVisible(v) visible = v and true or false end
        function api.Destroy() conn:Disconnect() root:Destroy() end
        return api
    end
end)()
local SKY_FILES = {"clouds_near", "clouds_far", "overcast", "fog", "rain_near", "rain_far", "snow_near", "snow_far", "stars", "sun", "moon",
    "rainbow", "meteor", "aurora", "eclipse", "bolt1", "bolt2", "bolt3", "nebula", "shards"}
local SKY_VERSION = "1"
-- Textures come from the site once and are kept in VXNQR/lib/sky.
local function skyTextures()
    local out = {}
    pcall(function()
        local dir = "VXNQR/lib/sky"
        for _, p in {"VXNQR", "VXNQR/lib", dir} do if not isfolder(p) then makefolder(p) end end
        local fresh = isfile(dir .. "/version.txt") and readfile(dir .. "/version.txt") == SKY_VERSION
        local site = getgenv and type(getgenv().VXNQRSite) == "string" and getgenv().VXNQRSite or "https://etherealhub.cc"
        for _, n in SKY_FILES do
            local f = dir .. "/" .. n .. ".png"
            if not fresh or not isfile(f) then
                local ok, data = pcall(game.HttpGet, game, site .. "/lib/sky/" .. n .. ".png")
                if ok and type(data) == "string" and data:sub(2, 4) == "PNG" then writefile(f, data) end
            end
            if isfile(f) then out[n] = getcustomasset(f) end
        end
        writefile(dir .. "/version.txt", SKY_VERSION)
    end)
    return out
end

-- Home ------------------------------------------------------------------------------------------
function Hub.home(tab, W)
    local page = canvas(tab)
    local me = Hub.Player
    -- Greeting card on a live sky: the game's own time of day and weather, animated.
    local hi = new("Frame", {Size=UDim2.new(1, 0, 0, 128), BackgroundColor3=R.Panel, LayoutOrder=1, Parent=page}, {corner(18), rim()})
    local front = new("Frame", {Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, ZIndex=2, Parent=hi})
    local WHITE = Color3.new(1, 1, 1)
    local avatar = new("ImageLabel", {Position=UDim2.fromOffset(20, 36), Size=UDim2.fromOffset(56, 56), BackgroundColor3=R.ButtonBg, Parent=front,
        Image=("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(me.UserId)}, {new("UICorner", {CornerRadius=UDim.new(1, 0)})})
    local avatarEdge = new("UIStroke", {Color=WHITE, Transparency=0.7, Parent=avatar})
    local hello = text({Parent=front, Position=UDim2.fromOffset(92, 40), Size=UDim2.new(1, -380, 0, 24), Text="Hi, " .. me.DisplayName, TextSize=20, FontFace=SEMI, TextColor3=WHITE, TextTruncate=Enum.TextTruncate.AtEnd})
    local runs = Hub.read("VXNQR/lib/runs.json") or {}
    local key = Hub.Slug or tostring(game.GameId)
    runs[key] = (tonumber(runs[key]) or 0) + 1
    Hub.write("VXNQR/lib/runs.json", runs)
    local runLine = text({Parent=front, Position=UDim2.fromOffset(92, 66), Size=UDim2.new(1, -380, 0, 18), TextSize=14, TextColor3=Color3.fromRGB(215, 220, 230), TextTruncate=Enum.TextTruncate.AtEnd,
        Text=runs[key] == 1 and "First time in " .. Hub.GameName or ("%s, run %d"):format(Hub.GameName, runs[key])})
    local wName = text({Parent=front, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -22, 0, 18), Size=UDim2.fromOffset(280, 26), TextSize=22, FontFace=SEMI,
        TextColor3=WHITE, TextXAlignment=Enum.TextXAlignment.Right, Text=""})
    local wInfo = text({Parent=front, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -22, 0, 46), Size=UDim2.fromOffset(280, 18), TextSize=13,
        TextColor3=Color3.fromRGB(220, 226, 236), TextXAlignment=Enum.TextXAlignment.Right, Text=""})
    local wTimer = text({Parent=front, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -22, 0, 63), Size=UDim2.fromOffset(280, 14), TextSize=12, FontFace=SEMI,
        TextColor3=Color3.fromRGB(235, 238, 245), TextXAlignment=Enum.TextXAlignment.Right, Text="", Visible=false})
    local links = new("Frame", {AnchorPoint=Vector2.new(1, 1), Position=UDim2.new(1, -22, 1, -16), Size=UDim2.fromOffset(222, 34), BackgroundTransparency=1, Parent=front},
        {new("UIListLayout", {Padding=UDim.new(0, 8), FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder})})
    iconButton(links, "Default", "globe", "Website", {LayoutOrder=1}).Button.MouseButton1Click:Connect(function() Hub.copy("https://etherealhub.cc", "Website link copied") end)
    iconButton(links, "Primary", "discord", "Discord", {LayoutOrder=2}).Button.MouseButton1Click:Connect(function() Hub.copy(Hub.Discord, "Discord invite copied") end)
    -- Two looks: the live sky (Settings > Live weather on Home) or the plain card.
    local sky
    local function plain()
        if sky then sky.SetVisible(false) sky.Root.Visible = false end
        front.Parent = hi
        hi.Size, hi.BackgroundTransparency = UDim2.new(1, 0, 0, 76), 0
        avatar.Position, avatar.Size = UDim2.fromOffset(16, 14), UDim2.fromOffset(48, 48)
        avatarEdge.Color, avatarEdge.Transparency = R.HoverEdge, 0
        hello.Position, hello.Size, hello.TextSize, hello.TextColor3 = UDim2.fromOffset(78, 18), UDim2.new(1, -310, 0, 21), 17, R.Ink
        runLine.Position, runLine.Size, runLine.TextSize, runLine.TextColor3 = UDim2.fromOffset(78, 41), UDim2.new(1, -310, 0, 16), 13, R.Muted
        wName.Visible, wInfo.Visible, wTimer.Visible = false, false, false
        links.AnchorPoint, links.Position = Vector2.new(1, 0.5), UDim2.new(1, -16, 0.5, 0)
    end
    local function live()
        if not sky then
            local tex = skyTextures()
            Hub.elevate()
            if sky or not Library.LiveSkyOn then return end
            sky = WeatherSky(hi, {Height=128, Textures=tex, Elevate=Hub.elevate})
            sky.Root.ZIndex = 1
        end
        sky.Root.Visible = true
        front.Parent = sky.Content
        hi.Size, hi.BackgroundTransparency = UDim2.new(1, 0, 0, 128), 1
        avatar.Position, avatar.Size = UDim2.fromOffset(20, 36), UDim2.fromOffset(56, 56)
        avatarEdge.Color, avatarEdge.Transparency = WHITE, 0.7
        hello.Position, hello.Size, hello.TextSize, hello.TextColor3 = UDim2.fromOffset(92, 40), UDim2.new(1, -380, 0, 24), 20, WHITE
        runLine.Position, runLine.Size, runLine.TextSize, runLine.TextColor3 = UDim2.fromOffset(92, 66), UDim2.new(1, -380, 0, 18), 14, Color3.fromRGB(215, 220, 230)
        wName.Visible, wInfo.Visible, wTimer.Visible = true, true, true
        links.AnchorPoint, links.Position = Vector2.new(1, 1), UDim2.new(1, -22, 1, -16)
    end
    table.insert(Library.LiveSkyHooks, function(on) if on then live() else plain() end end)
    plain()
    task.spawn(safe, function()
        if Library.LiveSkyOn then live() end
        local function clockText(h)
            local hh, mm = math.floor(h) % 24, math.floor((h % 1) * 60)
            return ("%d:%02d %s"):format(hh % 12 == 0 and 12 or hh % 12, mm, hh < 12 and "AM" or "PM")
        end
        -- Weather timer. Fisch rolls a new weather at sunrise and sunset, so the countdown runs to the next one.
        -- Speed is measured from the game clock (nights run faster); a few weathers have a fixed length instead.
        local world = game:GetService("ReplicatedStorage"):FindFirstChild("world")
        local cycleV = world and world:FindFirstChild("cycle")
        local CYCLE_FILE = "VXNQR/lib/sky/cycle.json"
        local bounds = {Day=18, Night=6.5}  -- clock when that phase ends
        pcall(function() for k, v in Http:JSONDecode(readfile(CYCLE_FILE)) do if bounds[k] and type(v) == "number" then bounds[k] = v end end end)
        local rate, lastClock, lastT = {}, nil, nil
        local starts = getgenv and (getgenv().__ethWeatherStarts or {}) or {}
        if getgenv then getgenv().__ethWeatherStarts = starts end
        local seenActive = {}
        local weatherLib
        if cycleV then
            track(cycleV.Changed:Connect(function(v)
                -- learn the exact clock where the last phase ended
                local ended = v == "Day" and "Night" or "Day"
                bounds[ended] = math.floor(game:GetService("Lighting").ClockTime * 100 + 0.5) / 100
                pcall(function() writefile(CYCLE_FILE, Http:JSONEncode(bounds)) end)
            end))
        end
        local function span(sec)
            sec = math.max(0, math.floor(sec))
            if sec >= 3600 then return ("%dh %dm"):format(sec // 3600, sec % 3600 // 60) end
            if sec >= 60 then return ("%dm %02ds"):format(sec // 60, sec % 60) end
            return sec .. "s"
        end
        local function timerText(weather)
            if not cycleV then return "" end
            local now = workspace:GetServerTimeNow()
            if weather and weatherLib then
                local def = weatherLib[weather]
                if type(def) == "table" and tonumber(def.FixedDuration) then
                    local st = starts[weather]
                    if st then return "Ends in " .. span(st + def.FixedDuration - now) end
                    return "Lasts " .. span(def.FixedDuration)
                end
            end
            local phase = cycleV.Value
            local r = rate[phase]
            if not r or r <= 0 then return "" end
            local clock = game:GetService("Lighting").ClockTime
            local h = ((bounds[phase] or 0) - clock) % 24
            return (phase == "Day" and "New weather at sunset in " or "New weather at sunrise in ") .. span(h / r)
        end
        -- Only animates while Home is open, the window is showing and the setting is on.
        while not Library.Unloaded and hi.Parent do
            if cycleV then
                local c, t = game:GetService("Lighting").ClockTime, os.clock()
                if lastClock and t - lastT >= 2 then
                    local d = c - lastClock
                    if d > 0 and d < 2 then  -- skip wraps and jumps
                        local r = d / (t - lastT)
                        local phase = cycleV.Value
                        rate[phase] = rate[phase] and rate[phase] * 0.7 + r * 0.3 or r
                    end
                    lastClock, lastT = c, t
                elseif not lastClock then lastClock, lastT = c, t end
                Hub.elevate()
                pcall(function()
                    local mods = game:GetService("ReplicatedStorage").shared.modules
                    weatherLib = weatherLib or require(mods.library.weathers)
                    local active = {}
                    for _, n in require(mods.SharedWeather).GetAllActive() do active[tostring(n)] = true end
                    -- a weather that turns on while we watch gets a start time; one already running when the menu opened does not
                    for n in active do if seenActive.__scanned and not seenActive[n] then starts[n] = workspace:GetServerTimeNow() end end
                    for n, on in pairs(seenActive) do if n ~= "__scanned" and on and not active[n] then starts[n] = nil end end
                    table.clear(seenActive)
                    for n in active do seenActive[n] = true end
                    seenActive.__scanned = true
                end)
            end
            if sky then
                local shown = Library.LiveSkyOn and tab.Page.Visible and W.Window.Visible ~= false
                sky.SetVisible(shown)
                if shown then
                    local i = sky.Info
                    wName.Text = i.Weather and tostring(i.Weather) or ""
                    wInfo.Text = clockText(tonumber(i.Clock) or 12) .. (i.Season and ("  Â·  " .. tostring(i.Season)) or "")
                    wTimer.Text = timerText(i.Weather and tostring(i.Weather))
                end
            end
            task.wait(0.5)
        end
        if sky then sky.Destroy() end
    end)

    local cols = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=2, Parent=page})
    local sides = {}
    for i = 1, 2 do
        sides[i] = new("Frame", {Position=UDim2.new((i - 1) * 0.5, (i - 1) * 6, 0, 0), Size=UDim2.new(0.5, -6, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Parent=cols}, {list(12)})
    end
    local function box(side, title, order)
        local p = panel(sides[side], order, 8)
        say(p, title, 16, SEMI, R.Ink, 0)
        return p
    end
    local server = box(1, "Server", 1)
    local people, ping, fps, friends, up = fact(server, "Players", 1), fact(server, "Ping", 2), fact(server, "FPS", 3), fact(server, "Friends here", 4), fact(server, "Running for", 5)
    local you = box(2, "You", 1)
    local exec = "Unknown"
    pcall(function() exec = table.concat({identifyexecutor()}, " ") end)
    Hub.Executor = exec
    fact(you, "Executor", 1).Text = exec
    fact(you, "Device", 2).Text = UserInputService.TouchEnabled and not UserInputService.MouseEnabled and "Phone or tablet" or "PC"
    Hub.Version = fact(you, "Last update", 3)
    Hub.Version.Text = "Checking"
    local pins = fact(you, "Favorites", 4)
    local account = W.Info.Account
    if type(account) == "table" then
        if account.Premium ~= nil then fact(you, "Access", 5).Text = account.Premium and "Premium" or "Free" end
        local sec = tonumber(account.SecondsLeft)
        if sec and sec > 0 and sec < 1e8 then fact(you, "Key time left", 6).Text = sec > 172800 and ("%d days"):format(sec // 86400) or ("%dh %dm"):format(sec // 3600, sec % 3600 // 60) end
    end

    local quick = box(1, "Quick actions", 2)
    local grid = new("Frame", {Size=UDim2.new(1, 0, 0, 76), BackgroundTransparency=1, LayoutOrder=1, Parent=quick},
        {new("UIGridLayout", {CellSize=UDim2.new(0.5, -4, 0, 34), CellPadding=UDim2.fromOffset(8, 8), SortOrder=Enum.SortOrder.LayoutOrder})})
    local Teleport = game:GetService("TeleportService")
    local function sure(order, icon, label, fn)
        local b, armed = iconButton(grid, "Default", icon, label, {LayoutOrder=order}), 0
        b.Button.MouseButton1Click:Connect(function()
            if os.clock() - armed < 2 then armed = 0 b.SetText(label) task.spawn(safe, fn) return end
            armed = os.clock()
            b.SetText("Sure?")
            task.delay(2, function() if armed ~= 0 then armed = 0 b.SetText(label) end end)
        end)
    end
    sure(1, "refresh", "Rejoin", function()
        if #Hub.Players:GetPlayers() <= 1 then Teleport:Teleport(game.PlaceId, me) else Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, me) end
    end)
    sure(2, "shuffle", "New server", function()
        local ok, data = pcall(function()
            return Http:JSONDecode(game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"):format(game.PlaceId)))
        end)
        Hub.elevate()
        local open = {}
        for _, s in ok and type(data.data) == "table" and data.data or {} do
            if s.id ~= game.JobId and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 0) then table.insert(open, s.id) end
        end
        if #open == 0 then return Hub.say("Couldn't find another server. Try again in a minute.") end
        Teleport:TeleportToPlaceInstance(game.PlaceId, open[math.random(#open)], me)
    end)
    iconButton(grid, "Default", "copy", "Server ID", {LayoutOrder=3}).Button.MouseButton1Click:Connect(function() Hub.copy(game.JobId, "Server ID copied") end)
    iconButton(grid, "Default", "hash", "Place ID", {LayoutOrder=4}).Button.MouseButton1Click:Connect(function() Hub.copy(tostring(game.PlaceId), "Place ID copied") end)

    -- Hooks for scripts: a box under Quick actions, and a slim bar under the window (Fisch uses both for Premium).
    Hub.HomeLeft = sides[1]
    Hub.HomeUi = {panel = panel, say = say, iconButton = iconButton, R = R}
    function Hub.PromoBar(frame, o)
        local bar = new("Frame", {Name="PromoBar", Position=UDim2.new(0, 0, 1, 8), Size=UDim2.new(1, 0, 0, 62), BackgroundColor3=R.Panel,
            ClipsDescendants=true, ZIndex=5, Parent=frame}, {corner(16), rim()})
        local sky
        if Library.LiveSkyOn then
            pcall(function()
                local tex = skyTextures()
                sky = WeatherSky(bar, {Height=62, Textures=tex, Elevate=Hub.elevate})
                sky.Root.ZIndex = 1
                sky.SetVisible(true)
            end)
        end
        local front = sky and sky.Content or bar
        local ink, soft = sky and WHITE or R.Ink, sky and Color3.fromRGB(215, 220, 230) or R.Muted
        text({Parent=front, Position=UDim2.fromOffset(20, 12), Size=UDim2.new(1, -250, 0, 20), Text=o.Title, TextSize=15, FontFace=SEMI, TextColor3=ink,
            TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=6})
        text({Parent=front, Position=UDim2.fromOffset(20, 33), Size=UDim2.new(1, -250, 0, 17), Text=o.Line, TextSize=13, FontFace=REG, TextColor3=soft,
            TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=6})
        local b = iconButton(front, "Primary", "copy", o.Button, {AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -52, 0.5, 0)})
        b.Button.ZIndex = 6
        b.Button.MouseButton1Click:Connect(o.OnClick)
        local function close() if sky then pcall(sky.Destroy) end if bar.Parent then bar:Destroy() end end
        -- the same close button as the window's title bar
        local x = new("TextButton", {AutoButtonColor=false, Text="", BackgroundTransparency=1, Size=UDim2.fromOffset(36, 32), AnchorPoint=Vector2.new(1, 0.5),
            Position=UDim2.new(1, -8, 0.5, 0), ZIndex=7, Parent=front}, {corner(12)})
        hoverLayer(x, 11)
        drawIcon(x, "X", R.Secondary).Frame.Position = UDim2.fromOffset(10, 8)
        x.MouseButton1Click:Connect(close)
        task.delay(o.Seconds or 60, close)
        return bar
    end

    local games = box(2, "Games we support", 2)
    local tiles = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=1, Parent=games},
        {new("UIGridLayout", {CellSize=UDim2.new(0.25, -6, 0, 78), CellPadding=UDim2.fromOffset(8, 6), SortOrder=Enum.SortOrder.LayoutOrder})})
    for i, g in HUB_GAMES do
        local here = g == Hub.Game
        local t = new("Frame", {BackgroundTransparency=1, LayoutOrder=here and 0 or i, Parent=tiles})
        new("ImageLabel", {AnchorPoint=Vector2.new(0.5, 0), Position=UDim2.new(0.5, 0, 0, 1), Size=UDim2.fromOffset(48, 48), BackgroundColor3=R.ButtonBg, Parent=t,
            Image=("rbxthumb://type=GameIcon&id=%d&w=150&h=150"):format(g.Id)}, {corner(13), stroke(here and R.Accent or R.Line)})
        text({Parent=t, Position=UDim2.fromOffset(0, 55), Size=UDim2.new(1, 0, 0, 15), Text=g.Name, TextSize=11, FontFace=here and SEMI or REG, TextColor3=here and R.Ink or R.Muted,
            TextXAlignment=Enum.TextXAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
    end

    -- Numbers, refreshed once a second while the menu is open
    local frames = 0
    track(game:GetService("RunService").RenderStepped:Connect(function() frames += 1 end))
    local known, tick = {}, 0
    task.spawn(function()
        while not Library.Unloaded do
            local from, at = frames, os.clock()
            task.wait(1)
            local rate = math.floor((frames - from) / math.max(0.1, os.clock() - at) + 0.5)
            if W.Window.Visible ~= false then
                local ms = 0
                pcall(function() ms = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
                if W.Status then W.Status.Text = ("%d fps    %d ms"):format(rate, ms) end
                if tab.Page.Visible then
                    people.Text = ("%d of %d"):format(#Hub.Players:GetPlayers(), Hub.Players.MaxPlayers)
                    ping.Text, fps.Text = ms .. " ms", tostring(rate)
                    local s = math.floor(os.clock() - Hub.Started)
                    up.Text = s >= 3600 and ("%dh %dm"):format(s // 3600, s % 3600 // 60) or ("%dm %ds"):format(s // 60, s % 60)
                    pins.Text = tostring(#Hub.Pins)
                    if tick % 20 == 0 then
                        task.spawn(function()
                            local n = 0
                            for _, p in Hub.Players:GetPlayers() do
                                if p ~= me then
                                    if known[p.UserId] == nil then
                                        local ok, yes = pcall(me.IsFriendsWith, me, p.UserId)
                                        known[p.UserId] = ok and yes or false
                                    end
                                    if known[p.UserId] then n += 1 end
                                end
                            end
                            Hub.elevate()
                            friends.Text = tostring(n)
                        end)
                    end
                    tick += 1
                end
            end
        end
    end)
end

-- What's new: the first time a script runs after an update for its game, show that update once.
-- Remembered per game in VXNQR/lib/seen_<game>.txt (date + title of the last update shown).
function Hub.whatsNew(e)
    if Hub.WhatsNewShown or type(e) ~= "table" or not Library.ScreenGui then return end
    local file = "VXNQR/lib/seen_" .. tostring(Hub.Slug):gsub("[^%w_-]", "") .. ".txt"
    local mark = tostring(e.date) .. "|" .. tostring(e.title)
    local seen
    pcall(function() if isfile(file) then seen = readfile(file) end end)
    if seen == mark then return end
    pcall(function() writefile(file, mark) end)
    Hub.WhatsNewShown = true
    local gui = new("ScreenGui", {Name="ethereal_whatsnew", DisplayOrder=10000, IgnoreGuiInset=true, ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
        Parent=Library.ScreenGui.Parent})
    local shade = new("TextButton", {Size=UDim2.fromScale(1, 1), BackgroundColor3=Color3.new(0, 0, 0), BackgroundTransparency=0.45, Text="", AutoButtonColor=false, Parent=gui})
    local card = new("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5), Size=UDim2.fromOffset(440, 0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=R.Panel, Parent=gui}, {corner(18), rim(), pad(22, 20, 22, 20), list(10)})
    say(card, "What's new in " .. tostring(Hub.GameName or "this script"), 18, SEMI, R.Ink, 1)
    say(card, tostring(e.title or "") .. (e.date and ("  Â·  " .. tostring(e.date)) or ""), 13, REG, R.Muted, 2)
    for i, line in e.items or {} do
        if i > 8 then say(card, "More in the Changelog tab.", 13, REG, R.Muted, 100) break end
        local row = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=2 + i, Parent=card})
        new("Frame", {Position=UDim2.fromOffset(2, 6), Size=UDim2.fromOffset(4, 4), BackgroundColor3=R.Accent, Parent=row}, {corner(2)})
        local l = say(row, tostring(line), 13, REG, R.Secondary)
        l.Position, l.Size = UDim2.fromOffset(16, 0), UDim2.new(1, -16, 0, 0)
    end
    local ok = makeButton(card, "Primary", "Got it", {Size=UDim2.new(1, 0, 0, 40), LayoutOrder=200})
    local function close() if gui.Parent then gui:Destroy() end end
    ok.Activated:Connect(close)
    shade.Activated:Connect(close)
    task.delay(60, close)
end

-- Changelog -------------------------------------------------------------------------------------
-- Comes from etherealhub.cc/api/changelog, which also picks up what gets posted in #updates on Discord.
function Hub.changelog(tab)
    local page = canvas(tab)
    local top = new("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundTransparency=1, LayoutOrder=1, Parent=page})
    local body = flow(page, 12, 2)
    local entries, filter = {}, Hub.Game and "This game" or "Everything"
    local function day(iso)
        local y, m, d = tostring(iso):match("(%d+)-(%d+)-(%d+)")
        if not y then return "" end
        return ("%d %s %s"):format(d, ({"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"})[tonumber(m)] or "", y)
    end
    local function draw()
        clearKids(body)
        local n = 0
        for _, e in entries do
            if filter == "Everything" or e.game == Hub.Slug or e.game == "menu" then
                n += 1
                local card = panel(body, n, 9)
                local head = new("Frame", {Size=UDim2.new(1, 0, 0, 19), BackgroundTransparency=1, LayoutOrder=0, Parent=card})
                text({Parent=head, Size=UDim2.new(1, -100, 1, 0), Text=tostring(e.title), TextSize=15, FontFace=SEMI, TextTruncate=Enum.TextTruncate.AtEnd})
                text({Parent=head, AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0), Size=UDim2.new(0, 100, 1, 0), Text=day(e.date), TextSize=12, TextColor3=R.Muted,
                    TextXAlignment=Enum.TextXAlignment.Right, TextYAlignment=Enum.TextYAlignment.Center})
                for i, line in e.items or {} do
                    local row = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=i, Parent=card})
                    new("Frame", {Position=UDim2.fromOffset(2, 6), Size=UDim2.fromOffset(4, 4), BackgroundColor3=R.Accent, Parent=row}, {corner(2)})
                    local l = say(row, tostring(line), 13, REG, R.Secondary)
                    l.Position, l.Size = UDim2.fromOffset(16, 0), UDim2.new(1, -16, 0, 0)
                end
            end
        end
        if n == 0 then emptyState(body, "scroll", "Nothing here yet", #entries == 0 and "Updates show up here once they're out." or "No updates for this game yet. Switch to Everything to see the rest.", 1) end
    end
    if Hub.Game then segments(top, {"This game", "Everything"}, filter, function(v) filter = v draw() end) end
    local function load()
        local data, err = Hub.call("/api/changelog")
        if data and type(data.entries) == "table" then
            entries = data.entries
            Hub.write("VXNQR/lib/changelog.json", data)
        else
            local old = Hub.read("VXNQR/lib/changelog.json")
            entries = old and type(old.entries) == "table" and old.entries or {}
        end
        local newest
        for _, e in entries do
            if e.game == Hub.Slug then
                newest = e.date
                if data and Hub.Slug then task.delay(2, function() pcall(Hub.whatsNew, e) end) end
                break
            end
        end
        if Hub.Version then Hub.Version.Text = newest and day(newest) or "Not listed" end
        draw()
        if err and #entries == 0 then
            clearKids(body)
            emptyState(body, "scroll", "Couldn't load the updates", err, 1)
        end
    end
    say(body, "Loading", 13, REG, R.Muted)
    task.spawn(safe, load)
end

-- Feedback --------------------------------------------------------------------------------------
Hub.Errors = {}
-- The last few errors show in the Feedback form so a player can include them. Player names are taken out first.
Hub.ErrorQueue, Hub.ErrorSeen = {}, {}
function Hub.ReportError(err)
    local msg = tostring(err):gsub("%s+", " "):sub(1, 400)
    for _, n in {Hub.Player and Hub.Player.Name, Hub.Player and Hub.Player.DisplayName} do
        if n and #n > 2 then msg = msg:gsub(n:gsub("%W", "%%%0"), "<player>") end
    end
    table.insert(Hub.Errors, 1, msg:sub(1, 200)) Hub.Errors[6] = nil
    -- Kept only for the Feedback form. Nothing is sent automatically (owner's call, 2026-12-15).
end
Library.ReportError = function(err) Hub.ReportError(err) end
function Hub.feedback(tab)
    local page = canvas(tab)
    local head = flow(page, 4, 1)
    say(head, "Tell us what's broken", 19, SEMI, R.Ink, 1)
    say(head, "This goes straight to the person who makes the scripts. Nobody else can read it.", 13, REG, R.Muted, 2)
    local form = panel(page, 2, 14)
    local KINDS = {"Bug", "Not working", "Lag", "Idea", "Other"}
    local kind = segments(form, KINDS, "Bug", nil, 1)
    local short = field(form, "In a few words", "Auto quest stops after the second fish", 100, nil, 2)
    local long = field(form, "What happened?", "What were you doing, what did you expect, and what did it do instead?", 1500, 6, 3)
    local who = field(form, "Discord name, if you want an answer", "Optional", 40, nil, 4)
    local foot = new("Frame", {Size=UDim2.new(1, 0, 0, 38), BackgroundTransparency=1, LayoutOrder=5, Parent=form})
    local note = text({Parent=foot, Size=UDim2.new(1, -140, 1, 0), Text="", TextSize=13, TextColor3=R.Muted, TextWrapped=true, TextYAlignment=Enum.TextYAlignment.Center})
    local sendB = makeButton(foot, "Primary", "Send", {Size=UDim2.fromOffset(120, 38), AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0)})

    local also = panel(page, 3, 6)
    say(also, "Sent along with it", 15, SEMI, R.Ink, 0)
    local function info()
        local on = {}
        for idx, t in Library.Toggles do if t.Value == true and type(idx) == "string" and not idx:find("^Addon_") then table.insert(on, idx) end end
        table.sort(on)
        return {
            game=Hub.Slug or tostring(game.GameId), gameName=Hub.GameName, place=tostring(game.PlaceId), placeVersion=game.PlaceVersion, server=game.JobId,
            players=("%d of %d"):format(#Hub.Players:GetPlayers(), Hub.Players.MaxPlayers), executor=Hub.Executor or "Unknown",
            device=UserInputService.TouchEnabled and not UserInputService.MouseEnabled and "Phone or tablet" or "PC",
            uptime=math.floor(os.clock() - Hub.Started), on=table.concat(on, ", "):sub(1, 900), errors=table.concat(Hub.Errors, "\n"):sub(1, 900),
        }
    end
    local shownFacts = {}
    for i, f in {{"Game", "gameName"}, {"Server ID", "server"}, {"Players", "players"}, {"Executor", "executor"}, {"Device", "device"}, {"What's turned on", "on"}, {"Recent errors", "errors"}} do
        shownFacts[f[2]] = fact(also, f[1], i)
    end
    say(also, "Your key and webhook are never sent. While the script runs, staff can see your Roblox name, game, executor and what it's doing.", 12, REG, R.Muted, 20)
    local function refresh()
        local t = info()
        for k, l in shownFacts do l.Text = t[k] ~= "" and tostring(t[k]):gsub("\n", "  ") or "None" end
    end
    tab.OnOpen = refresh
    local busy = false
    sendB.MouseButton1Click:Connect(function()
        if busy then return end
        if #short.Get() < 5 then note.Text = "Write a few words about what's wrong first." short.Box:CaptureFocus() return end
        busy = true
        sendB.Text = "Sending"
        note.Text = ""
        task.spawn(function()
            local ok, data, err = pcall(Hub.call, "/api/feedback", {kind=kind.Value, summary=short.Get(), details=long.Get(), contact=who.Get(), info=info()})
            Hub.elevate()
            busy = false
            sendB.Text = "Send"
            if ok and data then
                short.Box.Text, long.Box.Text = "", ""
                note.Text = "Got it, thanks."
            else
                note.Text = ok and err or "That didn't work. Try again."
            end
        end)
    end)
end

-- Favorites -------------------------------------------------------------------------------------
-- Right-click (or hold on a phone) any switch, slider, list, text box or button to keep it here too.
Hub.PinFile = "VXNQR/lib/favorites_" .. tostring(game.GameId) .. ".json"
Hub.Pins = {}
for _, k in Hub.read(Hub.PinFile) or {} do if type(k) == "string" then table.insert(Hub.Pins, k) end end
Library._controls = {}
function Library._register(e, r, G)
    if G.NoPin or not (e.Type == "Toggle" or e.Type == "Slider" or e.Type == "Dropdown" or e.Type == "Input" or e.Type == "Button") then return end
    local label = e.Info and e.Info.Text or e.Idx
    local key = e.Idx and (e.Type .. ":" .. tostring(e.Idx)) or ("Button:%s/%s/%s"):format(G.TabName or "", G.Name or "", tostring(label))
    table.insert(Library._controls, {Key=key, E=e, Row=r, G=G, Label=label or tostring(e.Idx)})
end
function Hub.favorites(tab, W)
    local page = canvas(tab)
    local function save() Hub.write(Hub.PinFile, Hub.Pins) end
    local mirrors = {}
    local function draw()
        Hub.elevate()
        clearKids(page)
        for _, c in Library._controls do c.E._fav = nil end
        table.clear(mirrors)
        local byKey = {}
        for _, c in Library._controls do byKey[c.Key] = c end
        local found = {}
        for _, k in Hub.Pins do if byKey[k] then table.insert(found, byKey[k]) end end
        if #found == 0 then
            emptyState(page, "star", "No favorites yet", UserInputService.MouseEnabled and "Right-click any switch, slider or button to keep it here." or "Hold your finger on any switch, slider or button to keep it here.", 1)
            return
        end
        say(page, UserInputService.MouseEnabled and "Right-click one again to take it off." or "Hold one again to take it off.", 13, REG, R.Muted, 0)
        local cols = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=1, Parent=page})
        local groups, sides = {}, {}
        for i = 1, 2 do
            sides[i] = new("Frame", {Position=UDim2.new((i - 1) * 0.5, (i - 1) * 6, 0, 0), Size=UDim2.new(0.5, -6, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Parent=cols}, {list(12)})
        end
        -- one box per tab the favorites came from
        local n = 0
        for _, c in found do
            local name = c.G.TabName or Hub.GameName
            local g = groups[name]
            if not g then
                n += 1
                local card = panel(sides[(n - 1) % 2 + 1], n, 11)
                say(card, name, 16, SEMI, R.Ink, 1)
                local box = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Canvas, LayoutOrder=2, Parent=card}, {corner(13), stroke(R.Line), list(0)})
                g = Library._groupbox({Card=card, Box=box, Count=0, NoPin=true}, W.Window, W.openPicker)
                groups[name] = g
            end
            local e, from = c.E, c.E.Info or {}
            local before = #g.Container:GetChildren()
            if e.Type == "Button" then
                g:AddButton({Text=c.Label, DoubleClick=from.DoubleClick, Func=from.Func})
            else
                local ni = table.clone(from)
                ni.Callback, ni.Default = nil, e.Value
                if e.Values then ni.Values = e.Values end
                if e.Min then ni.Min, ni.Max = e.Min, e.Max end
                local m = g["Add" .. e.Type](g, nil, ni)
                local quiet = false
                m:OnChanged(function(v) if not quiet then quiet = true pcall(e.SetValue, e, v) quiet = false end end)
                e._fav = function(v) if not quiet and m.Value ~= v then quiet = true pcall(m.SetValue, m, v) quiet = false end end
            end
            local kids = g.Container:GetChildren()
            for i = #kids, before + 1, -1 do if kids[i]:IsA("Frame") and kids[i]:FindFirstChildOfClass("UIPadding") then table.insert(mirrors, {Key=c.Key, Row=kids[i], Label=c.Label}) break end end
        end
    end
    tab.OnOpen = draw
    local function pin(at)
        if W.Window.Visible == false or W.overlay.Visible then return end
        local active = W.active()
        local page2 = active and active.Page
        if not page2 then return end
        local function inside(f) local a, s = f.AbsolutePosition, f.AbsoluteSize return at.X >= a.X and at.X <= a.X + s.X and at.Y >= a.Y and at.Y <= a.Y + s.Y end
        if not inside(page2) then return end
        for _, c in active == tab and mirrors or Library._controls do
            if c.Row.Parent and c.Row.Visible and c.Row:IsDescendantOf(page2) and inside(c.Row) then
                local had = table.find(Hub.Pins, c.Key)
                if had then table.remove(Hub.Pins, had) else table.insert(Hub.Pins, c.Key) end
                save()
                Hub.say(c.Label .. (had and " is off your favorites" or " is in your favorites"))
                if active == tab then draw() else W.flashRow(c.Row) end
                return
            end
        end
    end
    Hub.PinAt = pin
    track(UserInputService.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
        -- AbsolutePosition leaves out the top bar, GetMouseLocation includes it
        pin(UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset())
    end))
    track(UserInputService.TouchLongPress:Connect(function(points, state)
        if state == Enum.UserInputState.Begin and points[1] then pin(points[1]) end
    end))
end

-- Cloud -----------------------------------------------------------------------------------------
-- Settings and add-ons from other players (etherealhub.cc/cloud).
-- Add-ons are other people's code. They never see the game, files, web requests or the script's own tables:
-- they run in their own environment with only the functions built in makeApi below.
-- A script can hand over more with Library.Cloud.Setup({Export=, Import=, Extend=, Blocked=, Example=}); Fisch does.
local Cloud = {Running={}, Saved={}, Mine={}, Give={}, Allowed={}}
Library.Cloud = Cloud
Cloud.Folder = "VXNQR/addons/" .. (Hub.Slug or "other")
Cloud.Shared = "VXNQR/addons/all" -- files in here show up in every game
Cloud.File = "VXNQR/lib/cloud_" .. (Hub.Slug or "other") .. ".json"

-- Settings nobody else can change and that never leave this PC: money, items, messages, names.
local CLOUD_PRIVATE = {"Trade", "[Hh]ook", "Potion", "MakeRoom", "Price", "FoodStock", "BuildGather", "File", "Sell", "Buy", "Keep", "Reserve", "Mail", "Reroll", "Enhance", "Enchant", "Rebirth", "Purchase", "Spend", "Delete", "Donate", "Coin", "Gold",
    "Theme", "Profile", "Name", "PlayerTarget", "Addon_", "Everything", "Reset", "Confirm"}
-- Switches that start something. Someone else's settings never turn these on; that stays your call.
local CLOUD_STARTS = {"^Auto", "Farm", "Aura", "Hunt", "TP$", "Teleport", "Boss", "Hop", "Fly", "Noclip", "Speed", "Jump", "Steal", "Snipe", "Care", "Kill", "Equip", "Unlock", "Rejoin", "Reload", "Ready"}
-- What farm.pause() may switch off: the things that play for you. Parts of those, and what keeps you alive or connected, stay on.
local CLOUD_FARMS = {"^Auto", "Farm", "Aura$", "^EnemyHunt$", "^AttackAll$"}
local CLOUD_NOT_FARMS = {"Rejoin", "Execute", "Save", "Reload", "Refresh", "Cast$", "Shake$", "Reel$", "Equip", "Bait$", "Select", "Zoom", "Block", "Dodge", "Parry", "Heal", "Health",
    "Eat$", "Revive", "SpawnPoint", "Buso", "Ken$", "Skills", "Codes", "MoveTo", "While", "Friend", "Trade", "Mail", "^Addon_", "ESP"}
local function anyOf(key, patterns) for _, p in patterns do if key:find(p) then return true end end return false end
-- A picked player is about who you play with, so it stays here.
function Cloud.IsPlayer(text)
    for _, p in game:GetService("Players"):GetPlayers() do if text:find(p.Name, 1, true) then return true end end
    return false
end
function Cloud.Blocked(key) return type(key) ~= "string" or anyOf(key, CLOUD_PRIVATE) end

-- The plain way for any script: read and set the menu's own controls.
function Cloud.Give.Export(full)
    local out = {}
    for k, t in Library.Toggles do if type(k) == "string" and not Cloud.Blocked(k) and not anyOf(k, CLOUD_STARTS) and type(t.Value) == "boolean" then out[k] = t.Value end end
    for k, o in Library.Options do
        if type(k) == "string" and not Cloud.Blocked(k) then
            if o.Type == "Slider" then out[k] = o.Value
            elseif o.Type == "Dropdown" then
                if type(o.Value) == "string" then if not Cloud.IsPlayer(o.Value) then out[k] = o.Value end
                elseif type(o.Value) == "table" then
                    local set = {}
                    for name, on in o.Value do if type(name) == "string" and on == true and not Cloud.IsPlayer(name) then set[name] = true end end
                    if full or next(set) then out[k] = set end
                end
            end
        end
    end
    return out
end
function Cloud.Give.Import(config)
    local n = 0
    for k, v in config do
        if type(k) == "string" and not Cloud.Blocked(k) then
            local t, o = Library.Toggles[k], Library.Options[k]
            local before
            if t and type(v) == "boolean" and not anyOf(k, CLOUD_STARTS) then
                before = t.Value
                pcall(t.SetValue, t, v)
                if t.Value ~= before then n += 1 end
            elseif o and ((o.Type == "Slider" and type(v) == "number" and v == v) or (o.Type == "Dropdown" and type(v) == (o.Multi and "table" or "string"))) then
                before = Hub.shown(o.Value)
                pcall(o.SetValue, o, v)
                if Hub.shown(o.Value) ~= before then n += 1 end
            end
            Hub.elevate()
        end
    end
    return n
end
function Cloud.Setup(give) for k, v in give do Cloud.Give[k] = v end if give.Blocked then Cloud.Blocked = give.Blocked end end
function Cloud.Emit(event, ...)
    for _, run in Cloud.Running do for _, fn in run.Events[event] or {} do run.Guard(fn, ...) end end
end
-- What an add-on does, read from its code, so the player knows before it runs.
-- {pattern, words, risky}: risky ones (selling, spending) only work after the player said yes to this exact code.
Cloud.USES = {
    {"farm%s*%.%s*pause", "Pause your farms"}, {"settings%s*%.%s*set", "Change your script settings"},
    {"store%s*%.%s*set", "Save its own notes on this PC"},
}
function Cloud.Uses(source)
    local out, risky = {}, {}
    if type(source) ~= "string" then return out, risky end
    local list = table.clone(Cloud.USES)
    for _, u in Cloud.Give.Uses or {} do table.insert(list, u) end
    for _, u in list do
        if source:find(u[1]) and not table.find(out, u[2]) then
            table.insert(out, u[2])
            if u[3] then table.insert(risky, u[2]) end
        end
    end
    return out, risky
end
-- A short fingerprint of the code: an edited add-on has to be allowed again.
function Cloud.Print(source)
    local h = 5381
    for i = 1, #source do h = (h * 33 + source:byte(i)) % 4294967296 end
    return ("%08x%d"):format(h, #source)
end
function Cloud.Approved(id, source) return Cloud.Allowed[id] == Cloud.Print(source) end

do -- saved on this PC: your add-ons, and the secret that lets you delete your own uploads
    local t, shared = Hub.read(Cloud.File), Hub.read("VXNQR/lib/cloud.json")
    if t and type(t.Addons) == "table" then Cloud.Saved = t.Addons end
    if t and type(t.Allowed) == "table" then Cloud.Allowed = t.Allowed end
    if shared then
        if type(shared.Owner) == "string" and #shared.Owner >= 32 then Cloud.Owner = shared.Owner end
        if type(shared.Mine) == "table" then Cloud.Mine = shared.Mine end
        if type(shared.Nick) == "string" then Cloud.Nick = shared.Nick end
    end
end
function Cloud.Save()
    Hub.write(Cloud.File, {Addons=Cloud.Saved, Allowed=Cloud.Allowed})
    Hub.write("VXNQR/lib/cloud.json", {Owner=Cloud.Owner, Mine=Cloud.Mine, Nick=Cloud.Nick})
end
if not Cloud.Owner then
    Cloud.Owner = (Http:GenerateGUID(false) .. Http:GenerateGUID(false)):gsub("%-", "")
    Cloud.Save()
end

function Cloud.Stop(id, quiet)
    local run = Cloud.Running[id]
    if not run then return end
    run.Alive = false
    Cloud.Running[id] = nil
    if run.Resume and not Library.Unloaded then run.Resume() end -- an add-on never leaves your farms off
    for _, idx in run.Controls do Library.Options[idx] = nil Library.Toggles[idx] = nil end
    if run.Box then pcall(run.Box.Destroy) end
    if not quiet then Hub.say(run.Name .. " stopped") end
    if Cloud.Changed then Cloud.Changed() end
end
Library:OnUnload(function() for id in table.clone(Cloud.Running) do Cloud.Stop(id, true) end end)

local function makeApi(run)
    -- Once an add-on is stopped, its threads are parked here instead of being allowed to carry on.
    local function live()
        if not run.Alive or Library.Unloaded then coroutine.yield() while true do task.wait(60) end end
    end
    local function guard(fn, ...)
        local args = table.pack(...)
        task.spawn(function()
            if not run.Alive then return end
            local ok, err = pcall(fn, table.unpack(args, 1, args.n))
            Hub.elevate()
            if not ok and run.Alive then
                run.Error = tostring(err):gsub("^add%-on:", "line ")
                Hub.say(run.Name .. " had a problem: " .. run.Error:sub(1, 160))
                Cloud.Stop(run.Id, true)
            end
        end)
    end
    run.Guard = guard
    local function str(v, what) if type(v) ~= "string" then error(what .. " needs to be text", 3) end return v:sub(1, 200) end
    local function fnc(v, what) if type(v) ~= "function" then error(what .. " needs a function", 3) end return v end
    local function api(fn) return function(...) live() return fn(...) end end
    local function control(key)
        if type(key) ~= "string" or Cloud.Blocked(key) then return nil end
        return Library.Toggles[key] or Library.Options[key]
    end
    local env = {}
    env.math, env.table, env.string = table.freeze(table.clone(math)), table.freeze(table.clone(table)), table.freeze(table.clone(string))
    env.os = table.freeze({time=os.time, clock=os.clock, date=os.date})
    env.tostring, env.tonumber, env.type, env.pairs, env.ipairs, env.next = tostring, tonumber, type, pairs, ipairs, next
    env.select, env.error, env.assert, env.unpack = select, error, assert, table.unpack
    env.pcall = function(f, ...) live() return pcall(f, ...) end
    env._VERSION = "ethereal add-ons 1"

    env.wait = function(s) live() local t = task.wait(math.max(0.03, tonumber(s) or 0.03)) live() return t end
    env.notify = api(function(msg)
        if os.clock() - (run.Said or 0) < 0.5 then return end
        run.Said = os.clock()
        Hub.say(run.Name .. ": " .. tostring(msg):sub(1, 200))
    end)
    env.print = env.notify
    env.every = api(function(seconds, fn)
        fnc(fn, "every")
        local gap = math.max(0.1, tonumber(seconds) or 1)
        guard(function() while run.Alive do fn() task.wait(gap) end end)
    end)
    env.on = api(function(event, fn)
        event = str(event, "on")
        if not run.Events[event] then
            local names = {}
            for k in run.Events do table.insert(names, k) end
            error("There is no event called " .. event .. (#names > 0 and ". Use " .. table.concat(names, " or ") .. "." or " in this game."), 2)
        end
        table.insert(run.Events[event], fnc(fn, "on"))
    end)
    env.stop = api(function() Cloud.Stop(run.Id) live() end)
    env.after = api(function(seconds, fn)
        fnc(fn, "after")
        local gap = math.max(0.03, tonumber(seconds) or 1)
        guard(function() task.wait(gap) if run.Alive then fn() end end)
    end)
    -- Its own small notebook on this PC (text, numbers, true/false), kept between runs.
    local storeFile = "VXNQR/addons/data/" .. tostring(run.Id):gsub("[^%w%-_]", "") .. ".json"
    local notes = Hub.read(storeFile) or {}
    env.store = table.freeze({
        get=api(function(key) return notes[str(key, "store.get")] end),
        set=api(function(key, v)
            key = str(key, "store.set")
            local t = type(v)
            if v ~= nil and t ~= "string" and t ~= "number" and t ~= "boolean" then error("store.set keeps text, numbers or true/false", 2) end
            if t == "string" then v = v:sub(1, 500) end
            local n = 0 for _ in notes do n += 1 end
            if notes[key] == nil and v ~= nil and n >= 50 then error("store can keep 50 things at most", 2) end
            notes[key] = v
            pcall(function() if makefolder and not isfolder("VXNQR/addons/data") then makefolder("VXNQR/addons/data") end end)
            Hub.write(storeFile, notes)
        end),
        clear=api(function() notes = {} Hub.write(storeFile, notes) end),
    })
    env.settings = table.freeze({
        get=api(function(key) local c = control(key) if c and type(c.Value) ~= "table" then return c.Value end end),
        set=api(function(key, v)
            local c = control(key)
            if not c or type(v) ~= type(c.Value) or type(v) == "table" or (type(v) == "number" and v ~= v) then return false end
            c:SetValue(v)
            Hub.elevate()
            return c.Value == v
        end),
        list=api(function()
            local out = {}
            for _, from in {Library.Toggles, Library.Options} do for k, c in from do if control(k) and (c.Type == "Toggle" or c.Type == "Slider" or c.Type == "Dropdown") then table.insert(out, k) end end end
            table.sort(out)
            return out
        end),
    })
    -- Pausing what you have on, and putting exactly that back. It can't start anything you didn't start yourself.
    local function farms()
        local out = {}
        for k, t in Library.Toggles do if type(k) == "string" and t.Value == true and anyOf(k, CLOUD_FARMS) and not anyOf(k, CLOUD_NOT_FARMS) then table.insert(out, k) end end
        table.sort(out)
        return out
    end
    local paused = {}
    run.Resume = function()
        local n = 0
        for _, k in paused do
            local t = Library.Toggles[k]
            if t and not t.Value then pcall(t.SetValue, t, true) Hub.elevate() n += 1 end
        end
        paused = {}
        return n
    end
    env.farm = table.freeze({
        running=api(function() return farms() end),
        pause=api(function()
            local on = farms()
            for _, k in on do
                if not table.find(paused, k) then table.insert(paused, k) end
                local t = Library.Toggles[k]
                if t.Value then pcall(t.SetValue, t, false) Hub.elevate() end
            end
            return #on
        end),
        resume=api(function() return run.Resume() end),
    })
    env.game_name = Hub.GameName or "this game"
    -- Controls the add-on adds to its own box on the Add-ons page
    local function add(kind, info, fn)
        if #run.Controls >= 20 then error("An add-on can have 20 controls at most", 3) end
        if not run.Box then run.Box = Cloud.Box(run.Name) end
        Hub.elevate()
        local g = run.Box.Group
        if kind == "Button" then g:AddButton({Text=info.Text, Func=function() guard(fn) end}) table.insert(run.Controls, "") return end
        if kind == "Label" then table.insert(run.Controls, "") return g:AddLabel(info.Text, true) end
        local idx = "Addon_" .. run.Id .. "_" .. (#run.Controls + 1)
        table.insert(run.Controls, idx)
        local c = g["Add" .. kind](g, idx, info)
        c:OnChanged(function() if fn and run.Alive then guard(fn, c.Value) end end)
        return c
    end
    env.menu = table.freeze({
        toggle=api(function(label, default, fn)
            local c = add("Toggle", {Text=str(label, "menu.toggle"), Default=default == true}, fn and fnc(fn, "menu.toggle"))
            return api(function() return c.Value end)
        end),
        slider=api(function(label, min, max, default, fn)
            local lo, hi = tonumber(min) or 0, tonumber(max) or 100
            if hi <= lo then error("menu.slider: the biggest value has to be above the smallest", 2) end
            local c = add("Slider", {Text=str(label, "menu.slider"), Min=lo, Max=hi, Default=math.clamp(tonumber(default) or lo, lo, hi), Rounding=0}, fn and fnc(fn, "menu.slider"))
            return api(function() return c.Value end)
        end),
        button=api(function(label, fn) add("Button", {Text=str(label, "menu.button")}, fnc(fn, "menu.button")) end),
        dropdown=api(function(label, values, default, fn)
            if type(values) ~= "table" or #values == 0 then error("menu.dropdown needs a list of choices", 2) end
            local list = {}
            for i, v in values do if i > 400 then break end table.insert(list, tostring(v):sub(1, 60)) end
            local c = add("Dropdown", {Text=str(label, "menu.dropdown"), Values=list, Default=table.find(list, tostring(default)) and tostring(default) or list[1]}, fn and fnc(fn, "menu.dropdown"))
            return api(function() return c.Value end)
        end),
        label=api(function(label)
            local c = add("Label", {Text=str(label, "menu.label"):gsub("<", "&lt;")})
            return api(function(v) c:SetText((tostring(v):sub(1, 300):gsub("<", "&lt;"))) end)
        end),
    })
    -- What only this game's script can offer
    -- Selling and spending: only for code the player allowed after seeing what it does.
    -- `what` is one of the risky lines from Cloud.Uses; it must have been on the warning the player accepted.
    local function risky(what)
        if not (run.Allowed and table.find(run.Risky or {}, what)) then
            error("This add-on wasn't allowed to: " .. what .. ". Its code has to use it by name so you're warned first.", 3)
        end
    end
    if Cloud.Give.Extend then for k, v in Cloud.Give.Extend(api, str, run, risky) do env[k] = type(v) == "table" and table.freeze(v) or v end end
    return env
end

function Cloud.Run(id, name, source)
    Cloud.Stop(id, true)
    if type(source) ~= "string" or #source > 30000 then return false, "That add-on is too big" end
    if source:find("^[^%g%s]") then return false, "That isn't readable Lua code" end -- compiled code could skip the rules above
    local fn, err = loadstring(source, "=add-on")
    if not fn then return false, "The code has a mistake: " .. tostring(err):gsub("^add%-on:", "line ") end
    local run = {Id=id, Name=name, Alive=true, Controls={}, Events={}, Allowed=Cloud.Approved(id, source)}
    run.Risky = select(2, Cloud.Uses(source))
    if not run.Allowed then return false, "Allow it first: open it on the Cloud page and press Start", true end
    for _, e in Cloud.Give.Events or {} do run.Events[e] = {} end
    setfenv(fn, makeApi(run))
    Cloud.Running[id] = run
    run.Guard(fn)
    if Cloud.Changed then Cloud.Changed() end
    return true
end
function Cloud.Files()
    local out = {}
    pcall(function()
        if not isfolder("VXNQR/addons") then makefolder("VXNQR/addons") end
        if not isfolder(Cloud.Folder) then makefolder(Cloud.Folder) end
        if not isfolder(Cloud.Shared) then makefolder(Cloud.Shared) end
        for folder, before in {[Cloud.Folder]="", [Cloud.Shared]="all/"} do
            for _, path in listfiles(folder) do
                local name = path:match("([^/\\]+)%.lua$")
                if name then table.insert(out, before .. name) end
            end
        end
    end)
    table.sort(out)
    return out
end
function Cloud.Source(file) local ok, s = pcall(readfile, (file:find("^all/") and "VXNQR/addons/" or Cloud.Folder .. "/") .. file .. ".lua") return ok and s or nil end
Cloud.Example = [[-- Shows how long you've been playing.
local line = menu.label("Starting")
local minutes = 0

every(60, function()
    line("Playing for " .. minutes .. " minutes")
    minutes = minutes + 1
end)
]]
-- Uses one from the list. Returns what to tell the player.
function Cloud.Use(id)
    local full, err = Hub.call("/api/cloud/" .. id .. "?use=1")
    if not full then return false, err end
    if full.kind == "config" then
        local ok, config = pcall(function() return Http:JSONDecode(full.body) end)
        if not ok or type(config) ~= "table" then return false, "Those settings are broken" end
        Cloud.Undo = Cloud.Give.Export(true)
        local n = Cloud.Give.Import(config)
        if Cloud.Changed then Cloud.Changed() end
        return true, n == 1 and "Changed 1 setting" or ("Changed %d settings"):format(n)
    end
    local old = Cloud.Saved[full.id]
    Cloud.Saved[full.id] = {Name=full.name, Author=full.author, About=full.about, Source=full.body, Start=old and old.Start or false}
    Cloud.Save()
    return true, full.name .. " saved", full -- the menu asks before it runs (Hub.cloud start)
end

function Hub.cloud(tab, W)
    local page = canvas(tab, 14)
    local dialog = W.Window._dialog
    local view, query, token = "Settings", "", 0

    -- Add-ons that add their own controls get a page of their own, shown only while there is something on it
    local extra = W.Window:AddTab("Add-ons", "code")
    extra.Hub = true
    extra.Button.Visible = false
    Cloud.Box = function(name)
        local g = extra:AddGroupbox({Name=name, Side=#extra.Groupboxes % 2 == 0 and "Left" or "Right"})
        local raw = extra.Groupboxes[#extra.Groupboxes]
        raw.NoPin = true
        extra.Button.Visible = true
        W.Window.FitTabs()
        return {Group=g, Destroy=function()
            local at = table.find(extra.Groupboxes, raw)
            if at then table.remove(extra.Groupboxes, at) end
            raw.Card:Destroy()
            if #extra.Groupboxes == 0 then
                extra.Button.Visible = false
                if W.active() == extra then W.selectTab(tab) end
                W.Window.FitTabs()
            end
        end}
    end

    -- Top row: search, upload. Below it: what to show.
    local top = new("Frame", {Size=UDim2.new(1, 0, 0, 38), BackgroundTransparency=1, LayoutOrder=1, Parent=page})
    local box, searchBox = W.searchField(top, "Search by name or player")
    searchBox.Size = UDim2.new(1, -126, 0, 38)
    local up = iconButton(top, "Primary", "upload", "Upload", {Size=UDim2.fromOffset(116, 38), AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0)})
    local bar = new("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundTransparency=1, LayoutOrder=2, Parent=page})
    local hint = text({Parent=bar, AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0), Size=UDim2.new(1, -290, 1, 0), Text="", TextSize=13, TextColor3=R.Muted,
        TextXAlignment=Enum.TextXAlignment.Right, TextYAlignment=Enum.TextYAlignment.Center, TextTruncate=Enum.TextTruncate.AtEnd})
    local body = flow(page, 12, 3)
    local function grid()
        return new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=1, Parent=body},
            {new("UIGridLayout", {CellSize=UDim2.new(0.5, -6, 0, 134), CellPadding=UDim2.fromOffset(12, 12), SortOrder=Enum.SortOrder.LayoutOrder})})
    end
    local function card(parent, order, icon, kind, right, name, about, by)
        local c = new("TextButton", {AutoButtonColor=false, Text="", BackgroundColor3=R.Panel, LayoutOrder=order, Parent=parent}, {corner(16)})
        local edge = stroke(R.Line) edge.Parent = c
        local ic = drawIcon(c, icon, R.Muted, 1.45, 0.8)
        ic.Frame.Position = UDim2.fromOffset(16, 16)
        text({Parent=c, Position=UDim2.fromOffset(36, 14), Size=UDim2.new(0.5, -36, 0, 16), Text=kind, TextSize=12, FontFace=SEMI, TextColor3=R.Muted})
        text({Parent=c, AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -16, 0, 14), Size=UDim2.new(0.5, -16, 0, 16), Text=right, TextSize=12, TextColor3=R.Muted,
            TextXAlignment=Enum.TextXAlignment.Right})
        text({Parent=c, Position=UDim2.fromOffset(16, 38), Size=UDim2.new(1, -32, 0, 20), Text=name, TextSize=16, FontFace=SEMI, TextTruncate=Enum.TextTruncate.AtEnd})
        text({Parent=c, Position=UDim2.fromOffset(16, 61), Size=UDim2.new(1, -32, 0, 34), Text=about, TextSize=13, TextColor3=R.Muted, TextWrapped=true, TextTruncate=Enum.TextTruncate.AtEnd})
        text({Parent=c, Position=UDim2.new(0, 16, 1, -29), Size=UDim2.new(1, -50, 0, 16), Text=by, TextSize=12, FontFace=SEMI, TextColor3=R.Secondary, TextTruncate=Enum.TextTruncate.AtEnd})
        local ch = drawIcon(c, "Chevron", R.Muted, 1.45, 0.9)
        ch.Frame.AnchorPoint, ch.Frame.Position, ch.Frame.Rotation = Vector2.new(1, 1), UDim2.new(1, -14, 1, -13), -90
        c.MouseEnter:Connect(function() tween(c, 110, {BackgroundColor3=R.RowHover}) tween(edge, 110, {Color=R.HoverEdge}) ch.Tween(R.Ink, 110) end)
        c.MouseLeave:Connect(function() tween(c, 140, {BackgroundColor3=R.Panel}) tween(edge, 140, {Color=R.Line}) ch.Tween(R.Muted, 140) end)
        return c
    end
    local show

    -- Pop-ups ------------------------------------------------------------------------------------
    local function openUpload(first)
        local d = dialog.Body
        local done
        local function finished(title, line)
            clearKids(d)
            local mid = new("Frame", {Size=UDim2.new(1, 0, 1, -52), BackgroundTransparency=1, Parent=d},
                {new("UIListLayout", {Padding=UDim.new(0, 8), HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder})})
            bubble(mid, "Check", 52).LayoutOrder = 1
            say(mid, title, 17, SEMI, R.Ink, 2).TextXAlignment = Enum.TextXAlignment.Center
            say(mid, line, 13, REG, R.Muted, 3).TextXAlignment = Enum.TextXAlignment.Center
            makeButton(d, "Default", "Close", {Size=UDim2.new(1, 0, 0, 40), AnchorPoint=Vector2.new(0, 1), Position=UDim2.fromScale(0, 1)}).MouseButton1Click:Connect(dialog.Close)
        end
        local function form(kind)
            clearKids(d)
            local isConfig = kind == "config"
            local scroll = new("ScrollingFrame", {Size=UDim2.new(1, 0, 1, -54), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=R.Line,
                CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y, Parent=d}, {list(14), pad(1, 1, 10, 4)})
            local chosen
            if not isConfig then
                local make = new("Frame", {Size=UDim2.new(1, 0, 0, 38), BackgroundTransparency=1, LayoutOrder=-1, Parent=scroll},
                    {new("UIListLayout", {Padding=UDim.new(0, 8), FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder})})
                iconButton(make, "Primary", "wand-sparkles", "AI Create", {LayoutOrder=1}).Button.MouseButton1Click:Connect(function() Cloud.OpenCreate(true) end)
                iconButton(make, "Default", "code", "Write one here", {LayoutOrder=2}).Button.MouseButton1Click:Connect(function() Cloud.OpenCreate(false) end)
                local part = flow(scroll, 6, 0)
                say(part, "Your file", 13, SEMI, R.Secondary, 0)
                local rows = {}
                local function listFiles()
                    for _, r in rows do r.Row:Destroy() end
                    table.clear(rows)
                    local files = Cloud.Files()
                    for i, f in files do
                        local r = new("TextButton", {AutoButtonColor=false, Text="", Size=UDim2.new(1, 0, 0, 40), BackgroundColor3=R.Canvas, LayoutOrder=i, Parent=part}, {corner(11)})
                        local s = stroke(R.Line) s.Parent = r
                        drawIcon(r, "code", R.Muted).Frame.Position = UDim2.fromOffset(12, 12)
                        text({Parent=r, Position=UDim2.fromOffset(38, 0), Size=UDim2.new(1, -76, 1, 0), Text=f .. ".lua", TextSize=13, FontFace=SEMI, TextYAlignment=Enum.TextYAlignment.Center})
                        local tick = drawIcon(r, "Check", R.Ink, 1.7)
                        tick.Frame.AnchorPoint, tick.Frame.Position, tick.Frame.Visible = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0), false
                        local row = {Row=r, File=f, Paint=function(on) tween(s, 100, {Color=on and R.Accent or R.Line}) tick.Frame.Visible = on end}
                        table.insert(rows, row)
                        r.MouseButton1Click:Connect(function() chosen = f for _, o in rows do o.Paint(o == row) end end)
                    end
                    if #files == 1 then chosen = files[1] rows[1].Paint(true) end
                    for _, row in rows do if Cloud.Preselect and row.File == Cloud.Preselect then chosen = row.File row.Paint(true) else if row.File and #files > 1 then row.Paint(false) end end end
                    if #files == 0 then
                        local f = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Canvas, Parent=part}, {corner(11), stroke(R.Line), pad(14, 12), list(10)})
                        say(f, "Nothing in " .. Cloud.Folder .. " yet. Start from an example, change it, then come back here.", 13, REG, R.Muted, 1)
                        iconButton(f, "Default", "code", "Make an example", {LayoutOrder=2}).Button.MouseButton1Click:Connect(function()
                            pcall(writefile, Cloud.Folder .. "/example.lua", Cloud.Give.Example or Cloud.Example)
                            listFiles()
                        end)
                        table.insert(rows, {Row=f, Paint=function() end})
                    end
                end
                listFiles()
            end
            local name = field(scroll, "Name", isConfig and "Fast coins" or "Go home when full", 40, nil, 1)
            if not isConfig and Cloud.Draft and Cloud.Preselect then name.Box.Text = Cloud.Draft.Name or "" end
            local about = field(scroll, "What is it for?", isConfig and "Good for a new account with a starter rod" or "What it does and how to use it", 280, 3, 2)
            local nick = field(scroll, "Your nickname", "Anonymous", 24, nil, 3)
            nick.Box.Text = Cloud.Nick or ""
            local fine
            if isConfig then
                local n = 0
                for _ in Cloud.Give.Export() do n += 1 end
                fine = ("Shares %d settings. Trades, webhook, names and anything that sells or spends stay out, and nobody's farm gets switched on by it."):format(n)
            else
                fine = "We read every add-on before other people can use it, so it won't show up right away. Files in VXNQR/addons/all go up for every game. All functions are listed at etherealhub.cc/cloud."
            end
            say(scroll, fine, 12, REG, R.Muted, 4)
            local foot = new("Frame", {AnchorPoint=Vector2.new(0, 1), Position=UDim2.fromScale(0, 1), Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1, Parent=d})
            if not first then
                makeButton(foot, "Quiet", "Back", {Size=UDim2.fromOffset(64, 40)}).MouseButton1Click:Connect(function() done() end)
            end
            local note = text({Parent=foot, Position=UDim2.fromOffset(first and 0 or 72, 0), Size=UDim2.new(1, first and -132 or -204, 1, 0), Text="", TextSize=12, TextColor3=R.Muted, TextWrapped=true,
                TextYAlignment=Enum.TextYAlignment.Center})
            local go = makeButton(foot, "Primary", isConfig and "Upload" or "Send it in", {Size=UDim2.fromOffset(122, 40), AnchorPoint=Vector2.new(1, 0), Position=UDim2.fromScale(1, 0)})
            local busy = false
            go.MouseButton1Click:Connect(function()
                if busy then return end
                if #name.Get() < 3 then note.Text = "Give it a name first." name.Box:CaptureFocus() return end
                if not isConfig and not chosen then note.Text = "Pick a file first." return end
                local source = isConfig and Http:JSONEncode(Cloud.Give.Export()) or Cloud.Source(chosen)
                if not source then note.Text = "Couldn't read that file." return end
                busy = true
                go.Text, note.Text = "Sending", ""
                task.spawn(function()
                    Cloud.Nick = nick.Get()
                    local res, err = Hub.call("/api/cloud", {kind=kind, game=not isConfig and chosen:find("^all/") and "all" or Hub.Slug, name=name.Get(), author=nick.Get(), about=about.Get(), body=source, owner=Cloud.Owner})
                    busy = false
                    if not go.Parent then return end
                    go.Text = isConfig and "Upload" or "Send it in"
                    if not res then note.Text = err return end
                    Cloud.Mine[res.id] = true
                    Cloud.Save()
                    finished(isConfig and "It's up" or "Sent", isConfig and "Anyone in " .. Hub.GameName .. " can use it now." or "It shows up for everyone once we've read it.")
                    if isConfig and view == "Settings" then show() end
                end)
            end)
        end
        done = function()
            clearKids(d)
            say(d, "What do you want to share?", 13, REG, R.Muted)
            for i, o in {{"config", "sliders", "My settings", "How you've set up the script right now. Goes up right away."},
                {"addon", "code", "An add-on", "A small Lua script you made. We check it first."}} do
                local c = new("TextButton", {AutoButtonColor=false, Text="", Position=UDim2.new((i - 1) * 0.5, (i - 1) * 6, 0, 30), Size=UDim2.new(0.5, -6, 0, 172), BackgroundColor3=R.Panel, Parent=d}, {corner(16)})
                local edge = stroke(R.Line) edge.Parent = c
                bubble(c, o[2], 42).Position = UDim2.fromOffset(16, 16)
                text({Parent=c, Position=UDim2.fromOffset(16, 72), Size=UDim2.new(1, -32, 0, 20), Text=o[3], TextSize=16, FontFace=SEMI})
                text({Parent=c, Position=UDim2.fromOffset(16, 96), Size=UDim2.new(1, -32, 0, 60), Text=o[4], TextSize=13, TextColor3=R.Muted, TextWrapped=true})
                c.MouseEnter:Connect(function() tween(c, 110, {BackgroundColor3=R.RowHover}) tween(edge, 110, {Color=R.Accent}) end)
                c.MouseLeave:Connect(function() tween(c, 140, {BackgroundColor3=R.Panel}) tween(edge, 140, {Color=R.Line}) end)
                c.MouseButton1Click:Connect(function() form(o[1]) dialog.Open(o[1] == "config" and "Share my settings" or "Share an add-on", o[1] == "config" and 436 or 540) end)
            end
            dialog.Open("Upload", 300)
        end
        if first then form(first) dialog.Open(first == "config" and "Share my settings" or "Share an add-on", first == "config" and 436 or 540) else done() end
    end
    Cloud.OpenUpload = openUpload
    up.Button.MouseButton1Click:Connect(function() if Hub.Slug then openUpload() else Hub.say("The Cloud isn't open for this game yet") end end)

    -- One item, opened. mine = {Id, File?} for things already on this PC
    -- Before an add-on runs for the first time (or after its code changed): what it does, and a clear warning
    -- when it can sell or spend. Nothing runs until the player presses Allow.
    local WARN = Color3.fromRGB(255, 120, 120)
    local function ask(id, name, source, done)
        local uses, risky = Cloud.Uses(source)
        local d = dialog.Body
        clearKids(d)
        local scroll = new("ScrollingFrame", {Size=UDim2.new(1, 0, 1, -54), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=R.Line,
            CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y, Parent=d}, {list(10), pad(1, 1, 10, 4)})
        say(scroll, "This add-on is someone's code. Before it runs, here is everything it can do:", 14, REG, R.Ink, 1)
        if #uses == 0 then say(scroll, "Nothing beyond showing text, buttons and notifications.", 13, REG, R.Muted, 2) end
        for i, u in uses do
            local bad = table.find(risky, u) ~= nil
            say(scroll, (bad and "!  " or "-  ") .. u, 13, bad and SEMI or REG, bad and WARN or R.Secondary, 2 + i)
        end
        if #risky > 0 then
            say(scroll, "Warning: it can sell or spend your things (coins, fish, items). That can't be undone. Only allow it if you trust who made it and read what it does.", 13, SEMI, WARN, 90)
        end
        say(scroll, "It can never see your files, your key, other players or the internet. If its code changes, you'll be asked again.", 12, REG, R.Muted, 91)
        local foot = new("Frame", {AnchorPoint=Vector2.new(0, 1), Position=UDim2.fromScale(0, 1), Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1, Parent=d},
            {new("UIListLayout", {Padding=UDim.new(0, 8), FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder})})
        local no = makeButton(foot, "Default", "Cancel", {Size=UDim2.fromOffset(96, 40), LayoutOrder=1})
        no.MouseButton1Click:Connect(function() dialog.Close() end)
        local yes = makeButton(foot, "Primary", #risky > 0 and "I understand, allow it" or "Allow and start", {Size=UDim2.fromOffset(#risky > 0 and 190 or 150, 40), LayoutOrder=2})
        yes.MouseButton1Click:Connect(function()
            Cloud.Allowed[id] = Cloud.Print(source)
            Cloud.Save()
            local ok, err = Cloud.Run(id, name, source)
            Hub.elevate()
            dialog.Close()
            Hub.say(ok and name .. " is running" or err)
            if done then safe(done, ok) end
        end)
        dialog.Open("Allow " .. name .. "?", 200 + #uses * 22 + (#risky > 0 and 60 or 0))
    end
    Cloud.Ask = ask
    -- Runs it, or asks first when it hasn't been allowed yet.
    local function start(id, name, source, done)
        if type(source) == "string" and not Cloud.Approved(id, source) then return ask(id, name, source, done) end
        local ok, err = Cloud.Run(id, name, source)
        Hub.say(ok and name .. " is running" or err)
        if done then safe(done, ok) end
    end

    -- Make an add-on right here: describe it for AI Create or type it, test it, then publish it.
    -- The draft stays while the menu is open, so testing (which shows the Allow screen) doesn't lose it.
    local function fileName(n) return (tostring(n):lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")):sub(1, 40) end
    function Cloud.OpenCreate(withAi)
        local draft = Cloud.Draft or {Name="", Ask="", Code=""}
        Cloud.Draft = draft
        local d = dialog.Body
        clearKids(d)
        local scroll = new("ScrollingFrame", {Size=UDim2.new(1, 0, 1, -54), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=R.Line,
            CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y, Parent=d}, {list(12), pad(1, 1, 10, 4)})
        local askBox = field(scroll, "Describe what you want", "Sell my fish when my bag is worth over 10,000 coins, then go back to fishing", 600, 3, 1)
        askBox.Box.Text = draft.Ask
        local aiRow = new("Frame", {Size=UDim2.new(1, 0, 0, 38), BackgroundTransparency=1, LayoutOrder=2, Parent=scroll})
        local aiBtn = makeButton(aiRow, "Primary", "AI Create", {Size=UDim2.fromOffset(120, 38)})
        local aiNote = text({Parent=aiRow, Position=UDim2.fromOffset(130, 0), Size=UDim2.new(1, -130, 1, 0), Text="Written by the ethereal hub bot. Read it before you run it.",
            TextSize=12, TextColor3=R.Muted, TextWrapped=true, TextYAlignment=Enum.TextYAlignment.Center})
        local nameBox = field(scroll, "Name", "Auto seller", 40, nil, 3)
        nameBox.Box.Text = draft.Name
        local codeBox = field(scroll, "Code", "-- your add-on. Every function is listed at etherealhub.cc/cloud", 30000, 14, 4)
        codeBox.Box.FontFace = Font.fromEnum(Enum.Font.Code)
        codeBox.Box.TextSize = 12
        codeBox.Box.Text = draft.Code ~= "" and draft.Code or (withAi and "" or (Cloud.Give.Example or Cloud.Example or ""))
        local function keep() draft.Ask, draft.Name, draft.Code = askBox.Box.Text, nameBox.Get(), codeBox.Box.Text end
        for _, b in {askBox.Box, nameBox.Box, codeBox.Box} do b:GetPropertyChangedSignal("Text"):Connect(keep) end
        local busy = false
        aiBtn.MouseButton1Click:Connect(function()
            if busy then return end
            if #askBox.Get() < 8 then aiNote.Text = "Describe it in a sentence or two first." return end
            busy = true
            aiBtn.Text, aiNote.Text = "Writing", "This takes up to a minute."
            task.spawn(function()
                -- With code already in the box, the AI changes it instead of starting over.
                local had = codeBox.Get()
                local res, err = Hub.call("/api/cloud/ai", {prompt=askBox.Get(), game=Hub.Slug or "other", code=(had ~= (Cloud.Give.Example or "") and had) or nil})
                busy = false
                if not aiBtn.Parent then return end
                aiBtn.Text = "AI Create"
                if not res then aiNote.Text = tostring(err) return end
                codeBox.Box.Text = tostring(res.code)
                if nameBox.Get() == "" then nameBox.Box.Text = (askBox.Get():match("^(%S+%s*%S*%s*%S*)") or "My add-on"):sub(1, 40) end
                aiNote.Text = "Done. Read it, then Test. Ask again to change it."
            end)
        end)
        local foot = new("Frame", {AnchorPoint=Vector2.new(0, 1), Position=UDim2.fromScale(0, 1), Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1, Parent=d},
            {new("UIListLayout", {Padding=UDim.new(0, 8), FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder})})
        local function save()
            keep()
            local n = fileName(draft.Name)
            if n == "" then nameBox.Box:CaptureFocus() Hub.say("Give it a name first") return end
            if #codeBox.Get() < 10 then Hub.say("There's no code yet") return end
            pcall(function() if makefolder and not isfolder(Cloud.Folder) then makefolder(Cloud.Folder) end end)
            local ok = pcall(writefile, Cloud.Folder .. "/" .. n .. ".lua", draft.Code)
            if not ok then Hub.say("Your executor can't save files") return end
            return n
        end
        makeButton(foot, "Quiet", "Save", {Size=UDim2.fromOffset(70, 40), LayoutOrder=1}).MouseButton1Click:Connect(function()
            local n = save() if n then Hub.say("Saved as " .. Cloud.Folder .. "/" .. n .. ".lua") end
        end)
        makeButton(foot, "Default", "Test it", {Size=UDim2.fromOffset(90, 40), LayoutOrder=2}).MouseButton1Click:Connect(function()
            local n = save() if not n then return end
            start("file:" .. n, draft.Name, draft.Code)
        end)
        makeButton(foot, "Primary", "Publish", {Size=UDim2.fromOffset(100, 40), LayoutOrder=3}).MouseButton1Click:Connect(function()
            local n = save() if not n then return end
            Cloud.Preselect = n
            openUpload("addon")
            Cloud.Preselect = nil
        end)
        dialog.Open(withAi and "AI Create" or "Make an add-on", 520)
    end

    local function openItem(item, mine)
        local d = dialog.Body
        clearKids(d)
        local isAddon = item.kind == "addon"
        local scroll = new("ScrollingFrame", {Size=UDim2.new(1, 0, 1, -54), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=R.Line,
            CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollingDirection=Enum.ScrollingDirection.Y, Parent=d}, {list(12), pad(1, 1, 10, 4)})
        say(scroll, mine and mine.File and "Your own file" or ("By %s%s"):format(item.author or "Anonymous", item.downloads and (", used %d %s"):format(item.downloads, item.downloads == 1 and "time" or "times") or ""), 13, SEMI, R.Muted, 1)
        if (item.about or "") ~= "" then say(scroll, item.about, 14, REG, R.Ink, 2) end
        if isAddon and type(item.uses) == "table" and #item.uses > 0 then
            local chips = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=3, Parent=scroll},
                {new("UIListLayout", {Padding=UDim.new(0, 6), FillDirection=Enum.FillDirection.Horizontal, Wraps=true, SortOrder=Enum.SortOrder.LayoutOrder})})
            for i, u in item.uses do
                local s = "Uses " .. tostring(u)
                new("TextLabel", {Size=UDim2.fromOffset(math.ceil(measure(s, 12, SEMI)) + 20, 26), BackgroundColor3=R.ButtonBg, Text=s, TextSize=12, FontFace=SEMI, TextColor3=R.Secondary,
                    LayoutOrder=i, Parent=chips}, {corner(13), stroke(R.Line)})
            end
        end
        local inside = new("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=R.Canvas, LayoutOrder=4, Parent=scroll}, {corner(13), stroke(R.Line), pad(14, 10), list(0)})
        local function fill(source)
            clearKids(inside)
            if isAddon then
                local l = text({Parent=inside, Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, Text=source:sub(1, 6000), TextSize=12, TextColor3=R.Secondary, TextWrapped=true})
                l.FontFace = Font.fromEnum(Enum.Font.Code)
            else
                local ok, config = pcall(function() return Http:JSONDecode(source) end)
                local keys = {}
                for k in ok and type(config) == "table" and config or {} do table.insert(keys, k) end
                table.sort(keys)
                if #keys == 0 then say(inside, "Nothing in here.", 13, REG, R.Muted) end
                for i, k in keys do
                    local c = Library.Toggles[k] or Library.Options[k]
                    fact(inside, c and c.Info and type(c.Info.Text) == "string" and c.Info.Text or Hub.readable(k), i, 0.66).Text = Hub.shown(config[k])
                end
            end
        end
        if mine then fill(mine.Source or "")
        else
            say(inside, "Loading", 13, REG, R.Muted)
            task.spawn(function()
                local full, err = Hub.call("/api/cloud/" .. item.id)
                if not inside.Parent then return end
                if full then fill(tostring(full.body)) else clearKids(inside) say(inside, err, 13, REG, R.Muted) end
            end)
        end
        local foot = new("Frame", {AnchorPoint=Vector2.new(0, 1), Position=UDim2.fromScale(0, 1), Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1, Parent=d},
            {new("UIListLayout", {Padding=UDim.new(0, 8), FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder})})
        local function act(kind, label, order, width, fn)
            local b = makeButton(foot, kind, label, {Size=UDim2.fromOffset(width, 40), LayoutOrder=order})
            b.MouseButton1Click:Connect(function() if not b:GetAttribute("Busy") then task.spawn(safe, fn, b) end end)
            return b
        end
        if mine then
            local id = mine.Id
            if mine.File then
                act("Quiet", "Share it", 1, 84, function() openUpload("addon") end)
            else
                act("Quiet", "Remove", 1, 78, function()
                    Cloud.Stop(id, true)
                    Cloud.Saved[id] = nil
                    Cloud.Save()
                    dialog.Close()
                    show()
                end)
                act("Default", Cloud.Saved[id].Start and "Starts with the script" or "Start it every time", 2, 170, function(b)
                    local a = Cloud.Saved[id]
                    a.Start = not a.Start
                    Cloud.Save()
                    b.Text = a.Start and "Starts with the script" or "Start it every time"
                end)
            end
            act("Primary", Cloud.Running[id] and "Stop" or "Start", 3, 110, function(b)
                if Cloud.Running[id] then Cloud.Stop(id, true) b.Text = "Start" return end
                local source = mine.File and Cloud.Source(mine.File) or mine.Source
                start(id, item.name, source, function(ok) if ok and b.Parent then b.Text = "Stop" end end)
            end)
        else
            act("Quiet", "Report", 1, 74, function(b)
                b:SetAttribute("Busy", true)
                local ok, err = Hub.call("/api/cloud/" .. item.id, {action="report"})
                b.Text = "Reported"
                Hub.say(ok and "Thanks, we'll take a look" or err)
            end)
            if Cloud.Mine[item.id] then
                local armed = false
                act("Default", "Delete", 2, 96, function(b)
                    if not armed then armed = true b.Text = "Sure?" task.delay(2, function() armed = false if b.Parent then b.Text = "Delete" end end) return end
                    local ok, err = Hub.call("/api/cloud/" .. item.id, {action="delete", owner=Cloud.Owner})
                    if not ok then return Hub.say(err) end
                    Cloud.Mine[item.id] = nil
                    Cloud.Save()
                    dialog.Close()
                    show()
                end)
            end
            act("Primary", isAddon and "Get and start" or "Use these", 3, 136, function(b)
                b:SetAttribute("Busy", true)
                b.Text = "One second"
                local ok, line, full = Cloud.Use(item.id)
                Hub.elevate()
                if full then return start(full.id, full.name, full.body) end
                Hub.say(line)
                dialog.Close()
            end)
        end
        dialog.Open(item.name, isAddon and 470 or 440)
    end

    -- The list -----------------------------------------------------------------------------------
    local function drawMine()
        clearKids(body)
        local n, g = 0, grid()
        local function status(id) return Cloud.Running[id] and "Running" or "Off" end
        local ids = {}
        for id in Cloud.Saved do table.insert(ids, id) end
        table.sort(ids, function(a, b) return Cloud.Saved[a].Name:lower() < Cloud.Saved[b].Name:lower() end)
        for _, id in ids do
            local a = Cloud.Saved[id]
            if query == "" or a.Name:lower():find(query, 1, true) then
                n += 1
                card(g, n, "code", "Add-on", status(id), a.Name, (a.About or "") ~= "" and a.About or "From the Cloud", "By " .. (a.Author or "Anonymous")).MouseButton1Click:Connect(function()
                    openItem({name=a.Name, kind="addon", author=a.Author, about=a.About}, {Id=id, Source=a.Source})
                end)
            end
        end
        for _, f in Cloud.Files() do
            if query == "" or f:lower():find(query, 1, true) then
                n += 1
                card(g, n, "Folder", "Your file", status("file:" .. f), f, "Only on this PC until you share it.", f .. ".lua").MouseButton1Click:Connect(function()
                    openItem({name=f, kind="addon"}, {Id="file:" .. f, File=f, Source=Cloud.Source(f)})
                end)
            end
        end
        if n == 0 then
            g:Destroy()
            emptyState(body, "code", query ~= "" and "Nothing found" or "Nothing here yet", query ~= "" and "Try another word." or "Add-ons you get show up here, and so do your own files from " .. Cloud.Folder .. ".", 1)
        end
        if Cloud.Undo then
            local row = new("Frame", {Size=UDim2.new(1, 0, 0, 56), BackgroundColor3=R.Panel, LayoutOrder=0, Parent=body}, {corner(16), stroke(R.Line)})
            text({Parent=row, Position=UDim2.fromOffset(16, 0), Size=UDim2.new(1, -170, 1, 0), Text="You're using someone else's settings.", TextSize=13, FontFace=SEMI, TextYAlignment=Enum.TextYAlignment.Center})
            makeButton(row, "Default", "Put mine back", {Size=UDim2.fromOffset(128, 34), AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -12, 0.5, 0)}).MouseButton1Click:Connect(function()
                local old = Cloud.Undo
                Cloud.Undo = nil
                if old then Cloud.Give.Import(old) end
                Hub.say("Your old settings are back")
                show()
            end)
        end
        hint.Text = Cloud.Folder
    end
    show = function()
        token += 1
        local mine = token
        if view == "Mine" then return drawMine() end
        if not Hub.Slug then
            clearKids(body)
            emptyState(body, "cloud", "Not open for this game yet", "The Cloud works in the games we support. You can see them on the Home page.", 1)
            return
        end
        hint.Text = "Loading"
        task.spawn(function()
            local data, err = Hub.call(("/api/cloud?game=%s&kind=%s&q=%s"):format(Hub.Slug, view == "Settings" and "config" or "addon", Http:UrlEncode(query)))
            if mine ~= token or Library.Unloaded then return end
            clearKids(body)
            if not data then
                hint.Text = ""
                emptyState(body, "cloud", "Couldn't load the Cloud", err, 1)
                return
            end
            local items = type(data.items) == "table" and data.items or {}
            hint.Text = #items == 0 and "" or (#items == 1 and "1 " or #items .. " ") .. (view == "Settings" and (#items == 1 and "setup" or "setups") or (#items == 1 and "add-on" or "add-ons")) .. " for " .. Hub.GameName
            if #items == 0 then
                emptyState(body, view == "Settings" and "sliders" or "code", query ~= "" and "Nothing found" or view == "Settings" and "No settings yet" or "No add-ons yet",
                    query ~= "" and "Try another word." or "Be the first. Press Upload to share yours.", 1)
                return
            end
            local g = grid()
            for i, item in items do
                card(g, i, item.kind == "addon" and "code" or "sliders", item.kind == "addon" and "Add-on" or "Settings", ("Used %d"):format(tonumber(item.downloads) or 0), tostring(item.name),
                    item.about ~= "" and tostring(item.about) or "No description", "By " .. tostring(item.author)).MouseButton1Click:Connect(function() openItem(item) end)
            end
        end)
    end
    Cloud.Show, Cloud.OpenItem = function(v) if v then view = v end show() end, openItem
    segments(bar, {"Settings", "Add-ons", "Mine"}, view, function(v) view = v show() end)
    W.onQuery(box, function(q) query = q show() end)
    tab.OnOpen = show
    Cloud.Changed = function() if not Library.Unloaded and W.active() == tab and view == "Mine" then Hub.elevate() drawMine() end end
    task.delay(6, function()
        for id, a in table.clone(Cloud.Saved) do
            if a.Start and not Library.Unloaded and not Cloud.Running[id] then
                local ok, err = Cloud.Run(id, a.Name, a.Source)
                if not ok then Hub.say(a.Name .. ": " .. tostring(err)) end
            end
        end
    end)
end

-- Put it all together ---------------------------------------------------------------------------
function Library._attachHub(W)
    local Window = W.Window
    if not Hub.Game then Hub.GameName = tostring(W.Info.Footer or ""):match("^%s*(.-)%s*Â·") or Hub.GameName end
    local pages = {{"Home", "house", Hub.home}, {"Changelog", "scroll", Hub.changelog}, {"Feedback", "message", Hub.feedback}, {"Favorites", "star", Hub.favorites}, {"Cloud", "cloud", Hub.cloud}}
    for _, p in pages do
        local tab = Window:AddTab(p[1], p[2])
        tab.Hub = true
        local ok, err = pcall(p[3], tab, W)
        if not ok then
            warn("[Nightline UI] " .. p[1] .. " page: " .. tostring(err))
            tab.Button.Visible = false
        end
    end
    Window.GameName = Hub.GameName
    Hub.presence()
end

-- Check in with the site every 30 seconds: staff see who is running what (/online on Discord),
-- and messages they send with /notify come back here as a notification.
function Hub.presence()
    if Hub.PresenceOn then return end
    Hub.PresenceOn = true
    local session = Http:GenerateGUID(false):gsub("[{}]", "")
    local last = 0
    local GAME_PATH = {"Players", "ReplicatedStorage", "ReplicatedFirst", "StarterPlayer", "StarterGui", "Workspace", "workspace", "CoreGui",
        "CorePackages", "Chat", "ServerScriptService", "SoundService", "Lighting", "RobloxGui", "TextChatService", "Teams"}
    pcall(function()
        track(game:GetService("LogService").MessageOut:Connect(function(text, kind)
            if kind ~= Enum.MessageType.MessageError or type(text) ~= "string" then return end
            local first = text:match("^([%w_]+)[%.:]")
            if first and table.find(GAME_PATH, first) then return end
            if text:find("^Stack") or text:find("^Script '") or text:find("HTTP %d") then return end
            Hub.ReportError(text)
        end))
    end)
    -- Update notice: remember the newest changelog date for this game when the script started; if a newer
    -- one shows up while playing, say once that re-executing gets it.
    local function newest()
        local data = Hub.call("/api/changelog")
        if type(data) ~= "table" or type(data.entries) ~= "table" then return nil end
        for _, e in data.entries do if type(e) == "table" and e.game == Hub.Slug then return tostring(e.date) end end
        return ""
    end
    local startedWith, told, beats = nil, false, 0
    local function doing()
        for _, c in Library.ScreenGui:GetChildren() do
            if c.Name == "VXNQR_HUD" and c:IsA("TextLabel") and c.Visible then
                -- "ethereal.cc Â· Idle" / "ethereal.cc | Idle" -> "Idle"; rich text tags dropped; a bare title line is skipped
                local lines = {}
                for line in (c.Text:gsub("<[^>]->", "")):gmatch("[^\n]+") do table.insert(lines, line) end
                for _, line in lines do
                    local v = line:match("Â·%s*(.+)$") or line:match("|%s*(.+)$") or line
                    v = v:gsub("^%s+", ""):gsub("%s+$", "")
                    if v ~= "" and v ~= Hub.GameName and v ~= "ethereal.cc" then return v:sub(1, 120) end
                end
            end
        end
        return "Menu open"
    end
    task.spawn(function()
        task.wait(5)
        while not Library.Unloaded do
            local on = {}
            for idx, t in Library.Toggles do if t.Value == true and type(idx) == "string" and not idx:find("^Addon_") then table.insert(on, idx) end end
            table.sort(on)
            local data = Hub.call("/api/presence", {
                session=session, since=last, userId=Hub.Player.UserId, name=Hub.Player.Name, display=Hub.Player.DisplayName,
                game=Hub.Slug or tostring(game.GameId), gameName=Hub.GameName, executor=Hub.Executor or "Unknown",
                device=UserInputService.TouchEnabled and not UserInputService.MouseEnabled and "Phone or tablet" or "PC", doing=doing(),
                info={place=tostring(game.PlaceId), placeVersion=game.PlaceVersion, server=game.JobId,
                    players=("%d of %d"):format(#Hub.Players:GetPlayers(), Hub.Players.MaxPlayers),
                    uptime=math.floor(os.clock() - Hub.Started), on=table.concat(on, ", "):sub(1, 900)},
                errors=#Hub.ErrorQueue > 0 and Hub.ErrorQueue or nil,
            })
            if data ~= nil then Hub.ErrorQueue = {} end
            beats += 1
            if Hub.Slug and not told and (beats == 1 or beats % 20 == 0) then
                local now = newest()
                if now and not startedWith then startedWith = now
                elseif now and now ~= "" and now > startedWith then
                    told = true
                    Library:Notify({Title="Update out", Description=(Hub.GameName or "This script") .. " just got an update. Re-execute to get it.", Time=20})
                end
            end
            if type(data) == "table" then
                for _, m in type(data.messages) == "table" and data.messages or {} do
                    if type(m) == "table" and type(m.text) == "string" then Library:Notify({Title="ethereal.cc", Description=m.text:sub(1, 300), Time=15}) end
                end
                last = tonumber(data.last) or last
            end
            task.wait(30)
        end
    end)
end
Library.Hub = Hub


return Library
