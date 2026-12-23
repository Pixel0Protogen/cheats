-- The trained network and its inputs, ported 1:1 from rivals_sim.py / rivals_train.py. Pure maths, no game access.
local HS = game:GetService("HttpService")
local B = {}
local sin, cos, atan2, abs, min, max, sqrt, log, pi = math.sin, math.cos, math.atan2, math.abs, math.min, math.max, math.sqrt, math.log, math.pi
local function clamp(x, a, b) return x < a and a or x > b and b or x end
local function wrap(a) return (a + pi) % (2 * pi) - pi end
local function head(s) local n = string.unpack("<I4", s) return HS:JSONDecode(s:sub(5, 4 + n)), 4 + n end
function B.load(raw)
    local info, at = head(raw)
    local buf, L = buffer.fromstring(raw), {}
    for i, sh in info.shapes do
        local W = table.create(sh[1])
        for r = 1, sh[1] do
            local row = table.create(sh[2])
            for c = 1, sh[2] do row[c] = buffer.readf32(buf, at) at += 4 end
            W[r] = row
        end
        local b = table.create(sh[2])
        for c = 1, sh[2] do b[c] = buffer.readf32(buf, at) at += 4 end
        L[i] = {W, b, sh[2]}
    end
    B.info, B.L = info, L
    return info
end
local function lin(l, x, relu)
    local W, o, n = l[1], table.clone(l[2]), l[3]
    for i, v in x do
        if v ~= 0 then local r = W[i] for j = 1, n do o[j] += v * r[j] end end
    end
    if relu then for j = 1, n do if o[j] < 0 then o[j] = 0 end end end
    return o
