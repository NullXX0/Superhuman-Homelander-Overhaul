-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local now, note = E.now, E.note
local dot, len, unit, scale, along, plus, minus, flat = E.dot, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.flat
local clamp, smooth, ease, wrap, yawOf, ray = E.clamp, E.smooth, E.ease, E.wrap, E.yawOf, E.ray
local dust, sound, shake, rumble, loopStart, loopStop = E.dust, E.sound, E.shake, E.rumble, E.loopStart, E.loopStop
local L, Fx, Cam, BTN, Anim, Hit = E.L, E.Fx, E.Cam, E.BTN, E.Anim, E.Hit
local act, bodyStop, bodyAge = E.act, E.bodyStop, E.bodyAge
local SOLID, PI = E.SOLID, math.pi

local K = E.CFG.land
local X = {}

local KIND = {
	walk     = { clips = { "landrun" }, free = 0.4, moves = true, goes = true },
	toe      = { clips = { "landtoe", "touch1", "touch2", "touch3" }, free = 0.35 },
	run      = { clips = { "landrush", "landrun" }, free = 0.45, moves = true, goes = true },
	stride   = { clips = { "landstep", "land1" }, free = 0.45, goes = true },
	squat    = { clips = { "landsquat", "land1" }, free = 0.4 },
	roll     = { clips = { "rollout", "land1" }, free = 0.8, moves = true, goes = true, low = true, need = 4 },
	knee     = { clips = { "hero1", "hero2" }, free = 0.8, low = true },
	fist     = { clips = { "landdeep", "hero2" }, free = 1.15, low = true },
	meteor   = { clips = { "landmeteor", "hero2" }, free = 1.95, low = true },
	brake    = { clips = { "slide1", "slide2" }, free = 0.55, goes = true },
	back     = { clips = { "landback", "land2" }, free = 0.4, moves = true },
	side     = { clips = { "landside", "land2" }, free = 0.4 },
	skid     = { slide = "slidem", need = 3 },
	deep     = { slide = "slided", need = 4, low = true },
	furrow   = { slide = "slided", need = 6, low = true },
	backskid = { slide = "slideb", need = 3, low = true },
}
local LEFT = { landrush2 = true, landrush2_f = true, landsquat2 = true, landsquat2_f = true, landturn = true, landturn_f = true, hero3_f = true, hero1_f = true, landstep = true, landstep_f = true, landtoe = true, landtoe_f = true, touch3 = true, touch3_f = 0.42, landmeteor = true, landrush = true, landrun = true, slide1 = true, slide1_f = true, land1 = true, landsider = true, landsider_f = true }
local ONWARD = { walk = { l = "landwalkl", r = "landwalkr" }, run = { l = "landjogl", r = "landjogr" } }
local GRID = {
	{ "walk", "run", "skid", "deep", "furrow" },
	{ "walk", "stride", "roll", "deep", "furrow" },
	{ "toe", "squat", "knee", "fist", "meteor" },
}
local FROM = { 17, 17, 26, 45, 75 }

local function ready(id)
	local c = Anim.of(id)
	return c ~= nil and c.ready
end
local function has(k) return ready(KIND[k].slide and KIND[k].slide .. (KIND[k].slide == "slideb" and "h" or "hl") or KIND[k].clips[1]) end

X.under = function(p, far)
	local z, top, next_ = {}, nil, nil
	for i = 1, 5 do
		local a = { p[1] + (i == 2 and 0.25 or i == 3 and -0.25 or 0), p[2] + (i == 4 and 0.25 or i == 5 and -0.25 or 0), p[3] }
		local q = ray(a, { a[1], a[2], a[3] - far }, SOLID, L.past())
		if i == 1 and not q then z[1] = false elseif q then z[i] = q[3] end
		if q and (not top or q[3] > top) then top, next_ = q[3], top elseif q and (not next_ or q[3] > next_) then next_ = q[3] end
	end
	if not top then return 99, 0 end
	if z[1] and z[1] < top - 0.2 and next_ and next_ < top - 0.2 then top = next_ end
	local least = top
	for i = 1, 5 do least = math.min(least, z[i] or (i > 1 and top - 1) or least) end
	return p[3] - 1 - top, top - least
end
local function drowns(q, deep)
	local w = E.waterUnder({ q[1], q[2], q[3] + 1 })
	return w ~= nil and w < -deep
end
local function footing(q, n)
	local worst = 0
	for i = 1, 6 do
		local a = i * PI / 3
		local x, y = math.cos(a) * 0.5, math.sin(a) * 0.5
		local z = q[3] - (n[1] * x + n[2] * y) / math.max(n[3], 0.3)
		local g = ray({ q[1] + x, q[2] + y, z + 0.7 }, { q[1] + x, q[2] + y, z - 0.7 }, SOLID)
		worst = math.max(worst, g and math.abs(g[3] - z) or 1)
	end
	return worst < K.even
