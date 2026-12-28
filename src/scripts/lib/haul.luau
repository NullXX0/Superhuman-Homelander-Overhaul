-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt



return function(E)
local L, CFG, Hit, Tk, BTN, Anim, S = E.L, E.CFG, E.Hit, E.Tk, E.BTN, E.Anim, E.S
local call, now, log, me = E.call, E.now, E.log, E.me
local clamp, smooth, ease, len, unit, scale, along, plus, minus, mix, dot, cross, flat, wrap, yawOf = E.clamp, E.smooth, E.ease, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.dot, E.cross, E.flat, E.wrap, E.yawOf
local exists, coords, ray, SOLID, sound, rumble, shake, dust, act, bodyIs, bodyBusy, pad, key = E.exists, E.coords, E.ray, E.SOLID, E.sound, E.rumble, E.shake, E.dust, E.act, E.bodyIs, E.bodyBusy, E.pad, E.key
local C = CFG.haul
local X = { said = 0, low = {} }
local TOUCH, OVER, OPEN = 0.17, 0.55, 0.33
local PULL, REACH = 8, 14
local WAYS = {
	two = { take = "vtake", hold = "vhold", fly = "vfly", throw = "vthrow", from = TOUCH, at = OVER, out = OPEN, wind = 0.20, high = 1.02, palm = 0.08 },
	one = { take = "vonein", hold = "vone", fly = "vonef", throw = "voneth", from = 0, at = 0.40, out = 0.20, wind = 0.10, high = 1.02, palm = 0.09, right = true },
	back = { take = "vbackin", hold = "vback", fly = "vbackf", throw = "vbackth", from = 0, at = 0.45, out = 0.28, wind = 0.14, high = 0.70, palm = 0.09 },
}
local BIG = 9
local AHEAD, CHEST = 0.65, 0.37
local LYING = 1.2
local SHOVE = 0.42

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: held over the head, " .. string.format(...)) end end
local function has(w) for _, k in ipairs({ "take", "hold", "fly", "throw" }) do if not E.CLIPS[w[k]] or not Anim.of(w[k]).ready then return false end end return true end
local function ready() return C.on and has(WAYS.two) end
local function chooses(o)
	local l, name = o.long, "two"
	X.turn = (X.turn or 0) + 1
	if l < 3 then name = "one"
	elseif l < 5.6 then name = X.turn % 3 == 0 and "one" or "two"
	elseif l < BIG then name = X.turn % 2 == 0 and "back" or "two"
	else name = "back" end
	if not has(WAYS[name]) then name = "two" end
	o.way_, o.how_ = WAYS[name], name
end

X.fits = function(e)
	if not ready() or not exists(e) then return false end
	if X.low[e] then if now() < X.low[e] then return false end X.low[e] = nil end
	if not L.deep.on then
		local w = E.waterUnder(coords(e))
		if w and w < -2.5 and call("ENTITY::IS_ENTITY_IN_WATER", "h->b", e) == true then return false end
	end
	local k = Hit.sort(e)
	if not k or k.kind ~= "car" or Hit.saint(e) then return false end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	if pop == 7 or pop == 8 and not Hit.lone(e) then return false end
	return not Tk.grip.train(e)
end
X.top = function(e, p) return { p[1], p[2], p[3] + 0.6 } end
local function box(o)
	local m = o.m
	if not m.half then
		local s = { e = m.e }
		Tk.middle(s)
		m.half, m.heart = s.half, s.mid
		m.ax = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
	end
	m.p = coords(m.e) or m.p
	Tk.bulk.look(m)
	return plus(m.p, m.mid)
end
local function wide(m, n) return m.half[1] * math.abs(dot(m.ax[1], n)) + m.half[2] * math.abs(dot(m.ax[2], n)) + m.half[3] * math.abs(dot(m.ax[3], n)) end
local function side(o, c)
	local m, d = o.m, minus(L.p, c)
	local best, far, s = 1, -1e9, 1
	for i = 1, 2 do
		local l = dot(d, m.ax[i])
		if math.abs(l) - m.half[i] > far then best, far, s = i, math.abs(l) - m.half[i], l < 0 and -1 or 1 end
	end
	if o.face then best, s = o.face[1], o.face[2] else o.face = { best, s } end
	local other = 3 - best
	local n = unit(flat(scale(m.ax[best], s)), L.f)
	local room = math.max(m.half[other] - 0.7, 0)
	local q = along(along(c, m.ax[best], s * m.half[best]), m.ax[other], clamp(dot(d, m.ax[other]), -room, room))
	local tall = wide(m, { 0, 0, 1 })
	local out = L.hero and o.passes and LYING or AHEAD
	local z = clamp(L.p[3], c[3] - 0.5 * tall, c[3] + tall - CHEST - 0.15)
	if L.hero and o.passes then z = math.min(z, c[3] + 0.15) end
	z = math.min(math.max(z, c[3] - tall + 0.8), c[3] + tall - 0.1)
	local w = E.waterUnder({ q[1], q[2], math.max(z, L.p[3]) })
	local wc = E.waterUnder(c)
	if w and not L.deep.on and wc and wc > -1 - tall then z = math.max(z, math.max(z, L.p[3]) - w + 0.2) end
	local g = ray({ q[1] + n[1] * out, q[2] + n[2] * out, c[3] + tall }, { q[1] + n[1] * out, q[2] + n[2] * out, c[3] - tall - 2 }, 1)
	if g then z = math.max(z, g[3] + 1.02) end
	return { q[1] + n[1] * out, q[2] + n[2] * out, z }, scale(n, -1)
end

