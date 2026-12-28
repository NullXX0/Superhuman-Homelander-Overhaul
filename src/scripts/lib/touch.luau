-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local call, NOBODY, now, coords, len, minus, me, note, exists, made = E.call, E.NOBODY, E.now, E.coords, E.len, E.minus, E.me, E.note, E.exists, E.made
local modelRadius, isPed, isCar, dimA, dimB, clamp, ray, SOLID, PI = E.modelRadius, E.isPed, E.isCar, E.dimA, E.dimB, E.clamp, E.ray, E.SOLID, E.PI
local knock, setVelocity, velocity, L, CFG, dot, scale, sound, shake = E.knock, E.setVelocity, E.velocity, E.L, E.CFG, E.dot, E.scale, E.sound, E.shake
local rumble, along, push, cross, unit, plus = E.rumble, E.along, E.push, E.cross, E.unit, E.plus

local Tk = {}
local Hit = { fixed = {}, gives = {}, what = {}, seen = {}, hold = {}, tests = {}, mine = {}, saved = {}, blasts = {}, n = 0, side = 0, all = 0 }
local function named(e)
	local who = call("PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX", "h->h", e)
	local name = who and who ~= NOBODY and call("PERSCHAR::_GET_PERSCHAR_INFO_HASH", "h->i32", who)
	return name ~= nil and name ~= false and name ~= 0
end
local lone = {}
Hit.lone = function(e)
	local o, t = lone[e], now()
	if o and t - o.t < 2 then return o.yes end
	lone[e] = { t = t, yes = false }
	local p = coords(e)
	if not p then return false end
	local s = Hit.cast
	if not s or t - s.t > 0.5 or len(minus(p, s.c)) > 30 then
		s = { t = t, c = p, list = {} }
		local partner = call("PLAYER::_GET_PARTNER_PED", "->h")
		for _, x in ipairs(E.Near.list(p, 90, 1)) do
			if x ~= me() and x ~= partner then
				local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", x)
				local q = (pop == 7 or (pop == 6 or pop == 8) and named(x)) and coords(x)
				if q then s.list[#s.list + 1] = { e = x, p = q } end
			end
		end
		Hit.cast = s
	end
	local yes = true
	for _, x in ipairs(s.list) do if x.e ~= e and len(minus(x.p, p)) <= 60 then yes = false; break end end
	lone[e].yes = yes
	if (Hit.lones or 0) < 20 then Hit.lones = (Hit.lones or 0) + 1; note("kind 8, " .. (yes and "nobody of a story within 60 m: like the street" or "a story is near: left alone")) end
	return yes
end
local KIDS = {}
for w in string.gmatch("cs_tomas_baby cs_tomas_cousin_00 cs_tomas_cousin_01 cs_tomas_cousin_02 cs_tomas_toddler cs_tomas_kid cs_kat_baby cs_rafanavarro", "%S+") do KIDS[tostring(vise.mm3_64(w))] = true end
Hit.kid = function(e) return KIDS[tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e))] == true end
Hit.street = function(e)
	if Hit.kid(e) then return false end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	if pop == 6 then
		if e == call("PLAYER::_GET_PARTNER_PED", "->h") then return false end
		return not named(e)
	end
	if pop == 8 then return e ~= call("PLAYER::_GET_PARTNER_PED", "->h") and not named(e) and Hit.lone(e) end
	return pop == nil or (pop >= 1 and pop <= 5)
end
Hit.saint = function(e)
	local k, t = Hit.what[e], now()
	if k and k.saintT and t - k.saintT < 0.5 then return k.saint end
	local function say(yes) if k then k.saint, k.saintT = yes, t end return yes end
	for i = -1, math.min(call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS", "h->i32", e) or 0, 9) - 1 do
		local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, i)
		if d ~= nil and exists(d) and d ~= me() and not Hit.street(d) then return say(true) end
	end
	return say(false)
end
Hit.whole = function(e)
	local up = e
	for _ = 1, 3 do
		if not up or not exists(up) or call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", up) ~= true or call("ENTITY::IS_ENTITY_ATTACHED", "h->b", up) ~= true then break end
		up = call("ENTITY::GET_ENTITY_ATTACHED_TO", "h->h", up)
	end
	return up and up ~= NOBODY and up ~= me() and not made[up] and exists(up) and up or e