end
local function room(q, n, way, far)
	local along_ = unit(along(way, n, -dot(way, n)), way)
	local free = far
	local a = along(q, n, 0.75)
	local w, wn, d = ray(a, along(a, along_, far + 0.8), SOLID)
	if w and wn[3] < 0.7 then free = math.max(0, d - 0.8) end
	local last, step = q[3], free / 6
	for i = 1, 6 do
		local s = step * i
		local z = last + step * along_[3] / math.max(len(flat(along_)), 0.2)
		local g = ray({ q[1] + way[1] * s, q[2] + way[2] * s, z + 1.2 + 0.2 * step }, { q[1] + way[1] * s, q[2] + way[2] * s, z - 1.2 - 0.4 * step }, SOLID)
		if not g or drowns(g, 0.6) then return math.max(0, s - step - 0.3) end
		last = g[3]
	end
	return free
end

X.plan = function(dir, v, q, n, slam, cheap)
	local into = clamp(-dot(dir, n), 0, 1)
	local angle = math.deg(math.asin(into))
	local fwd = flat(along(dir, n, into))
	local vt, vn = v * math.cos(math.rad(angle)), v * into
	local way = unit(len(fwd) > 0.05 and fwd or L.f, L.f)
	local a = angle < K.tangent and 1 or angle <= K.plumb and 2 or 3
	local s = v < K.soft and 1 or v < K.plain and 2 or v < K.hard and 3 or v < K.fierce and 4 or 5
	local kind = GRID[a][s]
	local turn = wrap(yawOf(way) - L.yaw)
	local walks = L.ip and len(L.ip) > 0.35
	if kind == "walk" and not walks and vt < 2.5 then kind = "toe" end
	if a < 3 and vt > 1.5 and (a == 1 or s > 1) then
		if math.abs(turn) > 1.9 then kind = s < 3 and "back" or "backskid"
		elseif math.abs(turn) > 0.95 and s < 3 then kind = "side" end
	end
	if slam then kind = v > K.fierce and "meteor" or "knee" end
	local p = { angle = angle, v = v, vt = vt, vn = vn, way = way, turn = turn, class = s, slant = a, slam = slam, q = q, n = n, side = turn > 0.5 and "l" or turn < -0.5 and "r" or (Anim.last.landing == "l" and "r" or "l") }
	local deep_ = clamp(K.slide * v * (a == 2 and 0.5 or 1), 3.5, K.slide_most)
	if not cheap then
		local g = Fx.marks.ground(q, n, SOLID)
		p.g = g
		local even, eyes = footing(q, n), L.eyes and L.eyes.o
		local most = KIND[kind].slide and deep_ or KIND[kind].need or KIND[kind].goes and (kind == "walk" and 2 or clamp(1.5 + v * 0.12, 2, 4.5)) or 0
		local free = most > 0 and room(q, n, way, most) or 99
		if g.wet and kind == "furrow" then kind = "deep" end
		if kind == "roll" and (eyes or g.wet or not even or n[3] < 0.85 or free < KIND.roll.need or not has("roll")) then kind = "skid"; most = deep_; free = room(q, n, way, most) end
		if KIND[kind].slide and (free < KIND[kind].need or not has(kind)) then
			kind = has("skid") and free >= KIND.skid.need and kind ~= "backskid" and "skid" or free >= 1.6 and has("brake") and kind ~= "backskid" and "brake" or s > 3 and "fist" or "knee"
		elseif KIND[kind].goes and free < math.max(1.6, most - 0.5) then kind = s < 2 and "toe" or "squat" end
		if KIND[kind].low and not KIND[kind].slide and kind ~= "roll" and not slam and (eyes or not even or n[3] < 0.8) then kind = "squat" end
		deep_ = math.min(deep_, math.max(free - 1.5, 1.5))
		p.free, p.even = free, even
	end
	if KIND[kind].slide then
		local s0 = clamp(vt * K.keep * (a == 2 and 0.7 or 1), 7, K.slide_fast)
		s0 = math.min(s0, 1.8 + 4.4 * deep_)
		p.s0, p.k = s0, math.max((s0 - 1.8) / deep_, 1.1)
		p.v1 = math.max(17, s0 / math.max(math.cos(math.rad(angle)), 0.35))
	else p.v1 = math.max(slam and 17 or FROM[s], KIND[kind].goes and 17 or 0) end
	p.kind, p.far = kind, deep_
	return p
end