local SPOTS = { { 0, 0 }, { 0.28, 0 }, { -0.28, 0 }, { 0, 0.28 }, { 0, -0.28 } }
local STEP, WIDE = 0.1, 4
local FLOOR = 0.15
local function rolls(e)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	return model ~= nil and call("VEHICLE::IS_THIS_MODEL_A_CAR", "u64->b", model) == true
end
local looked
local function under(o, k)
	local c = plus(k.p, k.mid)
	local s = o.flip and 1 or -1
	local dn, long = scale(k.ax[3], s), k.half[1] > k.half[2] and 1 or 2
	local function deep(a, b)
		local q = along(along(c, k.ax[1], a), k.ax[2], b)
		local p, _, _, e = ray(along(q, dn, k.half[3] + 0.6), along(q, dn, -k.half[3]), 2 + 4)
		return p and e == k.e and dot(minus(p, c), dn) or nil
	end
	local best, at, low = 99, nil, nil
	for _, x in ipairs({ 0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 2, -2, 3, -3 }) do
		if math.abs(x) < 0.8 * k.half[long] and (best > 90 or math.abs(x) < 1.3) then
			local most, least, n = -99, 99, 0
			for _, w in ipairs(SPOTS) do
				local d = deep((long == 1 and x or 0) + w[1], (long == 2 and x or 0) + w[2])
				if d then most, least, n = math.max(most, d), math.min(least, d), n + 1 end
			end
			local bad = n > 0 and (most - least) + 0.08 * math.abs(x) + 0.1 * (5 - n)
			if bad and bad < best then best, at, low = bad, x, most end
		end
	end
	local wheels = not o.flip and rolls(k.e)
	if not at then return { 0, 0, s * (k.half[3] - (wheels and FLOOR or 0)) }, wheels and FLOOR or nil end
	o.blind = nil
	if wheels and k.half[3] - low < 0.05 then
		o.map, o.blind = nil, true
		say("no floor is seen under it, only its box: %.2f m over the wheels then", FLOOR)
		return { 0, 0, s * (k.half[3] - FLOOR) }, FLOOR
	end
	local g = { 0, 0, s * low }
	g[long] = at
	o.map = {}
	for a = -WIDE, WIDE do
		o.map[a] = {}
		for b = -WIDE, WIDE do o.map[a][b] = deep(g[1] + a * STEP, g[2] + b * STEP) or low end
	end
	return g, k.half[3] - low
end
local BELLY = {}
looked = under
under = function(o, k)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", k.e)
	local key = model and model .. (o.flip and "-" or "+")
	local m = key and BELLY[key]
	if not m then
		o.map, o.blind = nil, nil
		local g, gear = looked(o, k)
		m = { g = g, gear = gear, map = o.map, blind = o.blind }
		if key and o.map and len(minus(k.p, L.p)) < 12 then BELLY[key] = m end
	end
	o.map, o.blind = m.map, m.blind
	return { m.g[1], m.g[2], m.g[3] }, m.gear
end
local function depth(o, a, b)
	local m = o.map
	if not m then return math.abs(o.grip[3]) end
	a, b = clamp(a / STEP, -WIDE, WIDE - 0.001), clamp(b / STEP, -WIDE, WIDE - 0.001)
	local i, j = math.floor(a), math.floor(b)
	local x, y = a - i, b - j
	return (m[i][j] * (1 - x) + m[i + 1][j] * x) * (1 - y) + (m[i][j + 1] * (1 - x) + m[i + 1][j + 1] * x) * y
end

local function below(o, p)
	local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", o.e, p[1], p[2], p[3])
	if not x then return nil end
	local q = minus({ x, y, z }, o.m.heart)
	local a, b = q[1] - o.grip[1], q[2] - o.grip[2]
	if math.abs(a) > WIDE * STEP + 0.12 or math.abs(b) > WIDE * STEP + 0.12 then return nil end
	return (o.flip and 1 or -1) * q[3] - depth(o, a, b)
end

local function flies(o, c)
	local m = o.m
	if o.long < 3 or m.ax[3][3] < 0.7 then return false end
	local v, free = E.velocity(o.e), wide(m, { 0, 0, 1 }) + 3.5
	if v and v[3] < -8 then return false end
	local w = E.waterUnder(c)
	return not (w and w > -0.5 and w < free) and not ray(c, { c[1], c[2], c[3] - free }, 1 + 16, o.e)
end
local function belly(o)
	local m, c = o.m, box(o)
	if not o.asked and len(minus(c, L.p)) < 40 + 0.5 * o.long then o.asked = true; o.grip, o.gear = under(o, m) end
	local g = o.grip or { 0, 0, -m.half[3] }
	local nose = unit(flat(m.ax[2]), L.f)
	local q = along(along(along(c, m.ax[1], g[1]), m.ax[2], g[2]), m.ax[3], g[3])
	q = along(q, nose, -0.06)
	return { q[1], q[2], q[3] - o.way_.high - o.way_.palm }, nose, c
end
local function behind(o)
	local hip, nose, c = belly(o)
	local m, d, r = o.m, minus(L.p, c), { nose[2], -nose[1], 0 }
	local w, h = wide(m, r), wide(m, { 0, 0, 1 })
	if d[3] > -h - 0.5 and dot(d, nose) > dot(minus(hip, c), nose) - 4 and math.abs(dot(d, r)) < w + 3 then
		local s = dot(d, r) < 0 and -1 or 1
		local q = along(along(c, r, s * (w + 5)), nose, clamp(dot(d, nose), -0.5 * o.long, 0.5 * o.long))
		return { q[1], q[2], c[3] - h - 3 }, false, nose
	end
	local q = along(hip, nose, -6)
	return { q[1], q[2], q[3] - 2.2 }, true, nose