end
Hit.sort = function(e, held)
	if not e or e == me() or Hit.mine[e] and not held or made[e] then return nil end
	local k = Hit.what[e]
	if k and k.storyT and now() - k.storyT > 2 then k.storyT, k.story = now(), not Hit.street(e) end
	if k ~= nil then return k or nil end
	k = false
	if exists(e) then
		local r = modelRadius(e)
		if isPed(e) then
			if call("PED::IS_PED_A_PLAYER", "h->b", e) == true then return nil end
			if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, false) == true then return nil end
			k = { kind = "ped", mass = 80, r = 0.8, story = not Hit.street(e), storyT = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e) == 8 and now() or nil }
		elseif isCar(e) then
			local lo, hi
			local p, q = {}, {}
			for i = 1, 3 do p[i], q[i] = buffer.readf32(dimA, i * 4 - 4), buffer.readf32(dimB, i * 4 - 4) end
			local half = len(minus(q, p)) / 2
			if half > 0.3 and half < 400 then r, lo, hi = r or half, p, q end
			r = r or 2.6
			k = { kind = "car", mass = clamp(1500 * (r / 2.6) ^ 2, 180, 9e6), r = r, lo = lo, hi = hi }
			local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
			if model then k.air = call("VEHICLE::IS_THIS_MODEL_A_HELI", "u64->b", model) == true or call("VEHICLE::IS_THIS_MODEL_A_PLANE", "u64->b", model) == true end
		elseif call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) == true then
			if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", e) == true then return nil end
			local model = tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e))
			r = r or 1
			local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
			if pop ~= 7 and pop ~= 8 and not Hit.fixed[model] and r < 5.5 then k = { kind = "obj", mass = clamp(120 * r ^ 3, 2, 4000), r = r, model = model } end
		end
	end
	if k then
		local m = call("ENTITY::_GET_ENTITY_MASS", "h->f32", e)
		if m and m > 0.5 and m < (k.kind == "car" and 1e9 or 100000) then k.mass = m end
	end
	Hit.n = Hit.n + 1
	if Hit.n > 900 then Hit.what, Hit.seen, Hit.n = {}, {}, 1 end
	Hit.what[e] = k
	return k or nil
end
local function passed(e) return Hit.mine[e] or (Hit.seen[e] or 0) > now() end
Hit.ray = function(a, b)
	local q, n, far, e = ray(a, b, SOLID)
	for i = 1, 3 do
		if not q or not e then break end
		local all = Hit.whole(e)
		if not passed(e) and not passed(all) then return q, n, far, all end
		if i == 3 then return ray(a, b, 1) end
		q, n, far, e = ray(a, b, SOLID, e)
	end
	return q, n, far, e
end
Hit.thin = function(e, at)
	if not e or e == me() or Hit.mine[e] or made[e] or not exists(e) or call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) ~= true or not modelRadius(e) then return false end
	local wide = 99
	for i = 0, 1 do wide = math.min(wide, buffer.readf32(dimB, i * 4) - buffer.readf32(dimA, i * 4)) end
	if wide > 1.3 then return false end
	local n = 0
	for i = 0, 3 do
		local a = { at[1] + math.cos(i * PI / 2 + 0.4) * 0.9, at[2] + math.sin(i * PI / 2 + 0.4) * 0.9, at[3] + 0.4 }
		if ray(a, { a[1], a[2], a[3] - 1.4 }, SOLID) then n = n + 1 end
	end
	return n < 3
end
Hit.give = function(e, k, v, w)
	if k.kind ~= "ped" then
		call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, false)
		call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", e, true)
		if k.kind == "obj" then call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", e, true) end
	end
	if k.kind == "ped" then knock(e, 0); Hit.wake(e) else call("PHYSICS::ACTIVATE_PHYSICS", "h->", e) end
	setVelocity(e, v)
	if w and k.kind ~= "ped" then call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e, w[1], w[2], w[3]) end
	return k.kind ~= "obj" or Hit.gives[k.model] == true or len(velocity(e)) > 0.3 * len(v)