X.force = function(v) return math.min(1, L.combo.extra() + clamp((v - 25) / (E.CFG.slam_fast - 25), 0, 1)) end
X.flareAt = function(dir, slam)
	local v = len(L.v)
	if v < (slam and 20 or 8) or now() < (L.noFlare or 0) or L.water and L.water < L.ground - 0.4 then return end
	local q, n = ray(L.p, along(L.p, dir, (v + (slam and math.max(v, E.CFG.slam_fast) or K.slide_fast)) / 2 * K.flare * 1.12 + 4), SOLID, L.past())
	if not q or n[3] < 0.6 or drowns(q, 0.5) then return end
	local high = L.p[3] - q[3]
	local s = len(minus(q, L.p)) * math.max(high - 1, 0) / math.max(high, 0.1)
	local p = X.plan(dir, v, q, n, slam, true)
	local down = slam and math.max(v, math.min(math.sqrt(v * v + 2 * E.CFG.slam_gain * s), E.CFG.slam_fast))
	if s > (v + (down or math.min(p.v1, v))) / 2 * K.flare then return end
	p = X.plan(dir, v, q, n, slam)
	local v1 = down or math.min(p.v1, v)
	return { t0 = now(), dir = dir, s = s, left = s, v0 = v, v1 = v1, time = math.max(2 * s / (v + v1), 0.05), plan = p }
end
X.flareTick = function(dt)
	local f = L.flare
	local u = clamp(f.left / math.max(f.s, 0.1), 0, 1)
	local v = math.sqrt(f.v1 * f.v1 + (f.v0 * f.v0 - f.v1 * f.v1) * u)
	L.move.lead("land", scale(f.dir, v))
	f.left = f.left - v * dt * (L.stop and now() < L.stop and 0.05 or 1)
	return f.left <= 0.02 or L.ground < 0.12 or now() - f.t0 > f.time + 0.5
end

local function puffs(q, g, n, r, size, a)
	local w = math.random() * 6
	for i = 1, n do
		Fx.after(0.018 * i, function() Fx.marks.dust({ q[1] + math.cos(w + i * 2 * PI / n) * r, q[2] + math.sin(w + i * 2 * PI / n) * r, q[3] + 0.08 }, size, a, g) end)
	end
end
local function hangs(c, g, n, size, wide)
	for i = 1, n do
		Fx.after(0.3 + 0.22 * i, function()
			local a = math.random() * 2 * PI
			Fx.marks.dust({ c[1] + math.cos(a) * wide, c[2] + math.sin(a) * wide, c[3] + 0.25 }, size * (1 - 0.1 * i), 0.4, g)
		end)
	end
end
local function splash(c, k)
	Fx.air(c, 3 + 8 * k, 0.7, 0.5 + 0.5 * k, 2, c[3] + 0.1)
	if k > 0.3 then Fx.source("exp_grd_fire_hydrant_jet_mist", c, 0.7 + 1.5 * k, 0.25 + 0.3 * k) end
	for i = 0, 5 do dust({ c[1] + math.cos(i * PI / 3) * (0.5 + k), c[2] + math.sin(i * PI / 3) * (0.5 + k), c[3] + 0.2 }, 0.6 + 0.9 * k, 1, 0.3 + 0.2 * k) end
	sound("splash", 0.5 + 0.6 * k, c)
end
local function light(c, q, up, g, k, side)
	local M = Fx.marks
	local foot = function(x) return { c[1] + side[1] * x, c[2] + side[2] * x, c[3] + 0.05 } end
	if g.wet then splash(c, 0.35 * k) end
	if k > 0.2 then M.prints(g, k); M.scuff(q, up, k) end
	M.dust(foot(0.14), 0.3 + 0.5 * k, 0.5, g)
	Fx.after(0.13, function() M.dust(foot(-0.15), 0.3 + 0.4 * k, 0.45, g); rumble(0.06, 0.08 + 0.2 * k) end)
	Fx.air(c, 1.6 + 5 * k, 0.5 + 0.25 * k, 0.25 + 0.6 * k, k > 0.4 and 2 or 1)
	sound("touch", 0.8 + 0.6 * k, c)
	if k > 0.6 then sound("takeoff", 0.45, c) end
	rumble(0.09, 0.14 + 0.35 * k)
	Cam.dipv = (Cam.dipv or 0) - 0.5 - 1.5 * k
	if k > 0.35 then Fx.blow(c, 0.6 + 0.5 * k, 0.25); shake(0.1 + 0.25 * k) end