end
local function part(o, k) if o.air and not o.downT then return k * (2 - k) end return smooth(k) end
X.sails = function(dt)
	local o = X.o
	if not o or not o.air or o.at ~= "hold" or o.upT or not o.C or dt <= 0 then return false end
	o.C = along(o.C, o.vel, dt)
	local e = part(o, clamp((now() - o.holdT) / o.s, 0, 1))
	local v = scale(minus(minus(o.C, mix(o.rel, o.over, e)), L.p), 1 / dt)
	L.move.lead("haul", len(v) > 250 and scale(unit(v), 250) or v)
	X.under = true
	return true
end
X.looks = function(ip, look)
	local o = X.o
	if not o or o.at ~= "hold" or L.hero then return nil end
	if o.windT or o.outT then return flat(look), 5 end
	if o.nose and not o.upT then return o.nose, 4 end
	return len(ip) > 0.3 and L.drive.faces(ip, { f = look }) or L.f, clamp(11 / o.long, 0.35, 2.6)
end

local function gone(o, why, how, cam)
	if X.o ~= o then return end
	X.o, X.thrown = nil, o.way_ and o.way_.throw or nil
	if how then X.last, X.lastT = o.m.e, now() end
	local m, g = o.m, E.H()
	local e = m.e
	if o.tied and exists(e) then
		if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", e) == true then call("ENTITY::DETACH_ENTITY", "h,b,b->", e, true, true) end
		if not how and not o.downT and o.c and now() - o.holdT > 0.5 * o.s then
			local dir = X.free(o)
			if dir then
				local c = along(L.p, dir, o.w + 0.9)
				local q = ray({ c[1], c[2], o.c[3] + 0.5 }, { c[1], c[2], o.c[3] - o.h - 60 }, SOLID, e)
				c[3] = math.max(o.c[3], q and q[3] + o.h + 0.05 or o.c[3])
				E.setCoords(e, minus(c, m.mid))
			end
		end
		call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, true, true, false)
		m.p = coords(e) or m.p
		E.setVelocity(e, L.v)
	end
	if o.at ~= "hold" then Hit.mine[e] = nil
	elseif g and g == o.g then
		m.v, m.phase, m.deaf = L.v, "hold", nil
		g.haul, g.windT, g.goal, g.many = nil, now(), nil, 1
		if exists(e) and how == "throw" and cam then E.shoot(cam, L.p, m, nil, 1.15 + 0.9 * (o.k or 0))
		elseif exists(e) and how == "down" and cam then E.shoot(cam, L.p, m, { dir = unit({ L.f[1] * o.out, L.f[2] * o.out, -1 }), k = 1.3 + 0.7 * (o.k or 0) })
		else g.windT = nil; Tk.putDown(m) end
	end
	say("%s after %.1f s%s", why, now() - o.t0, o.at == "hold" and string.format(", %.0f m/s at most, one palm %.1f cm lower under it than the other at most", o.top or 0, 100 * (o.gapM or 0)) .. L.skin.tells(o) or ", never in the hands")
end
X.free = function(o)
	local f = L.hero and unit(flat(L.v), L.f) or L.f
	local r = { f[2], -f[1], 0 }
	for _, d in ipairs({ f, r, scale(r, -1), scale(f, -1) }) do
		o.w = wide(o.m, d)
		local far, shut = 2 * o.w + 0.75, false
		for _, z in ipairs({ 0.3, o.c and o.c[3] - L.p[3] or 1.5 }) do
			local a = { L.p[1], L.p[2], L.p[3] + z }
			if ray(a, along(a, d, far), SOLID, o.m.e) then shut = true; break end
		end
		if not shut then return d end
	end
	return nil
end
X.off = function(why) if X.o then gone(X.o, type(why) == "string" and why or "off") end X.mute = nil end

X.begins = function(e, way)
	if X.o or not X.fits(e) then return false end
	local t, h = now(), L.hero
	if L.pin.o then return false end
	if coords(e) then
		local o = { m = { e = e, p = coords(e) } }
		local c = box(o)
		local tall = wide(o.m, { 0, 0, 1 })
		if ray(c, { c[1], c[2], c[3] + tall + math.max(2 * tall, 1) + 2.2 }, SOLID, e) then X.low[e] = t + 2; say("no room over a machine %.0f m away", len(minus(c, L.p))); return false end
	end
	if E.H() then local all = E.H().list; for i = #all, 1, -1 do all[i].stuck = t; Tk.putDown(all[i]) end end
	local o = { e = e, m = { e = e, p = coords(e) }, t0 = t, at = "take", shutT = t + 99, raw = { true, true, true }, asks = {} }
	if not o.m.p then return false end
	local c = box(o)
	o.long = 2 * math.max(o.m.half[1], o.m.half[2])
	o.far = len(minus(c, L.p))
	chooses(o)
	o.air = flies(o, c)
	o.passes = h ~= nil and not o.air and o.long < 8 and L.chase.passes(c, way)
	if h and not o.passes then E.heroOff() end
	if BTN.gun then L.arms.empty("something big in the hands") end
	X.o, X.mute = o, true
	L.pass.off()
	Hit.mine[e] = true
	if o.passes then L.chase.aims(o, c)
	else
		L.chase.starts(o, o.air and {} or way, o.passes and L.v or scale(L.v, math.min(1, 120 / math.max(len(L.v), 1))))
		if o.far - 0.5 * o.long > PULL + 2 and Anim.of("frush").ready then o.rush = true; act("frush", 0.09); L.bend.pulse(-0.06, 0.05, 0.25) end
	end
	sound("whoosh", 0.7, L.p)
	rumble(0.05, 0.15)
	say("a machine of %.1f m, %.0f m away, by way of %s%s", o.long, o.far, o.how_, o.passes and string.format(", in passing at %.0f m/s", h.speed) or o.air and ", it flies: in under it from behind" or "")
	return true