end
Hit.weight = function()
	if L.hero then return CFG.hero_mass * math.max(1, len(L.v) / 70) ^ CFG.hero_grow end
	return CFG.body_mass
end
local function bursts(e, n, at)
	local h = L.hero
	if not h or h.strike or h.wall or math.abs(n[3]) > 0.6 or -dot(L.v, n) < 25 or not Hit.thin(e, at) then return false end
	for i = 0, 1 do if buffer.readf32(dimB, i * 4) - buffer.readf32(dimA, i * 4) > 4.5 then return false end end
	Hit.seen[e], L.through, L.throughT = now() + 0.6, e, now() + 0.6
	h.speed = h.speed * 0.85
	L.move.turn("touch", scale(L.v, 0.85))
	sound("crunch", 0.9, at)
	shake(0.5)
	rumble(0.15, 0.6)
	note("through something thin that stands firm")
	return true
end
Hit.touch = function(e, n, at)
	if Hit.lean(e, n) then return true, true end
	local k = Hit.sort(e)
	if n[3] > 0.2 and (L.slam or L.hero and L.hero.strike) and -dot(L.v, n) > 12 and Hit.thin(e, at) and not (k and (k.story or k.kind == "car" and Hit.saint(e))) then
		if k then Hit.give(e, k, scale(n, -math.min(-dot(L.v, n) * 0.3, 14))) end
		Hit.seen[e], L.through, L.throughT = now() + 0.6, e, now() + 0.6
		L.flare = nil
		sound("crunch", 0.8, at)
		shake(0.4)
		note("a blow goes through something thin on its way down")
		return true
	end
	if not k then return bursts(e, n, at) end
	if k.story and not CFG.grab_story_people or k.kind == "car" and Hit.saint(e) then
		if not L.hero or n[3] > 0.6 then return false end
		if k.kind == "car" then
			local rel, was = -dot(minus(L.v, velocity(e)), n), len(L.v)
			if rel < 6 then return false end
			L.move.turn("touch", along(L.v, n, 1.15 * rel))
			Hit.meet(e, k)
			sound("crunch", 0.9, at)
			shake(0.5 + clamp(rel / 60, 0, 1))
			note("against a car of the story: it stays as it is")
			Hit.react(n, 1.15 * rel, was, false, k)
			return true
		end
		Hit.seen[e], L.through, L.throughT = now() + 0.6, e, now() + 0.6
		sound("whoosh", 0.7, at)
		note("past somebody of the story, untouched")
		return true
	end
	local t, his = now(), velocity(e)
	k.came = dot(his, n)
	local slip = minus(L.v, his)
	local rel = -dot(slip, n)
	if rel < (k.kind == "ped" and 3 or 1.5) then return false end
	if not L.hero and n[3] > 0.6 then
		if L.slam and k.kind == "car" and not (k.flat and t - k.flat < 2) then
			k.flat = t
			Hit.wreck(e, at, 34)
			Hit.blast(coords(e) or at, 0.8, 0.04, e)
			sound("wreck", 1, at)
			push(e, { 0, 0, -6 })
		end
		return false
	end
	if L.hero and k.kind == "car" and rel > CFG.pierce and k.mass < CFG.pierce_mass then Hit.pierce(e, k, at, n, rel, his); return true end
	if k.kind == "obj" and ((k.mass > 150 and rel < 5) or (k.r > 2.2 and rel < 16)) then return false end
	local M = Hit.weight()
	local J = (k.kind == "ped" and 1.1 or 1.25) * rel / (1 / M + 1 / k.mass)
	local dv = math.min(J / k.mass, L.hero and clamp(1.1 * (rel - J / M), 34, 140) or 34)
	local from = coords(e) or at
	slip = along(slip, n, rel)
	local out = along(along(his, n, -dv), slip, 0.2 * M / (M + k.mass))
	out[3] = out[3] + math.min(dv * 0.24, 4.5)
	local w = scale(cross(minus(at, from), scale(n, -dv)), 0.5 / math.max(k.r * k.r, 0.25))
	if len(w) > 9 then w = scale(unit(w), 9) end
	local gave = Hit.give(e, k, out, w)
	if k.kind == "obj" and Hit.gives[k.model] == nil then Hit.tests[#Hit.tests + 1] = { e = e, k = k, t = t + 0.12, p = from } end
	if not gave then
		if k.r > 1.2 or k.mass > 250 then return bursts(e, n, at) end
		J = J * 0.1
	end
	Hit.hold[#Hit.hold + 1] = { e = e, v = out, t = t + (k.kind == "ped" and 0.2 or 0.05) }
	if k.kind == "car" or k.r > 1.2 then Hit.meet(e, k) else Hit.seen[e] = t + 0.45 end
	if k.air and L.hero and rel > 85 and k.mass >= CFG.pierce_mass then Hit.blowUp(e, 0.2, false) end
	local was = len(L.v)
	L.move.turn("touch", along(L.v, n, J / M))
	Hit.felt(e, k, at, n, rel, J / M, dv, was)
	return true
end

local BODY = { { 0, 0.6 }, { 0, 0 }, { 0, -0.7 }, { 0.28, 0 }, { -0.28, 0 }, { 0, 1.55 } }
local function slide(p, d, soft)
	local hit = 0
	local reach = L.hero and not L.hero.fresh and not soft and 0.95 or 0.4
	for _ = 1, 4 do
		local l = len(d)
		if l < 1e-4 then break end
		local dir = scale(d, 1 / l)
		local side = unit(cross(dir, math.abs(dir[3]) > 0.9 and { 1, 0, 0 } or { 0, 0, 1 }))
		local near, wall, at, what = nil, nil, nil, nil
		for i = 1, L.hero and 6 or 5 do
			local a = along(p, side, BODY[i][1])
			a[3] = a[3] + BODY[i][2] * (L.hero and 0.45 or 1)
			local q, n, far, e = Hit.ray(a, along(a, dir, l + reach))
			if q and dot(n, dir) < 0 and (not near or far < near) then near, wall, at, what = far, n, q, e end
		end
		if not near and not soft then
			local q, n, far, e = Hit.box(p, dir, l + reach)
			if q and dot(n, dir) < -0.02 then near, wall, at, what = far, n, q, e end
		end
		if not near then return plus(p, d), hit end
		local go = clamp(near - reach, 0, l)
		p = along(p, dir, go)
		local before = len(L.v)
		local gave, held = false, false
		if what and not soft then gave, held = Hit.touch(what, wall, at) end
		if held then
			local rest = scale(dir, l - go)
			d = along(rest, wall, 0.002 - dot(rest, wall))
		elseif gave then
			d = scale(unit(L.v, dir), (l - go) * clamp(len(L.v) / math.max(before, 0.1), 0, 1))
		else
			local rest = scale(dir, l - go)
			d = along(rest, wall, 0.002 - dot(rest, wall))
			local into = math.max(0, -dot(L.v, wall))
			if into > hit then
				hit = into
				Hit.wall = { n = wall, at = at, into = into, e = what }
			end
			L.move.turn("touch", along(L.v, wall, into * ((soft or L.hero or L.slam or into < 3) and 1 or 1.25)))
		end
	end
	return p, hit
end

local function freeWay(p, d)
	local l = len(d)
	if l < 1e-4 then return false end
	local dir = scale(d, 1 / l)
	local reach = L.hero and not L.hero.fresh and 0.95 or 0.4
	local side = unit(cross(dir, math.abs(dir[3]) > 0.9 and { 1, 0, 0 } or { 0, 0, 1 }))
	for i = 1, L.hero and 6 or 5 do
		local a = along(p, side, BODY[i][1])
		a[3] = a[3] + BODY[i][2] * (L.hero and 0.45 or 1)
		if ray(a, along(a, dir, l + reach), SOLID) then return false end
	end
	return not Hit.box(p, dir, l + reach)
end

E.Tk, E.Hit, E.slide, E.freeWay = Tk, Hit, slide, freeWay
end