end
local function blow(c, q, up, g, p)
	local M = Fx.marks
	local k, sky = clamp((p.v - 18) / 75, 0, 1), p.kind == "meteor" and smooth((p.v - K.fierce * 0.8) / 120) or 0
	local size = math.min(1 + 0.8 * k + 0.2 * sky, 1.95)
	local broke = p.slam or p.vn >= K.crack
	if g.wet then splash(c, 0.6 + 0.4 * k) end
	if broke then Fx.crack(q, up, size) else M.scuff(q, up, 1) end
	if p.slam and g.hard then Fx.crater(q, size) end
	M.prints(g, 1, true)
	M.ring(q, g, 1.6 + 1.4 * size, 0.5 + 0.5 * k)
	sound("landhard", 0.95 + 0.25 * k, c)
	Fx.after(0.09, function() sound("shove", 0.7 + 0.3 * k, c) end)
	shake(1.0 + 0.5 * k + 0.7 * sky)
	rumble(0.22 + 0.15 * sky, 1)
	Fx.after(0.22 + 0.15 * sky, function() rumble(0.55 + 0.5 * sky, 0.28 + 0.15 * sky) end)
	Cam.dipv, Cam.kick = (Cam.dipv or 0) - 4.5 - 2 * k - 2.5 * sky, 7 + 4 * k + 5 * sky
	Fx.gust(16, 1.3 + sky)
	Fx.blow(c, 1.8 + 1.2 * k + 0.8 * sky, 0.9 + 0.5 * sky)
	puffs(q, g, 6, 0.8 * size, 1.1 + 0.8 * k, 0.6)
	if not p.slam then Fx.air(c, 10 + 9 * k + 9 * sky, 0.75 + 0.35 * sky, 0.75 + 0.25 * k, 3) end
	if broke and g.hard then Fx.bits(c, 6, 2.4 + 1.4 * k, 3 + 1.5 * k) elseif broke and g.clods then Fx.bits(c, 4, 1.6, 2) end
	if p.slam then
		local C, at = E.CFG, { c[1], c[2], c[3] + 1 }
		local more, held = L.force.takes()
		local reach = (C.slam_near + (C.slam_far - C.slam_near) * p.k) * L.combo.wide() * more
		local on = along(at, p.way, 0.25 * reach * math.cos(math.rad(p.lean or 90)))
		if (p.lean or 90) < 80 and not ray(at, on, 1) then at = on end
		local o = Fx.front(at, reach, (C.slam_least + (C.slam_power - C.slam_least) * p.k) * more, false, nil, nil, E.CFG.slam_lift)
		o.run = Fx.surge.go({ c = c, reach = reach, k = math.min(1, p.k + 0.4 * held), g = g })
		L.combo.stamp(c, reach, o.run)
		L.force.struck(o, reach, o.power, p.v, held)
		L.panes.hit({ c[1], c[2], c[3] + 1.6 }, nil, 0.7 * reach, 4)
		Fx.after(0.12, function() sound("quake", 0.6 + 0.6 * p.k + 0.35 * held, at) end)
		note(string.format("a blow into the ground at %.0f m/s: strength %.2f, %.0f m wide, held %.2f", p.v, p.k, reach, held))
	else Fx.front({ c[1], c[2], c[3] + 1 }, 5 + 5 * k, 0.8, true) end
	hangs(c, g, 5, 1.5, 1.8)
	Fx.after(0.4, function() sound("rubble", 0.7, c) end)
	if sky > 0 then
		if not p.slam then sound("quake", 0.8 + 0.4 * sky, c) end
		if not g.wet and not p.slam then Fx.roll(c, 9, 6 + 5 * sky, 1.1 + 0.5 * sky, 0.9, 0.5) end
		Fx.after(0.16, function() M.ring(q, g, 4.5 + 2 * sky, 1); puffs(q, g, 8, 2.6, 1.7, 0.5) end)
		if not p.slam then Fx.after(0.32, function() Fx.air(c, 16 + 10 * sky, 1.1, 0.5, 2) end) end
		Fx.after(0.95, function() sound("rubble", 0.9, c) end)
		hangs(c, g, 7, 2, 2.8)
	end
end
local function graze(c, q, up, g, p)
	local M = Fx.marks
	local k = clamp((p.v - 20) / 160, 0, 1)
	local hit = clamp(p.vn / 60, 0, 1)
	if g.wet then splash(c, 0.4 + 0.5 * k) end
	if p.vn >= K.crack then Fx.crack(q, up, 1.2 + 0.5 * hit) else M.scuff(q, up, 0.6 + 0.4 * k) end
	sound("landhard", 0.55 + 0.35 * math.max(k, hit), c)
	if k > 0.3 then Fx.after(0.05, function() sound("shove", 0.5 + 0.5 * k, c) end) end
	shake(0.35 + 0.5 * k + 0.6 * hit)
	rumble(0.18, 0.5 + 0.5 * math.max(k, hit))
	Cam.dipv, Cam.kick = (Cam.dipv or 0) - 2 - 1.5 * k - 2.5 * hit, 3 + 5 * k + 3 * hit
	Fx.gust(10 + 6 * k, 1.2)
	Fx.blow(c, 1 + 1.4 * k, 0.6)
	Fx.air(c, 5 + 9 * math.max(k, hit), 0.7, 0.4 + 0.5 * math.max(k, hit), 2)
	puffs(along(q, p.way, 0.4), g, 4 + math.floor(3 * k), 0.5 + 0.5 * k, 0.8 + 0.7 * k, 0.5)
	if p.v > K.hard then Fx.front({ c[1], c[2], c[3] + 1 }, 4 + 4 * k, 0.6, true) end
	if g.hard and p.kind == "furrow" then Fx.bits(c, 4, 2 + 2 * k, 2) end