end
local shuts
X.from = function(k)
	local e, g, t = k.e, E.H(), now()
	if X.o or not g or not ready() or not exists(e) or L.pin.o then return false end
	local function no(why) say("%s: it stays in the telekinesis", why); return false end
	if k.rail or Tk.grip.train(e) then return no("it runs on rails") end
	if Hit.saint(e) then return no("somebody of a story sits in it") end
	local o = { e = e, m = { e = e, p = coords(e) }, t0 = t, at = "take", shutT = t, raw = { true, true, true }, asks = {}, v0 = 0 }
	if not o.m.p then return false end
	local c = box(o)
	o.long = 2 * math.max(o.m.half[1], o.m.half[2])
	o.far = len(minus(c, L.p))
	local gap, tall = len(minus(side(o, c), L.p)), wide(o.m, { 0, 0, 1 })
	if gap > REACH then return no(string.format("%.0f m to its side", gap)) end
	if ray(L.p, { L.p[1], L.p[2], L.p[3] + 2 * tall + 2 }, SOLID, e) then return no("no room over the head") end
	for i = #g.list, 1, -1 do if g.list[i] ~= k then Tk.putDown(g.list[i]) end end
	if E.H() ~= g then return false end
	chooses(o)
	k.deaf, k.hush, k.stuck, k.caught = nil, nil, nil, nil
	X.o, X.mute = o, true
	L.pass.off()
	S.throw, S.miss = nil, nil
	say("a machine of %.1f m out of the telekinesis, by way of %s", o.long, o.how_)
	shuts(o, t, k)
	return true
end
shuts = function(o, t, k)
	local m = o.m
	local hip, nose = nil, nil
	if o.air then hip, nose = belly(o) end
	local gap = len(minus(hip or side(o, box(o)), L.p))
	local own = E.velocity(o.e) or { 0, 0, 0 }
	if gap > math.max(REACH, PULL + 0.12 * (o.v0 or 0)) + 0.1 * len(L.v) + 0.5 then gone(o, string.format("the hands closed on air, %.1f m", gap)); return end
	if not k then
		Hit.mine[m.e] = nil
		E.takeEntity(m.e, "car", L.p, 1, 0)
	end
	local g = E.H()
	if not g or not g.list[1] or g.list[1].e ~= m.e then o.at = "lost"; gone(o, "it would not come"); return end
	k = g.list[1]
	Tk.bulk.tame(k)
	k.brake, k.half, k.heart, k.ax, k.phase = nil, k.half or m.half, k.heart or m.heart, k.ax or m.ax, "hold"
	g.haul, o.g, o.m = true, g, k
	local c = box(o)
	o.at, o.holdT, o.tied, o.flip = "hold", t, true, k.ax[3][3] < 0
	o.swift = L.hero ~= nil and o.passes and o.home and { v = o.home.v0 } or nil
	o.rel = minus(c, L.p)
	o.dir = unit(flat(o.rel), L.f)
	o.yaw = yawOf(unit(flat(k.ax[2]), L.f))
	if o.air or o.long >= BIG then o.nose = unit(flat(k.ax[2]), L.f) end
	o.ax0 = { k.ax[1], k.ax[2], k.ax[3] }
	o.raise = o.way_.at - o.way_.from + 0.08
	o.s = o.raise + 0.15 + 0.38 * clamp(0.035 * (o.long - 5), 0, 1.6) + math.min(gap, REACH) / 16
	o.arc = clamp(0.12 * gap, 0.15, 1.2)
	local up = o.gear
	if not o.air or not o.map then o.grip, up = under(o, k) end
	if o.air then
		o.s, o.arc = o.raise + 0.35, 0
		o.vel, o.C, o.over = len(own) > 120 and scale(unit(own), 120) or own, c, minus(c, hip)
	end
	o.gear = up or 0
	say("the palms are for %s, %.1f m along it, it comes %.1f m in %.1f s", up and string.format("its underside, %.2f m over the bottom of its box", up) or "the bottom of its box: no ray met it", o.grip[k.half[1] > k.half[2] and 1 or 2], gap, o.s)
	o.w, o.h = wide(k, o.dir), k.half[3]
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", m.e, false, false, false)
	sound("groan", 0.6, c)
	shake(0.15); rumble(0.25, 0.5)
	if o.swift then
		local q = along(L.p, o.dir, LYING)
		sound("crunch", 0.8, q); sound("hammer", 0.5, q); sound("shove", 0.8, q)
		dust(q, 1.8); dust(along(q, { 0, 0, 1 }, -0.8), 2.2)
		shake(0.35); rumble(0.25, 0.9)
		Hit.glass(m.e, 7)
	end
	if not L.hero and not o.air then L.move.push("haul", along(L.v, { 0, 0, 1 }, 2.4)) end
	L.crowd.event("lift", c, 24, nil, true)
end

local function mute() for _, n in ipairs({ "slam", "fire" }) do BTN[n].hit, BTN[n].down, BTN[n].up = false, false, false end end
local function walls(o, dt)
	local s = len(L.v)
	if s < 1 or not o.c then return end
	local m, dir = o.m, scale(L.v, 1 / s)
	local r = unit({ dir[2], -dir[1], 0 }, L.f)
	local reach, across = wide(m, dir) + 0.4 + s * math.max(0.12, 1.5 * dt), math.max(wide(m, r) - 0.3, 0)
	for i = -1, 1 do
		local a = along(o.c, r, i * across)
		local q, n = ray(a, along(a, dir, reach), SOLID, m.e)
		local into = q and dot(L.v, n) or 0
		if into < -0.5 and n[3] < 0.8 then
			L.move.turn("haul", along(L.v, n, -into))
			local h = L.hero
			if h then local v = L.drive.own(h, L.v, n); h.speed = math.max(len(v), -into > 0.7 * s and 6 or 20); h.dir = unit(v, h.dir); h.wish = h.dir end
			if into < -12 and now() > (o.knockT or 0) then
				o.knockT = now() + 0.6
				sound("crunch", clamp(-into / 60, 0.3, 1), q); dust(q, 1.6); shake(0.3); rumble(0.2, 0.6)
			end
			return
		end
	end