end
function B.forward(me, en)
    local L = B.L
    local a = lin(L[1], me, true)
    local q, X, w, any = lin(L[4], a), {}, {}, false
    local e = L[3][3]
    for k = 1, #en do
        if en[k][1] > 0 then
            any = true
            local x = lin(L[3], lin(L[2], en[k], true), true)
            local d = 0
            for j = 1, e do d += x[j] * q[j] end
            X[#X + 1], w[#w + 1] = x, d / sqrt(e)
        end
    end
    local n = #a
    for j = 1, 2 * e do a[n + j] = 0 end
    if any then
        local top, sum = max(unpack(w)), 0
        for k = 1, #w do w[k] = math.exp(w[k] - top) sum += w[k] end
        for k, x in X do local p = w[k] / sum for j = 1, e do local v = x[j] a[n + j] += v * p if v > a[n + e + j] then a[n + e + j] = v end end end
    end
    return lin(L[7], lin(L[6], lin(L[5], a, true), true))
end
-- heat 1 = plays exactly like in training, lower = less random
function B.pick(out, heat)
    local A, at = {}, 0
    for i, k in B.info.keys do
        local best, bi = -math.huge, 1
        for j = 1, B.info.sizes[i] do
            local v = out[at + j] / heat - log(-log(clamp(math.random(), 1e-9, 1 - 1e-9)))
            if v > best then best, bi = v, j end
        end
        A[k] = bi - 1
        at += B.info.sizes[i]
    end
    return A
end
-- map ------------------------------------------------------------------------------------------------------------------
function B.map(raw)
    local h, at = head(raw)
    local b, n = buffer.fromstring(raw), h.nn
    local M = {h = h, n = n, b = b, p = at, x = at + n * 12, d = at + n * 12 + n * n * 2}
    M.l = M.d + n * n * 2
    return M
end
local function npos(M, i) local o = M.p + i * 12 return Vector3.new(buffer.readf32(M.b, o), buffer.readf32(M.b, o + 4), buffer.readf32(M.b, o + 8)) end
local function node(M, p)
    local d, x, y, z = M.h.dim, math.floor(p.X), math.floor(p.Y + .3), math.floor(p.Z)
    if x < 0 or y < 0 or z < 0 or x >= d[1] or y >= d[2] or z >= d[3] then return -1 end
    return buffer.readi16(M.b, M.l + ((x * d[2] + y) * d[3] + z) * 2)
end
local function nxt(M, a, t) return buffer.readi16(M.b, M.x + (a * M.n + t) * 2) end
local function dist(M, a, t) return buffer.readu16(M.b, M.d + (a * M.n + t) * 2) / 50 end
B.node, B.npos, B.nxt = node, npos, nxt
local function target(me, foes)
    local best, tg = math.huge, foes[1].kpos
    for _, f in foes do
        local a = (f.alive and 0 or 1e4) + (f.kpos - me.pos).Magnitude * .01
        if a < best then best, tg = a, f.kpos end
    end
    return tg
end
-- where a person would look while nobody is in view: a bit ahead along the way towards the enemy
function B.ahead(M, me, foes)
    local tg = target(me, foes) local a, b = node(M, me.pos), node(M, tg)
    if a < 0 or b < 0 or dist(M, a, b) < 24 then return tg end
    for _ = 1, 4 do a = nxt(M, a, b) end
    return npos(M, a)
end
function B.route(M, me, foes)
    local tg = target(me, foes)
    local a, b = node(M, me.pos), node(M, tg)
    if a < 0 or b < 0 then return tg, tg, (tg - me.pos).Magnitude end
    local x = nxt(M, a, b) local y = nxt(M, x, b) local d = dist(M, a, b)
    return d < 12 and tg or npos(M, y), npos(M, x), min(d, 900)
end
-- inputs ---------------------------------------------------------------------------------------------------------------
local function rot(v, y) local c, k = cos(y), sin(y) return v.X * c - v.Z * k, v.Y, v.X * k + v.Z * c end
local function eye(p) return p.pos + Vector3.new(0, p.low > 0 and 3.5 or 4.5, 0) end
local function flat(v) return sqrt(v.X * v.X + v.Z * v.Z) end
local function n(b) return b and 1 or 0 end
function B.inputs(M, me, foes, mates)
    local g, Y, o = B.info.guns, me.yaw, {}
    local v2, ew = B.info.shapes[1][1] > 114, B.info.shapes[2][1]      -- round 3932 and later also see katanas, their own last move and the camera speed
    local function put(...) for _, v in {...} do o[#o + 1] = v end end
    local q, q1, pd = B.route(M, me, foes)
    local x, y, z = rot(me.vel, Y)
    put(x / 30, y / 30, z / 30, me.pit, me.hp / 150, n(me.gnd), me.slide, me.slcd * 4, me.low, me.ads, clamp(me.cd, 0, 1.5), n(me.rl), clamp(me.rel, 0, 3) / 3, me.eq, me.oob, me.t / 60, me.pdx[1] * 3, me.pdx[2] * 3)
    for i = 0, 2 do put(n(me.slot == i)) end
    for i = 1, 3 do
        local w = g[me.guns[i]]
        if i == 3 and me.nomel then for _ = 1, 12 do put(0) end continue end      -- guns only match, same as in training
        put(w.damage / 50, w.crit / 100, w.cooldown, w.pellets / 10, w.spread / 10, min(w.aim_spread, 2), min(w.drop_start, 200) / 100, w.drop_mult, min(w.mag, 30) / 20, w.speed, clamp(me.ammo[i] / w.mag, 0, 1), n(me.res[i] > 0))
    end
    for _, p in {q, q1} do local a, b, c = rot(p - me.pos, Y) local l = max(sqrt(a * a + b * b + c * c), 2) put(a / l, b / l, c / l) end
    local fa, ma = 0, 0
    for _, f in foes do fa += n(f.alive) end
    for _, f in mates do ma += n(f.alive) end
    put(min(pd / 100, 4), fa / 3, ma / 2)
    for _, v in me.lidar do o[#o + 1] = v end
    if v2 then put(me.df or 0, (me.dfc or 0) / 5, me.mrx or 0, me.mrz or 0, (me.vy or 0) / 7, (me.vp or 0) / 7, n(me.lock), min(me.sn or 1, 1)) end
    local E, my, mn = {}, eye(me), max(node(M, me.pos), 0)
    local function ent(p, foe)
        if not p.alive then return table.create(ew, 0) end
        local P, V = foe and p.kpos or p.pos, foe and p.kvel or p.vel
        local c = P + Vector3.new(0, 3, 0) - my
        local L = max(c.Magnitude, .5)
        local lx, ly, lz = rot(c, Y) local vx, vy, vz = rot(V, Y)
        local ya, pa = atan2(lx, lz), atan2(c.Y, max(flat(c), .3)) - me.pit
        local e = {1, n(not foe or p.vis), 0, n(foe), ya / pi, clamp(ya * 8, -1.5, 1.5), clamp(ya * 40, -1.5, 1.5), pa, clamp(pa * 8, -1.5, 1.5), clamp(pa * 40, -1.5, 1.5), log(L) / 5, 2 / L, lx / 60, ly / 60, lz / 60, vx / 30, vy / 30, vz / 30}
        if foe then
            local to = my - p.pos to /= max(to.Magnitude, 1)
            e[19] = sin(p.yaw) * cos(p.pit) * to.X + sin(p.pit) * to.Y + cos(p.yaw) * cos(p.pit) * to.Z
        else e[19] = p.hp / 150 end
        local w, to = g[p.gun], my - eye(p)
        local ey, ep = wrap(p.yaw - atan2(to.X, to.Z)), p.pit - atan2(to.Y, max(flat(to), .3))
        for _, v in {p.hp / 150, w.damage / 50, w.crit / 100, w.cooldown, w.pellets / 10, min(w.drop_start, 200) / 100, w.melee, n(p.rl), p.eq, p.ads, n(p.slide > 0), n(p.gnd), n(p.loud), sin(p.yaw - Y), cos(p.yaw - Y), clamp(ey * 4, -1.5, 1.5), clamp(ep * 4, -1.5, 1.5), min(dist(M, mn, max(node(M, p.pos), 0)), 400) / 100} do e[#e + 1] = v end
        if v2 then e[#e + 1] = n((p.df or 0) > 0) e[#e + 1] = (p.dfc or 0) / 5 end
        return e
    end
    for i = 1, 3 do E[i] = foes[i] and ent(foes[i], true) or table.create(ew, 0) end
    for i = 1, 2 do E[3 + i] = mates[i] and ent(mates[i], false) or table.create(ew, 0) end
    return o, E
end
return B