end

local function quiet()
	if not X.hum then return end
	if L.down and L.down.hum == X.hum then Fx.after(0.1, quiet) else loopStop(X.hum); X.hum = nil end
end

X.touch = function(hit, slam)
	E.Ear.hears(2.5)
	if L.past() then L.throughT = now() + 3 end
	local f = L.flare
	local v, dir = nil, nil
	if f then v, dir = slam and f.v1 or f.v0, f.dir
	else
		local w = Hit.wall
		dir = hit and (w and w.n[3] > 0.5 and along(L.v, w.n, -hit - dot(L.v, w.n)) or { L.v[1], L.v[2], -hit }) or { L.v[1], L.v[2], math.min(L.v[3], -0.5) }
		v = len(dir)
		dir = unit(dir, { 0, 0, -1 })
	end
	local slant = slam and math.deg(math.asin(clamp(-dir[3], 0, 1))) or nil
	local ahead = slam and unit(flat(dir), L.f) or nil
	if slam then dir, v = { 0, 0, -1 }, math.max(v, hit or 0) end
	if (L.tail or 0) > 0 and L.carried then
		local _, _, u = E.bodyAxes(true)
		local d = L.behind(u)
		L.p, Cam.slip, L.tail = plus(L.p, d), plus(Cam.slip or { 0, 0, 0 }, d), 0
	end
	local below = X.under({ L.p[1], L.p[2], L.p[3] + 0.4 }, 3.5) - 0.4
	local stand = L.p[3] - clamp(below, -0.5, 1.5)
	local floor = { L.p[1], L.p[2], stand - 1 }
	local q, up = Fx.under_(floor)
	local p = f and f.plan
	if not p or len(flat(minus(p.q, floor))) > 2.5 or slam and not p.slam then p = X.plan(dir, v, q, up, slam) end
	if slam then p.v, p.vn, p.kind, p.k = v, v, v > K.fierce and "meteor" or "knee", X.force(v) end
	if slam then p.lean, p.way = slant, ahead end
	local fast, real = L.hero ~= nil and not L.hero.tuck, len(flat(L.v))
	L.state.go("hover")
	L.hurt, L.stun, L.stop, L.flare, L.shift = nil, nil, nil, nil, nil
	loopStop(L.roar)
	L.roar = nil
	for n, x in pairs({ hum = 0.1, wind = 0.02 }) do if L[n] then L[n].level = x end end

	if p.slam or p.class > 2 then L.arms.empty("a hard landing") end
	local kind = KIND[p.kind]
	Anim.last.landing = p.side
	local d = { t0 = now(), lay = math.abs(L.a[1]) + math.abs(L.a[2]), kind = p.kind, plan = p, from = L.p[3], stand = stand, way = p.way, yaw = L.yaw, v = 0, over = 0, k = 7, path = 0, mark = 0, step = 0, slip = Cam.slip and Cam.slip[3] or 0, hard = p.slam or p.class > 2 }
	local b = Anim.body
	local blend = b and (b.c.id == "slam" or b.c.id == "slamgo" or b.c.id == "slaml" or b.c.id == "slamin") and (now() - b.t < 1 and 0.22 or 0.14)
		or f and 0.13 or fast and 0.17 or L.eyes.o and 0.2 or p.class > 2 and 0.08 or 0.18
	if kind.slide then
		d.phase, d.v, d.k = "i", p.s0, p.k
		d.name = function(x) return kind.slide .. x .. (kind.slide == "slideb" and "" or p.side) end
		d.yaw = yawOf(p.way) + (kind.slide == "slideb" and PI or 0)
		act(d.name("i"), blend)
		d.over = math.max(0, math.min(real, p.vt) - p.s0)
	else
		local id = kind.clips[1]
		if p.kind == "toe" and ready("landtoe") then
			local now_ = b and b.c.id
			if now_ == "reach2" or now_ == "down2" then id = Anim.pick("touch1", "touch2")
			elseif now_ == "reach" or now_ == "down" then id = Anim.pick("landtoe", "touch3")
			else id = Anim.pick("touch2", "landtoe", "touch1", "touch3") end
		elseif p.kind == "knee" then id = Anim.pick("hero1", "hero2", "hero3")
		elseif p.kind == "run" then id = Anim.pick("landrush", "landrush2")
		elseif p.kind == "stride" then id = Anim.pick("landstep", "landstep2", "landturn")
		elseif p.kind == "squat" then id = Anim.pick("landsquat", "landsquat2")
		elseif p.kind == "brake" then id = Anim.pick("slide1", "slide2") end
		if p.kind == "side" and ready("landsidel") then id = p.turn > 0 and "landsidel" or "landsider" end
		if not ready(id) then id = ready(kind.clips[1]) and kind.clips[1] or kind.clips[2] or id end
		if kind.goes then
			d.yaw, d.v, d.k = yawOf(p.way), clamp(real * 0.55 - 1.5, 0, p.kind == "roll" and 6 or 9), 2.6
		else d.v, d.k = clamp(real * 0.6, 0, p.class > 2 and 8 or 4), p.class > 2 and 5 or 7 end
		d.over = 0
		if p.kind == "walk" then d.v, d.k = 1.6, 1.2 end
		act(id, blend)
	end
	if not Anim.body then d.phase = nil end
	d.c = Anim.body and Anim.body.c or Anim.of("land1")
	d.run = kind.moves
	d.free = kind.free or 0.4
	if d.c.id == "hero2" then d.free = d.free + 0.25 end
	if BTN.gun then d.armed, d.out, d.phase = true, d.t0, nil end
	L.state.go("land", d)
	Anim.cast = nil
	L.move.lead("land", scale(d.way, d.v + d.over))

	local side = { math.cos(L.yaw), math.sin(L.yaw), 0 }
	local g = p.g
	if p.kind == "brake" then graze(floor, q, up, g, p)
	elseif kind.slide then
		graze(floor, q, up, g, p)
		d.hum = loopStart("skid", 1)
		note("heard: skid, as long as they slide")
		d.hum.level = 0.05
		loopStop(X.hum)
		X.hum = d.hum
		Fx.after(0.1, quiet)
	elseif p.kind == "roll" then
		light(floor, q, up, g, 1, side)
		sound("landhard", 0.45, floor)
		for i, x in ipairs({ 0.24, 0.42 }) do Fx.after(x, function()
			if L.down ~= d then return end
			local at = { L.p[1], L.p[2], d.stand - 0.95 }
			sound(i == 1 and "body" or "touch", 0.5, at)
			Fx.marks.dust(at, 0.9, 0.55, g)
			Fx.marks.scuff({ at[1], at[2], at[3] - 0.05 }, { 0, 0, 1 }, 0.5)
			rumble(0.1, 0.5 - 0.15 * i)
			shake(0.2)
		end) end
	elseif p.slam or p.class > 2 then blow(floor, q, up, g, p)
	else light(floor, q, up, g, clamp((p.v - 1) / (p.slant == 3 and 14 or 18), 0, 1), side) end
	L.crowd.event((p.slam or v >= K.hard) and "slam" or "land", floor, p.slam and 32 or 14 + 3 * p.class)
	note(string.format("landing %.0f m/s, %.0f deg to the ground: %s, %s, %.0f m free%s", v, p.angle, p.kind, d.c.id, math.min(p.free or 0, 99), p.even and "" or ", uneven"))
