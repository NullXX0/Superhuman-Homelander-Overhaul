-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local L, CFG, Hit, Near = E.L, E.CFG, E.Hit, E.Near
local call, now, log, me = E.call, E.now, E.log, E.me
local clamp, ease, len, unit, scale, along, minus, mix, dot, flat = E.clamp, E.ease, E.len, E.unit, E.scale, E.along, E.minus, E.mix, E.dot, E.flat
local BTN, Pad, key = E.BTN, E.Pad, E.key
local coords, exists, cast, ray, SOLID, slide, isPed = E.coords, E.exists, E.cast, E.ray, E.SOLID, E.slide, E.isPed
local C = CFG.seize
local X = { said = 0 }
local PUSH, HALT = 240, 260

X.say = function(...) X.said = X.said + 1; if X.said <= 80 then log("check: the chase, " .. string.format(...)) end end

local function theirs(k, e)
	return k ~= nil and e ~= nil and (call("ENTITY::GET_ENTITY_ATTACHED_TO", "h->h", k) == e or X.mount(e) == k)
end
local function open(a, b, e, short)
	local d = minus(b, a)
	local l = len(d)
	if l < (short and short + 0.1 or 1.6) then return true end
	local to = along(a, d, (l - (short or 1.2)) / l)
	local p, _, _, k = cast(a, to, SOLID, e)
	return not p or short ~= nil and theirs(k, e)
end
local function flown(a, b, e)
	local d = minus(b, a)
	local l = len(d)
	return l < 1.6 or not ray(a, along(a, d, (l - 1.2) / l), SOLID, e)
end
local BODY = 0.35
local function reach(a, to, e, person)
	if not person then return open(a, to, e) end
	return open(a, { to[1], to[2], to[3] + 0.3 }, e, BODY) or open(a, { to[1], to[2], to[3] + 0.6 }, e, BODY)
end
X.sees = function(e, p) return reach(L.p, p, e, true) end
X.route = function(from, to, e)
	local person = e ~= nil and isPed(e)
	if person then to = coords(e) or to end
	if reach(from, to, e, person) then return {} end
	local d = flat(minus(to, from))
	local l = len(d)
	local f = unit(d, L.f)
	local r = { f[2], -f[1], 0 }
	for _, up in ipairs({ 5, 12, 26, 55 }) do
		local top = math.max(from[3], to[3]) + up
		local b = along({ to[1], to[2], top }, f, -math.min(0.5 * up, 0.4 * l))
		if reach(b, to, e, person) then
			if open(from, b, e) then return { b } end
			local a = { from[1], from[2], top }
			if open(from, a, e) and open(a, b, e) then return { a, b } end
		end
		if up < 30 then
			for s = -1, 1, 2 do
				local c = along(along(from, f, 0.5 * l), r, s * up)
				c[3] = math.max(from[3], to[3]) + 1
				if open(from, c, e) and reach(c, to, e, person) then return { c } end
			end
		end
	end
	return nil
end

local CLOSED = { "VEHICLE::IS_THIS_MODEL_A_CAR", "VEHICLE::IS_THIS_MODEL_A_HELI", "VEHICLE::IS_THIS_MODEL_A_PLANE", "VEHICLE::IS_THIS_MODEL_A_TRAIN", "VEHICLE::IS_THIS_MODEL_A_BOAT" }
local open_ = {}
local function yes(name, e) return call(name, "h->b", e) == true end
local function sits(e) return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) == true end
X.mount = function(e)
	if not sits(e) then return nil end
	local v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false)
	local model = v and exists(v) and call("ENTITY::GET_ENTITY_MODEL", "h->u64", v)
	if not model then return nil end
	if open_[model] == nil then
		local is = true
		for _, w in ipairs(CLOSED) do if call(w, "u64->b", model) == true then is = false end end
		open_[model] = is
	end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", v)
	if not open_[model] or pop == 7 or pop == 8 and not Hit.lone(v) or Hit.saint(v) then return nil end
	return v