end
local function presses(o, t)
	local rt, y = pad("RT") or E.Pad.vk(1), pad("Y") or key("Z")
	if rt and not o.raw[1] then o.asks.rt = t end
	if y and not o.raw[2] then o.asks.y = t end
	o.raw[1], o.raw[2] = rt, y
	return rt, y
end
local function asked(o, n, t, down)
	local a = o.asks[n]
	if not a or not down and math.max(o.upT - a, a > o.upT and t - a or 0) > CFG.seize.early then return false end
	o.asks[n] = nil
	return true
end
X.first = function(dt)
	if not X.mute then return end
	if not X.o and not (pad("Y") or pad("X") or pad("RT") or key("Z") or key("F") or E.Pad.vk(1)) then X.mute = nil; return end
	mute()
	local o = X.o
	if not o then return end
	if o.at == "hold" then
		if o.air and not o.upT then return end
		if o.long >= BIG and not L.hero and not o.upT and o.c then
			local k = clamp((now() - o.holdT) / o.s, 0, 1)
			local to = scale(o.dir, 0.8 * len(flat(o.rel)) / o.s * 6 * k * (1 - k))
			L.move.lead("haul", { to[1], to[2], L.v[3] })
		end
		if not L.hero and not o.air and o.gear > 0.5 and (not o.upT or now() - o.upT < 1) then
			local need = o.gear + 0.15 - o.way_.high - o.way_.palm - 1 - E.groundUnder(L.p, 8)
			if need > 0.02 then L.move.turn("haul", { L.v[1], L.v[2], math.max(L.v[3], math.min(3 * need, 2.5)) }) end
		end
		walls(o, dt)
		return
	end
	presses(o, now())
	local why = L.chase.calls(o)
	if why then
		if not L.hero then L.chase.coasts(o) end
		gone(o, "not after all, " .. why)
		return
	end
	if L.hero then if not o.passes then gone(o, "off in the fast flight") end return end
	if not exists(o.e) then gone(o, "it is gone from the game"); return end
	local c, t = box(o), now()
	if o.passes then
		o.passes, o.home, o.t0, o.shutT = nil, nil, t, t + 99
		L.chase.starts(o, L.chase.route(L.p, c, o.e) or {}, scale(L.v, math.min(1, 120 / math.max(len(L.v), 1))))
	end
	local v = E.velocity(o.e) or { 0, 0, 0 }
	local goal, dir, last = nil, nil, true
	if o.air then
		goal, last, dir = behind(o)
		if last ~= o.lastone then o.lastone, o.best, o.bestT = last, 1e9, t end
	else goal, dir = side(o, c) end
	local was = L.p
	if not o.last then
		local rest = L.chase.step(o, goal, v, dt)
		local on = scale(o.go or L.v, math.min(1, 40 / math.max(len(o.go or L.v), 1)))
		if not rest then L.move.lead("haul", on); gone(o, "there is no way to it"); return end
		if o.air and last and rest < 2 + 0.05 * o.s then o.v0 = o.s; shuts(o, t); return end
		if not o.air and rest < PULL + 0.12 * o.s then o.last = true; o.came = scale(o.go or { 0, 0, 0 }, math.min(1, 6 / math.max(len(o.go or { 0, 0, 0 }), 1)))
		elseif t - o.t0 > (o.air and 12 or 7) then L.move.lead("haul", on); gone(o, "it is too fast"); return end
	else
		L.move.lead("haul", o.came); o.v0 = o.s
		shuts(o, t)
		return
	end
	o.dir, o.fly = dir, scale(minus(L.p, was), 1 / math.max(dt, 0.004))
	L.move.lead("haul", { 0, 0, 0 })
end
X.flies = function(dt)
	local o, h = X.o, L.hero
	if o and h and o.at == "hold" and o.swift and now() - o.holdT < SHOVE then
		local u = now() - o.holdT
		h.speed = o.swift.v * (1 - 0.45 * smooth(u / 0.07) * (1 - smooth((u - 0.07) / (SHOVE - 0.07))))
		L.move.lead("haul", scale(h.dir, h.speed))
		return true
	end
	if not o or o.at ~= "take" or not o.passes or not h then return false end
	if not exists(o.e) then return false end
	local c, left = box(o), o.home.hitT - now()
	local v = E.velocity(o.e) or { 0, 0, 0 }
	local goal = along(side(o, c), v, math.max(left, 0))
	local how = L.chase.homes(o, goal, dt)
	if how == "here" then o.shutT = now()
	elseif not how then
		local came = scale(L.v, math.min(1, 120 / math.max(len(L.v), 1)))
		E.heroOff()
		o.passes, o.home, o.t0 = nil, nil, now()
		L.chase.starts(o, L.chase.route(L.p, c, o.e) or {}, came)
		return false
	end
	return true
end
X.homing = function()
	local o = X.o
	return o ~= nil and L.hero ~= nil and (o.at == "take" and o.passes == true or o.at == "hold" and o.swift ~= nil and now() - o.holdT < SHOVE)
end

local function hands(right)
	local out = {}
	for i = 1, right and 1 or 2 do
		local n = i == 1 and "SKEL_R_" or "SKEL_L_"
		local a, b = L.bone(n .. "Hand"), L.bone(n .. "Finger20")
		if not a then return nil end
		if b and len(minus(b, a)) > 0.2 then b = nil end
		local function seen(w) local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", me(), w[1], w[2], w[3]); return x and { x, y, z } end
		local w, q = seen(a), b and seen(b)
		if not w or len(w) > 1.6 then return nil end
		local m = q and mix(w, q, 0.7) or w
		out[i] = { m[1], m[2], w[3] }
	end
	return out