end

local function trail(d, s, g, q, up)
	local M, way = Fx.marks, unit(flat(L.v), d.way)
	local side = { way[2], -way[1], 0 }
	local h = d.gap * 1.45
	local wide = d.kind == "furrow" and 0.3 or d.kind == "skid" and 0.13 or 0.19
	for i = -1, 1, 2 do
		local at = along(q, side, i * (d.kind == "backskid" and 0.25 or 0.13))
		Fx.smear(at, up, way, wide, h, 24, g.soft and 0.55 or 0.36)
		if g.soft and d.kind ~= "skid" then Fx.smear(along(at, side, i * wide * 0.8), up, way, wide * 0.6, h, 20, 0.3, "light") end
	end
	if d.kind ~= "skid" and s > 12 then
		for i = -1, 1, 2 do M.dust(along(along(q, side, i * (0.5 + 0.006 * s)), way, -0.3), 0.6 + 0.022 * s, 0.5, g) end
	end
	M.dust(along(q, way, 0.3), clamp(0.45 + 0.03 * s, 0.4, 2.2), 0.55, g)
	if g.wet then dust(along({ q[1], q[2], q[3] + 0.25 }, side, d.step % 2 == 0 and 0.6 or -0.6), 0.6 + 0.02 * s, 1, 0.3) end
	d.step = d.step + 1