end
local function fitsRider(e) return Hit.street(e) and yes("PED::IS_PED_HUMAN", e) and not yes("ENTITY::IS_ENTITY_DEAD", e) and X.mount(e) ~= nil end
X.rides = function(o)
	o.ride = X.mount(o.m.e)
	if o.ride then Hit.mine[o.ride] = true end
end
X.apart = function(o)
	if not o.ride or not exists(o.ride) then return end
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.ride, me(), true)
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.ride, o.m.e, true)
end
X.plucks = function(o)
	local t = now()
	if not o.ride or o.pluckT0 and t - o.pluckT0 > C.pluck then return end
	if o.pluckN and not sits(o.m.e) then
		if not o.pluckT then o.pluckT = t; X.say("out of the saddle at the %d. try, at %.0f m/s", o.pluckN, len(E.velocity(o.m.e) or { 0, 0, 0 })) end
		return
	end
	if t < (o.pluckNext or 0) then return end
	o.pluckT0, o.pluckNext = o.pluckT0 or t, t + C.pluck_every
	o.pluckN = (o.pluckN or 0) + 1
	o.pluckV = o.pluckV or E.velocity(o.ride) or { 0, 0, 0 }
	if o.pluckN == 1 then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", o.m.e, false, false) else call("PED::KNOCK_PED_OFF_VEHICLE", "h->", o.m.e) end
	E.setVelocity(o.m.e, o.pluckV)
end
X.seated = function(o) return o.ride ~= nil and sits(o.m.e) end
X.parts = function(o)
	local v = o.ride
	o.ride = nil
	if v then Hit.mine[v] = nil; Hit.seen[v] = now() + 1.3 end
end