end
X.feel = function()
	local o = X.o
	if not o or o.at ~= "hold" then return end
	local q = hands(o.way_.right)
	if q then for i = 1, #q do q[i] = o.hand and o.hand[i] and mix(o.hand[i], q[i], 0.5) or q[i] end; o.hand = q end
	if o.upT and now() - o.upT > 0.3 and not o.windT and not o.outT and not o.downT and not o.blind and len(L.v) < 20 then L.skin.palms(o, o.way_.palm, function(p) return o.map and below(o, p) end) end
end
X.glue = function(p, r, f, u)
	local o = X.o
	if not o or o.at ~= "hold" or not exists(o.m.e) then return end
	local m, t = o.m, now()
	local dt = clamp(t - (o.glueT or t), 0, 0.1)
	o.glueT = t
	local k = clamp((t - o.holdT) / o.s, 0, 1)
	if o.downT then
		k = 1 - clamp((t - o.downT) / o.downS, 0, 1)
		if o.floor then o.rel[3] = math.max(0, o.floor - L.p[3]) end
	end
	local e = part(o, k)
	local go = scale(minus(L.v, o.v or L.v), 1 / math.max(dt, 0.004))
	o.v = L.v
	if len(go) > 40 then go = scale(unit(go), 40) end
	o.go = mix(o.go or { 0, 0, 0 }, go, ease(4, dt))
	local s = len(L.v)
	if L.hero and s > 25 then
		local gap = wrap(yawOf(unit(flat(L.v), L.f)) - o.yaw)
		if math.abs(gap) > 1.6 and o.long < BIG and not o.air then gap = wrap(gap + math.pi) end
		o.yaw = wrap(o.yaw + clamp(gap * ease(4, dt), -3 * dt, 3 * dt))
		o.lookT = nil
	else
		if o.nose and not o.upT then o.lookT = nil end
		o.yaw = wrap(o.yaw + (o.lookT and wrap(L.yaw - o.lookT) or 0))
		o.lookT = L.yaw
	end
	local slow = clamp(5 / math.max(o.long, 5), 0.15, 1)
	local up = unit({ o.go[1] * 0.012 * slow + 0.012 * slow * math.sin(t * 1.1), o.go[2] * 0.012 * slow + 0.012 * slow * math.sin(t * 0.9 + 2), 1 })
	up = unit(along(up, r, -(o.roll or 0)))
	local climb = L.hero and clamp(math.asin(clamp(L.v[3] / math.max(s, 1), -1, 1)), -0.9, 0.9) or 0
	o.climb = (o.climb or 0) + (climb - (o.climb or 0)) * ease(5, dt)
	local nose = { -math.sin(o.yaw), math.cos(o.yaw), 0 }
	if math.abs(o.climb) > 0.01 then
		local way = unit(flat(L.v), nose)
		up = unit(along(scale(up, math.cos(o.climb)), way, -math.sin(o.climb)))
	end
	nose = unit(along(nose, up, -dot(nose, up)), nose)
	local across = cross(nose, up)
	local ay, ax = nose, across
	local top = up
	if o.flip then
		top = scale(up, -1)
		ax = scale(ax, -1)
	end
	local lies = e
	if o.air and not o.downT then lies = o.upT and smooth((t - o.upT) / 1.6) or 0 end
	if lies < 1 then
		local a, b = mix(o.ax0[2], ay, lies), mix(o.ax0[3], top, lies)
		top = unit(b, top); ay = unit(along(a, top, -dot(a, top)), ay); ax = cross(ay, top)
		up = o.flip and scale(top, -1) or top
	end
	local pts, palm = {}, { 0, 0, 0 }
	local n = o.way_.right and 1 or 2
	for i = 1, n do
		local h = { n == 1 and 0.2 or i == 1 and 0.27 or -0.27, 0.05, o.way_.high }
		local q = o.hand and o.hand[i]
		if q then h = mix(h, q, smooth(clamp((q[3] / o.way_.high - 0.5) / 0.4, 0, 1))) end
		pts[i] = along(along(along(along(p, r, h[1]), f, h[2]), u, h[3]), up, o.way_.palm)
		palm = along(palm, pts[i], 1 / n)
	end
	local need, off = {}, 0
	for i = 1, n do
		local d = minus(pts[i], palm)
		need[i] = dot(d, up) + depth(o, dot(d, ax), dot(d, ay))
		off = off + need[i] / n
	end
	if n == 2 and o.map and k >= 1 and not o.downT then
		local apart, more = math.max(math.abs(dot(minus(pts[1], pts[2]), r)), 0.3), need[1] - need[2]
		o.roll = clamp((o.roll or 0) + more / apart * ease(6, dt), -0.09, 0.09)
		off = off + math.max(math.abs(more) - 0.01, 0) / 2
	end
	off = off - (o.trim or 0)
	o.off = o.off and o.off + (off - o.off) * ease(12, dt) or off
	o.gap = math.max(o.off - need[1], n == 2 and o.off - need[2] or 0)
	if o.upT and now() - o.upT > 0.5 and not o.outT and not o.downT then o.gapM = math.max(o.gapM or 0, math.abs(o.gap)) end
	local over = minus(along(along(along(palm, ax, -o.grip[1]), ay, -o.grip[2]), top, (o.flip and -1 or 1) * o.off), L.p)
	o.over = over
	local at = over
	if e < 1 and o.air and not o.downT then at = mix(o.rel, over, e)
	elseif e < 1 then
		local z = math.max(over[3], 1.1 + o.h)
		local a0 = math.atan2(o.rel[3], math.max(len(flat(o.rel)), 0.1))
		local function on(a) local cs, sn = math.max(math.cos(a), 1e-3), math.max(math.sin(a), 1e-3); return scale(along(scale(o.dir, cs), { 0, 0, 1 }, math.sin(a)), math.min((o.w + (o.swift and LYING - 0.2 or 0.5)) / cs, z / sn)) end
		local way = on(a0 + (math.pi / 2 - a0) * e)
		at = plus(way, mix(minus(o.rel, on(a0)), minus(over, { 0, 0, z }), e))
		at[3] = at[3] + (o.arc or 0) * math.sin(math.pi * e)
	end
	local c = plus(L.p, at)
	o.c = c
	local mid = along(along(scale(ax, m.heart[1]), ay, m.heart[2]), top, m.heart[3])
	local q = minus(c, mid)
	m.q, m.p, m.v, m.ax, m.mid = q, q, L.v, { ax, ay, top }, mid
	local function of(v) return { dot(v, r), dot(v, f), dot(v, u) } end
	local d, x, y, z_ = of(minus(q, p)), E.angles(of(ax), of(ay), of(top))
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.e, E.carrier.e, -1, d[1], d[2], d[3], x, y, z_, false, false, false, false, 2)
end