end
local function next_(d, x, blend)
	d.phase = x
	act(x == "u" and "slidemu" .. d.plan.side or d.name(x), blend)
	d.c = Anim.body and Anim.body.c or d.c
	if x == "o" or x == "u" then d.t1 = now(); loopStop(d.hum); X.hum = X.hum ~= d.hum and X.hum or nil; d.hum = nil end
	if x == "u" then d.run = true; sound("step", 0.7, L.p) end
end
X.steps = function(d) return d.out ~= nil or not d.phase and now() - d.t0 > math.max(d.free - 0.2, 0.15) or (d.phase == "g" or d.phase == "u") and bodyAge() > d.c.s - 0.45 end
X.tick = function(cam, dt)
	local d, t = L.down, now()
	local age = t - d.t0
	local ip = E.stick(cam)
	L.ip = ip
	local walks = len(ip) > 0.3
	if BTN.fast.hit then d.fast = true end
	if BTN.fast.hit and BTN.jump.down and age > 0.25 and not d.out then
		L.p[3] = d.stand
		L.spring(cam, walks and unit(flat(ip)) or unit(flat(cam.f), L.f))
		return
	end
	local clip, goes = bodyAge(), KIND[d.kind].goes
	if BTN.jump.hit and age > 0.3 then d.jump = t end
	local up = d.jump ~= nil and t - d.jump < 2.2
	local on = walks and dot(unit(flat(ip)), d.way) > 0.2
	if not d.out then
		local over, blend = age > math.max(d.c.s - 0.32, 0.4), 0.5
		if d.phase == "i" or d.phase == "h" then
			over = false
			local s = d.v + d.over
			if d.phase == "i" and clip > d.c.s - 0.04 then next_(d, "h", 0.12) end
			if age > 0.3 and on and s < K.run_on and d.kind ~= "backskid" and ready("slidemul") then next_(d, "u", 0.16)
			elseif age > 0.3 and (s < 1.85 or up and s < K.run_on) then next_(d, "o", 0.16) end
		elseif d.phase then
			if d.phase == "o" and not walks and not up then blend = 0.5 else blend = 0.3 end
			over = clip > d.c.s - (blend > 0.4 and 0.32 or 0.05) or d.phase == "o" and clip > (up and 0.3 or 0.5) and (walks or up)
			if d.phase == "u" then blend = 0.2 end
			if d.phase == "g" then over, blend = clip > d.c.s - 0.1 or not walks and clip > 0.25 or up, 0.22 end
		elseif age > (d.fast and not KIND[d.kind].low and math.min(d.free, 0.3) or d.free) and (walks or up or d.fast or d.kind == "walk") then over = true; blend = d.run and 0.25 or walks and 0.22 or 0.3 end
		if over and walks and not up and not d.phase and d.v + d.over < 2 and d.kind ~= "back" and d.kind ~= "side" and (goes or dot(unit(flat(ip)), L.f) > 0.3) then
			local left = LEFT[d.c.id .. (d.c.woman and "_f" or "")]
			local id = ONWARD[(d.fast or len(ip) > 0.8) and "run" or "walk"][(left == true or left and clip < left) and "l" or "r"]
			if ready(id) then
				act(id, KIND[d.kind].low and 0.2 or 0.16)
				d.c, d.phase, d.run, over = Anim.body and Anim.body.c or d.c, "g", true, false
				if not goes and d.v + d.over < 2.5 then d.way = unit(flat(ip)) end
				sound("step", 0.5, L.p)
			end
		end
		if over then
			d.out = t
			if d.phase == "g" and walks then d.v = math.max(d.v, string.sub(d.c.id, 1, 7) == "landjog" and 2.4 or 1.3) end
			if walks and not goes and not d.phase and d.v + d.over < 2.5 then d.way = unit(flat(ip)) end
			bodyStop(blend)
		end
	end
	d.v, d.over = d.v * math.exp(-(goes and on and not d.phase and d.kind ~= "brake" and d.path + (d.v + d.over) * 0.9 + (d.kind == "roll" and 1.7 or 0) < (d.plan.free or 0) and math.min(d.k, 1.1) or d.k) * dt), d.over * math.exp(-9 * dt)
	if walks and (goes or d.out or d.phase == "u" or d.phase == "o" or d.phase == "g") then
		local a = wrap(yawOf(ip) - yawOf(d.way)) * ease(5, dt)
		d.way = unit({ d.way[1] * math.cos(a) - d.way[2] * math.sin(a), d.way[2] * math.cos(a) + d.way[1] * math.sin(a), 0 }, d.way)
		d.yaw = d.out and not goes and not d.phase and yawOf(ip) or yawOf(d.way) + (d.kind == "backskid" and PI or 0)
	elseif walks and (d.phase == "i" or d.phase == "h") then
		local a = clamp(wrap(yawOf(ip) - yawOf(d.way)), -0.8, 0.8) * dt
		d.way = unit({ d.way[1] * math.cos(a) - d.way[2] * math.sin(a), d.way[2] * math.cos(a) + d.way[1] * math.sin(a), 0 }, d.way)
		d.yaw = yawOf(d.way) + (d.kind == "backskid" and PI or 0)
		if not on then d.v = d.v * math.exp(-1.6 * dt) end
	end
	if d.phase == "u" then d.v = math.max(d.v, 2.4) end
	if d.phase == "g" and not d.out then d.v = d.v * math.exp(-7 * dt) end
	if d.out and walks and d.kind ~= "backskid" then d.v = d.v + math.max((d.fast and 4.2 or d.kind == "walk" and 2.2 or (goes or d.phase and not (d.phase == "g" and string.sub(d.c.id, 1, 8) == "landwalk")) and 4.2 or 1.6) * (on and 1 or 0.3) - d.v, 0) * ease(7, dt) elseif d.out then d.v = d.v * math.exp(-8 * dt) end
	L.move.lead("land", scale(d.way, d.v + d.over))
	local turn = clamp(wrap(d.yaw - L.yaw) * ease(16, dt), -10.5 * dt, 10.5 * dt)
	E.face(L.yaw + turn)
	local was, before = L.p, d.v + d.over
	Hit.wall = nil
	local at, hit = E.slide(L.p, plus(scale(L.v, dt), Anim.step()), true)
	L.p = at
	if before > 6 then Hit.people(was) end
	if hit > 4 and before > 4 and Hit.wall and Hit.wall.n[3] < 0.5 then
		d.v, d.over = math.min(len(flat(L.v)), d.v), 0
		sound("body", clamp(hit / 14, 0.4, 1), L.p)
		sound("landhard", clamp(hit / 40, 0.2, 0.8), L.p)
		dust(Hit.wall.at, clamp(hit * 0.06, 0.4, 1.8))
		shake(clamp(hit / 30, 0.15, 1.2))
		rumble(0.16, clamp(hit / 20, 0.3, 1))
	end
	local s = d.v + d.over
	d.path = d.path + len(flat(minus(L.p, was)))
	d.gap = math.max(0.4, s * 0.05)
	local grinds = d.phase == "i" or d.phase == "h" or not d.phase and d.hard and d.kind ~= "roll" and s > 1.5
	if (grinds or goes and s > 3) and s > 1.2 and d.path > d.mark + d.gap then
		d.mark = d.path
		local q, up = Fx.under_({ L.p[1], L.p[2], d.stand - 1 })
		local g = Fx.marks.ground(q, up, SOLID)
		if grinds then trail(d, s, g, q, up) else Fx.marks.dust(q, 0.4 + 0.04 * s, 0.45, g) end
		rumble(0.09, clamp(0.12 + 0.02 * s, 0, 0.7))
		if s > 14 then shake(clamp(s * 0.005, 0, 0.35)) end
		if d.hum then d.dull = g.wet and 0.35 or g.soft and 0.75 or 1 end
	end
	if d.hum then d.hum.level = clamp(s / 30, 0.04, 1.3) * (d.dull or 1) end
	local under = X.under({ L.p[1], L.p[2], d.stand + 0.4 }, 3) - 0.4
	d.empty = under > 0.9 and (d.empty or t) or nil
	if under > 0.9 and (s > 1.5 or not d.hard or d.phase or d.kind == "roll" or t - d.empty > 0.15) or drowns({ L.p[1], L.p[2], d.stand - 1 }, 0.9) then
		L.move.rise("land", 0); L.p[3] = d.stand
		L.state.go("hover")
		L.t0 = t
		return
	end
	if under < 0.9 then local most = math.max(6, 1.2 * s) * dt; d.stand = d.stand - clamp(under, -most, most) end
	local lies = d.lay > 0.35 and not d.hard and not d.phase
	local down = smooth(age / (d.hard and 0.06 or lies and 0.22 or 0.12))
	L.p[3] = d.from + (d.stand - d.from) * down
	if Cam.slip then Cam.slip[3] = d.slip * (1 - down) end
	L.at = nil
	E.spring(L.a, L.av, { 0, 0, 0 }, d.phase and 420 or d.hard and 700 or lies and 130 or 260, lies and 0.8 or 1, dt)
	L.turnOver(dt)
	E.place()
	if d.out and t >= (Anim.home or 0) and (not d.armed or down >= 1) then
		L.p[3] = d.stand
		E.land(d.hard and "hero landing" or "on the ground")
	end
end
return X
end