X.whom = function(cam)
	local h, o = L.hero, L.fights.loose
	if o and exists(o.e) and L.fights.fits(o.e) then
		local p = coords(o.e)
		if p and len(minus(p, L.p)) < C.chase then
			local way = X.route(L.p, p, o.e)
			if way then return o.e, "ped", way end
		end
	end
	local look, all, n = h and unit(L.v, L.f) or unit(cam.f), {}, { ped = 0, car = 0, no = 0, shut = 0 }
	local function add(list, kind)
		for i, e in ipairs(list) do
			if i > 200 then break end
			local p = e ~= me() and not Hit.mine[e] and not (kind == "car" and e == L.haul.last and now() - (L.haul.lastT or -9) < 1.5) and coords(e)
			if p then
				local d = minus(p, L.p)
				local l = len(d)
				local a = l > 0.1 and dot(d, look) / l or 1
				if l < C.far then
					n[kind] = n[kind] + 1
					local w = l * (1 + (h and 2.2 or 0.9) * (1 - a))
					local meant = true
					if kind == "car" then
						local k = Hit.sort(e)
						local r = k and k.r or 2
						local off = math.max(math.acos(clamp(dot(d, cam.f) / math.max(l, 0.1), -1, 1)) - math.atan2(0.8 * r, math.max(l, 0.1)), 0)
						meant = off < (l - r > 60 and 0.02 or C.look_at)
						w = math.max(l - math.min(0.7 * r, 6), 0) * (1 + (h and 2.2 or 0) * (1 - a)) + 3 + 60 * off
					end
					if meant then all[#all + 1] = { e = e, p = p, w = w, kind = kind, l = l, a = a } end
				end
			end
		end
	end
	add(Near.list(L.p, C.far, 1), "ped")
	if L.haul then add(Near.list(L.p, C.far, 2), "car") end
	table.sort(all, function(a, b) return a.w < b.w end)
	local ways = 0
	for i, x in ipairs(all) do
		if i > 60 or ways >= 6 then break end
		local fits
		if x.kind == "car" then fits = L.haul.fits(x.e)
		elseif call("ENTITY::IS_ENTITY_VISIBLE", "h->b", x.e) == false then fits = false
		else fits = L.fights.fits(x.e) or fitsRider(x.e) end
		if not fits then
			n.no = n.no + 1
			if x.kind == "ped" and x.l < 20 and x.a > 0.8 and X.sees(x.e, x.p) and call("ENTITY::IS_ENTITY_VISIBLE", "h->b", x.e) ~= false and not yes("ENTITY::IS_ENTITY_DEAD", x.e) and yes("PED::IS_PED_HUMAN", x.e) and not sits(x.e) and x.e ~= call("PLAYER::_GET_PARTNER_PED", "->h") then
				local k = Hit.sort(x.e)
				X.say("not the one %.0f m ahead of them: kind %s%s%s%s", x.l, tostring(call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", x.e)), k and k.story and ", of the story" or "", yes("ENTITY::IS_ENTITY_ATTACHED", x.e) and ", tied to something" or "", k and "" or ", not known")
				return nil
			end
		else
			ways = ways + 1
			local way = X.route(L.p, x.kind == "car" and L.haul.top(x.e, x.p) or x.p, x.e)
			if way then return x.e, x.kind, way end
			n.shut = n.shut + 1
		end
	end
	if now() > (X.noneT or 0) then
		X.noneT = now() + 1.5
		X.say("nobody: %d people and %d vehicles within %.0f m, %d of them not to be taken (dead, of the story, inside of something), %d behind walls", n.ped, n.car, C.far, n.no, n.shut)
	end
	return nil
end

local function meant(e, kind)
	if yes("ENTITY::IS_ENTITY_DEAD", e) or call("ENTITY::IS_ENTITY_VISIBLE", "h->b", e) == false then return false end
	if kind == "ped" then return Hit.street(e) and yes("PED::IS_PED_HUMAN", e) and not sits(e) and e ~= call("PLAYER::_GET_PARTNER_PED", "->h") end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	return pop ~= 7 and (pop ~= 8 or Hit.lone(e)) and not Hit.saint(e) and e ~= call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
end
X.beside = function(cam, from, only)
	if C.guide <= 0 then return nil end
	local all, seen, n = {}, {}, { no = 0, shut = 0 }
	local function add(mid, r, kind, last)
		for i, e in ipairs(Near.list(mid, r, kind)) do
			if i > 200 then break end
			local p = e ~= me() and not seen[e] and not Hit.mine[e] and coords(e)
			if p then
				seen[e] = true
				local d = minus(p, cam.p)
				local l = len(d)
				local k = kind == 2 and Hit.sort(e)
				local a = l > 1 and math.acos(clamp(dot(d, cam.f) / l, -1, 1)) - math.atan2(k and 0.7 * k.r or 0.4, l) or 9
				local air = k and k.kind == "car" and yes("ENTITY::IS_ENTITY_IN_AIR", e)
				local most = math.rad(air and C.guide_air or l > C.guide_far and 0.4 * C.guide or C.guide)
				if a < most and l < (last or C.guide_far) and (kind == 1 or k and k.kind == "car") then all[#all + 1] = { e = e, p = p, a = math.max(a, 0), kind = kind == 1 and "ped" or "car", w = math.max(a, 0) + 0.0004 * l } end
			end
		end
	end
	local mid = along(cam.p, cam.f, 0.5 * C.guide_far)
	for kind = 1, only and 1 or 2 do add(mid, 0.52 * C.guide_far, kind) end
	local l = 1.2 * C.guide_far
	while not only and l < C.guide_sky do
		local r = math.max(0.25 * l, 35)
		add(along(cam.p, cam.f, l), r, 2, C.guide_sky)
		l = l + 1.5 * r
	end
	table.sort(all, function(a, b) return a.w < b.w end)
	for i, x in ipairs(all) do
		if i > 6 then break end
		if not meant(x.e, x.kind) then n.no = n.no + 1 elseif not flown(from, x.p, x.e) then n.shut = n.shut + 1 else return x.e, x.p, math.deg(x.a), x.kind end
	end
	if not only then X.say("a throw at nobody: %d near the crosshair, %d of them not to be hit (dead, of the story), %d behind something", #all, n.no, n.shut) end
	return nil
end
X.leads = function(from, p, v, speed, drag)
	local s, q = len(minus(p, from)) / speed, p
	for _ = 1, 8 do
		q = along(along(p, v, s), { 0, 0, 1 }, 4.9 * s * s + 0.1)
		local far = drag > 0 and speed > 14 and 14 * s + (speed - 14) * (1 - math.exp(-drag * s)) / drag or speed * s
		s = math.min(s * clamp(len(minus(q, from)) / math.max(far, 0.1), 0.5, 2), 6)
	end
	if s > 4 then return nil end
	return unit(minus(q, from)), s
end
X.pace = function(d, speed) return math.max(speed, math.min(d / C.guide_time, C.guide_fast)) end
X.guides = function(cam, from, speed, own, drag, what, quick)
	local e, p, off, kind = X.beside(cam, from)
	if not e then return nil end
	if quick then speed = X.pace(len(minus(p, from)), speed) end
	local v = E.velocity(e) or { 0, 0, 0 }
	local dir, s = X.leads(from, p, minus(v, own), speed, drag)
	if not dir then X.say("%s: a %s %.0f m away is too fast for it", what, kind, len(minus(p, from))); return nil end
	X.say("%s at a %s %.0f m away, %.1f degrees off the crosshair, it drives or runs %.0f m/s, there in %.2f s", what, kind == "car" and "machine" or "person", len(minus(p, from)), off, len(v), s)
	return dir, e
end

X.calls = function(o)
	local lb, b = BTN.hand, BTN.low
	local back = key("S") or (Pad.axis("LY") or 0) < -0.6
	if o.back == nil then o.back = back end
	if not back then o.back = false end
	if lb.hit then lb.hit, lb.spent = false, true; return "LB" end
	if b.hit then b.hit = false; return "B" end
	return back and not o.back and "the stick" or nil
end
X.coasts = function(o)
	local v = o.go or L.v
	L.move.turn("chase", scale(v, math.min(1, C.coast / math.max(len(v), 1)))); L.brakeT = now()
end
X.starts = function(o, way, came) o.way, o.go, o.s, o.best, o.bestT, o.turns = way, came, math.max(len(came), 12), 1e9, now(), 0 end
X.blocked = function(o)
	local t, e = now(), o.m and o.m.e
	if not e or t < (o.blockT or 0) then return false end
	o.blockT = t + 0.06
	if o.person == nil then o.person = isPed(e) end
	if not o.person then return false end
	local p = coords(e)
	if not p then return false end
	local at = o.way and o.way[1]
	for i = 1, at and 1 or 2 do
		local d = minus(at or { p[1], p[2], p[3] + 0.3 * i }, L.p)
		local l = len(d)
		local far = math.min(l - (at and 0 or BODY), math.max(3, 0.35 * len(L.v), 0.35 * (o.s or 0)))
		if far < 0.3 then return false end
		local q, _, _, k = cast(L.p, along(L.p, d, far / l), 18, e)
		if not q or k ~= nil and k == o.ride or theirs(k, e) then return false end
	end
	return true
end
X.step = function(o, goal, v, dt)
	local t = now()
	if X.blocked(o) then
		local way = o.turns < 4 and X.route(L.p, goal, o.m.e) or nil
		X.say("something has come in between, %.1f m before them: %s", len(minus(goal, L.p)), way and "round it" or "they let it be")
		if not way then return nil end
		o.way, o.best, o.bestT, o.turns = way, 1e9, t, o.turns + 1
	end
	local at = o.way[1]
	if at and len(minus(at, L.p)) < math.max(3, 0.12 * o.s) then table.remove(o.way, 1); at = o.way[1] end
	local rest, p = 0, L.p
	for _, q in ipairs(o.way) do rest, p = rest + len(minus(q, p)), q end
	rest = rest + len(minus(goal, p))
	if rest < o.best - 0.5 then o.best, o.bestT = rest, t
	elseif t - o.bestT > 0.45 then
		local way = o.turns < 4 and X.route(L.p, goal, o.m and o.m.e or o.e) or nil
		if not way then return nil end
		o.way, o.best, o.bestT, o.turns, at = way, 1e9, t, o.turns + 1, way[1]
	end
	o.s = math.min(o.s + PUSH * dt, C.rush, math.sqrt(2 * HALT * rest) + 8)
	local want = along(scale(unit(minus(at or goal, L.p), L.f), o.s), v, at and 0 or 1)
	o.go = mix(o.go, want, ease(at and 8 or 9 + 50 / math.max(rest, 3), dt))
	local was = L.v
	L.move.turn("chase", o.go)
	local k = math.max(1, math.ceil(len(o.go) * dt / 1.2))
	for _ = 1, k do L.p = slide(L.p, scale(L.v, dt / k), true) end
	o.go = L.v; L.move.turn("chase", was)
	return rest
end

X.passes = function(p, way)
	local h = L.hero
	if not h or #way > 0 or now() < h.burst + 0.1 or h.wall or h.strike or h.facade or L.flare then return false end
	local d = minus(p, L.p)
	local l = len(d)
	return l > 0.16 * h.speed and dot(d, h.dir) > 0.45 * l
end
X.aims = function(o, p)
	local h, d = L.hero, minus(p, L.p)
	local l = len(d)
	local a = dot(d, h.dir) / math.max(l, 0.1)
	local v = math.max(h.speed, 30)
	local s = clamp(math.max(l / v * (1 + 0.5 * (1 - a)), 2 * math.abs(d[3]) / (0.8 * v)), 0.22, 4)
	o.home = { t0 = now(), hitT = now() + s, s = s, v0 = h.speed, was = h.dir }
end
X.homes = function(o, goal, dt)
	local h, m, t = L.hero, o.home, now()
	if h.wall or h.strike or L.flare or X.blocked(o) then return nil end
	local gap, left = minus(goal, L.p), m.hitT - t
	if left <= 0.5 * dt or len(gap) < 0.05 then
		if len(gap) > math.max(1.2, 0.6 * m.v0 * dt) then
			if (m.more or 0) > 2 or len(gap) > 0.8 * m.v0 or dot(gap, h.dir) < 0.3 * len(gap) then return nil end
			m.more, m.s = (m.more or 0) + 1, clamp(1.15 * len(gap) / math.max(m.v0, 1), 0.12, 0.5)
			m.hitT = t + m.s
			left = m.s
		end
	end
	if left <= 0.5 * dt or len(gap) < 0.05 then
		h.speed = m.v0
		local f = unit(flat(L.v), L.f)
		h.dir = unit({ f[1], f[2], 0.05 })
		h.w, h.wish, h.runs, h.dipT, h.plunge, L.floorZ = { 0, 0, 0 }, h.dir, nil, nil, false, nil
		L.move.lead("chase", scale(h.dir, h.speed))
		L.p = minus(goal, scale(L.v, dt))
		return "here"
	end
	local want = scale(gap, 1 / math.max(left, dt))
	want[3] = clamp((left > 0.12 and 2 or 1) * want[3], -0.85 * m.v0, 0.85 * m.v0)
	if len(want) > 1.6 * m.v0 + 40 then return nil end
	L.move.lead("chase", left < 0.07 and want or mix(L.v, want, ease(7 + 26 * (1 - left / m.s), dt)))
	h.speed, h.dir, h.w, h.plunge = len(L.v), unit(L.v, h.dir), { 0, 0, 0 }, false
	h.wish = h.dir
	return "on"
end
return X
end