local WIND = 0.24
local function swings(o, at, rate, blend)
	local was, s = Anim.rate, Anim.of(o.way_.throw).s
	Anim.rate, Anim.mix.most = rate, math.max(blend * rate, 0.0015)
	local ok, why = pcall(act, o.way_.throw, blend * rate, clamp(at / s, 0, 0.6), true)
	Anim.rate, Anim.mix.most = was, nil
	if not ok then L.frame.fault("what is over the head", why) end
end
X.tick = function(cam, dt)
	local o, t = X.o, now()
	if not o then return end
	local at = L.state.at
	if not exists(o.e) then gone(o, "it is gone from the game"); return end
	if at ~= "hover" and at ~= "fast" or Hit.drop or L.stun or not L.carried then gone(o, "the body does something else, " .. at); return end
	if o.at == "take" then
		if t >= o.shutT then shuts(o, t) end
		return
	end
	if E.H() ~= o.g then o.at = "lost"; gone(o, "it was taken out of the hands"); return end
	o.top = math.max(o.top or 0, len(L.v))
	if t > (o.spareT or 0) then o.spareT = t + 2; Hit.spare(o.e, 4); Hit.hulk(o.e) end
	local up = t - o.holdT > o.s
	if up and not o.upT then
		o.upT = t
		if o.g.hum then E.loopStop(o.g.hum); o.g.hum = nil end
		sound("arrive", 0.8, o.c); sound("touch", 1, o.c)
		shake(0.3); rumble(0.2, 0.8)
		if not L.hero then L.move.push("haul", along(L.v, { 0, 0, 1 }, -1.6)) end
	end
	local rt, y = presses(o, t)
	local b = BTN.hand
	local new = b.hit
	if new then b.spent = not o.outT end
	if new and not up then o.back_ = true end
	local hit = up and not (o.windT or o.outT or o.downT) and (asked(o, "rt", t, rt) and "throw" or asked(o, "y", t, y) and "down") or nil
	local lets = new or o.back_ or BTN.low.down and not L.hero and L.ground < CFG.seize.feet
	if o.outT then
		if t >= o.outT then gone(o, o.how == "down" and "thrown at the ground" or "thrown", o.how, cam) end
	elseif o.downT then
		if t - o.downT >= o.downS then gone(o, "put down") end
	elseif o.windT and (new or BTN.jump.hit) then
		say("the throw was not meant, after %.1f s", t - o.windT)
		o.windT, o.froze, o.how, o.k, o.asks = nil, nil, nil, nil, {}
		act(L.hero and o.way_.fly or o.way_.hold, 0.2)
	elseif hit then
		o.how, o.windT, o.k = hit, t, 0
		swings(o, 0, o.way_.wind / WIND, 0.1)
		sound("strain", 0.6, L.p); sound("groan", 0.5, o.c)
		rumble(0.1, 0.3)
	elseif o.windT then
		local s = t - o.windT
		o.k = smooth((s - WIND) / 0.9)
		if s >= WIND and t > (o.froze or 0) then o.froze = t + 0.9; swings(o, o.way_.wind, 0.03, 0.05) end
		if s > WIND then rumble(0.05, o.k < 1 and 0.15 + 0.4 * o.k or 0.18) end
		local ready_ = L.hero or s > 0.9 or math.abs(wrap(yawOf(unit(flat(cam.f), L.f)) - L.yaw)) < 0.6
		if s < WIND + 0.04 or not ready_ or o.how == "down" and y or o.how == "throw" and rt then return end
		swings(o, o.way_.wind, 1, 0.05)
		o.outT, o.windT = t + o.way_.out - o.way_.wind, nil
		o.out = clamp((wide(o.m, L.f) + 0.8) / (o.h + 1.5), 1, 2.5)
		sound("whoosh", 0.9, L.p)
	elseif up and lets and not o.windT then
		local dir = X.free(o)
		if not dir then
			if o.noT and t - o.noT > 4 then o.noT = nil end
			if not o.noT then o.noT = t; BTN.no(); say("no room to put it down")
			elseif b.hit or t - o.noT > 1 then gone(o, "let go, though there is no room") end
			return
		end
		o.arc, o.downS = 0, Anim.of(o.way_.throw).s + clamp(0.015 * o.long, 0, 0.3)
		o.downT, o.dir = t, dir
		o.rel = scale(dir, o.w + 0.7)
		local c = plus(L.p, o.rel)
		local q, n = ray({ c[1], c[2], L.p[3] + 1.5 }, { c[1], c[2], L.p[3] - o.h - 3 }, SOLID, o.e)
		o.floor = q and q[3] + o.h + 0.04
		local ax = o.m.ax
		local top = scale(n and n[3] > 0.7 and n or { 0, 0, 1 }, ax[3][3] < 0 and -1 or 1)
		local nose = unit(along(ax[2], top, -dot(ax[2], top)), ax[2])
		o.ax0 = { cross(nose, top), nose, top }
		act(o.way_.throw, 0.12, nil, true)
	end
end
X.lean = function(a)
	local o = X.o
	if not o or o.at ~= "hold" then X.k, X.kT = nil, nil; return a end
	local t = now()
	X.k = math.min((X.k or 0) + 3 * clamp(t - (X.kT or t), 0, 0.05), 1)
	X.kT = t
	return a * (1 - 0.45 * X.k)
end
X.far = function()
	local o = X.o
	return o and o.at == "hold" and (o.long < BIG and clamp(0.5 * o.long + 0.6 * o.h, 1.5, 6) or clamp(3 + 0.09 * o.long, 4, 9)) or 0
end
X.eye = function(p, cam, dt)
	local o = X.o
	local want, k = 0, 0
	if o and o.at == "hold" and o.c then
		local m = o.m
		local d = minus(p, o.c)
		local out = math.max(math.abs(dot(d, m.ax[1])) - m.half[1], math.abs(dot(d, m.ax[2])) - m.half[2]) - 0.6
		k = 1 - smooth(out / (0.12 * o.long + 0.5))
		if k > 0 then
			local floor = L.p[3] + (o.hand and o.hand[1][3] or o.way_.high) - 0.9
			if o.long >= BIG then
				local up = m.ax[3][3] < 0 and -1 or 1
				local z = math.max(math.abs(m.ax[3][3]), 0.5)
				floor = math.min(floor, o.c[3] - (m.half[3] + up * (d[1] * m.ax[3][1] + d[2] * m.ax[3][2])) / z - 0.3)
			end
			want = math.max(p[3] - floor, 0) * k * smooth((now() - o.holdT) / o.s)
		end
	end
	local big = o and o.long >= BIG
	X.low_ = big and want > (X.low_ or 0) and want or (X.low_ or 0) + (want - (X.low_ or 0)) * ease(want > (X.low_ or 0) and 6 or 3, dt)
	if X.low_ < 0.01 and (X.back_ or 0) < 0.01 then return p end
	local z = p[3] - X.low_
	local q = ray(p, { p[1], p[2], z - 0.4 }, SOLID)
	z = q and math.min(math.max(z, q[3] + 0.4), p[3]) or z
	local d = minus(p, L.p)
	local far, side = len(d), len(flat(d))
	local add = big and math.max(math.sqrt(math.max(far * far - (z - L.p[3]) ^ 2, 0)) - side, 0) * k * smooth(X.low_) or 0
	X.back_ = add > (X.back_ or 0) and add or (X.back_ or 0) + (add - (X.back_ or 0)) * ease(3, dt)
	if X.back_ < 0.01 then return { p[1], p[2], z } end
	local a, dir = { L.p[1], L.p[2], z }, side > 0.3 and unit(flat(d)) or scale(unit(flat(cam.f), L.f), -1)
	local r = side + X.back_
	local w = ray(a, along(a, dir, r + 0.25), SOLID)
	if w then r = clamp(len(minus(w, a)) - 0.25, math.min(side, 0.3), r) end
	local e = along(a, dir, r)
	local g = ray({ e[1], e[2], math.max(p[3], z) + 0.1 }, { e[1], e[2], z - 0.4 }, SOLID)
	if g then e[3] = math.min(math.max(z, g[3] + 0.4), p[3]) end
	return e
end
X.turns = function(was, p, cam, dt)
	if was[3] - p[3] < 0.05 and math.abs(X.tilt or 0) < 0.01 then X.tilt = nil; return nil end
	local d = minus({ L.p[1], L.p[2], L.p[3] + 0.4 }, was)
	local at = along(was, cam.f, math.max(dot(d, cam.f), 1))
	local to = minus(at, p)
	local want = math.max(math.atan2(to[3], math.max(len(flat(to)), 0.5)) - cam.rot[1], 0)
	X.tilt = (X.tilt or 0) + clamp((want - (X.tilt or 0)) * ease(9, dt), -1.8 * dt, 1.8 * dt)
	return cam.rot[1] + X.tilt
end
X.pulls = function() return X.o ~= nil and X.o.at == "hold" and not X.o.upT end
X.pose = function(t)
	local o = X.o
	if not o then return X.thrown ~= nil and bodyBusy(X.thrown, 0.2) end
	if o.at == "take" then
		if L.hero and o.passes and o.home and o.home.hitT - t < 0.4 and E.CLIPS.htk then act("htk", 0.2); return true end
		return not L.hero
	end
	if o.windT or o.outT or o.downT then return true end
	if not o.shown then
		if o.s - (t - o.holdT) > o.raise then
			if L.hero then act("htk", 0.18)
			elseif not o.calls then o.calls = true; act("fheavy1", 0.12, nil, true)
			elseif not bodyBusy("fheavy1", 0.2) then act("fheavy", 0.25) end
			return true
		end
		o.shown = true
		act(o.way_.take, 0.16, o.way_.from / Anim.of(o.way_.take).s, true)
	end
	local w = o.way_
	if bodyBusy(w.take, 0.05) then return true end
	if L.hero then act(w.fly, 0.25) else act(w.hold, bodyIs(w.take) and 0.08 or 0.25) end
	return true
end
return X
end
