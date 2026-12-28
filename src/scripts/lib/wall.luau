-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local log, clamp, L, unit, cross, along, ray, SOLID, scale, Hit, dot = E.log, E.clamp, E.L, E.unit, E.cross, E.along, E.ray, E.SOLID, E.scale, E.Hit, E.dot
local CFG, len, minus, now, sound, heroOff, BTN, smooth, Anim, qrot = E.CFG, E.len, E.minus, E.now, E.sound, E.heroOff, E.BTN, E.smooth, E.Anim, E.qrot
local qvec, act, dust, rumble, shake, Fx, ease, bodyAxes, Cam, plus = E.qvec, E.act, E.dust, E.rumble, E.shake, E.Fx, E.ease, E.bodyAxes, E.Cam, E.plus
local drift, ring, bodyAge, call, face, yawOf, PI, mix, stick = E.drift, E.ring, E.bodyAge, E.call, E.face, E.yawOf, E.PI, E.mix, E.stick
local groundUnder, waterUnder, place, wrap, spring, bodyIs = E.groundUnder, E.waterUnder, E.place, E.wrap, E.spring, E.bodyIs

local Wall = { said = 0, hand = "", look_ = 0, skip = 0, edgeT = 0 }
Wall.say = function(...)
	Wall.said = Wall.said + 1
	if Wall.said <= 60 then log("wall: " .. string.format(...)) end
end
Wall.flat = function(n) return n ~= nil and math.abs(n[3]) < 0.55 end
Wall.lean = function(n) return -math.acos(clamp(n[3], -1, 1)) end
Wall.other = function() Wall.hand = Wall.hand == "" and "2" or ""; return Wall.hand end
Wall.TWO = { wallhit = "wallhit2", wallhard = "wallhard2", wallcling = "wallcling2", wallkick = "wallkick2", walloff = "walloff2", wallpalm = "wallpalm2", wallflip = "wallflip2" }
Wall.clip = function(id) return L.wall.s == "" and id or Wall.TWO[id] end
Wall.wide = function(w)
	local side = unit(cross({ 0, 0, 1 }, w.n), L.f)
	for s = -1, 1, 2 do
		local a = along(along(w.at, side, 0.6 * s), w.n, 1)
		if ray(a, along(a, w.n, -2), SOLID) then return true end
	end
	return false
end
Wall.edge = function(dir, n, d, high)
	if high then
		local up = unit(along({ 0, 0, 1 }, n, -n[3]))
		for _, o in ipairs({ 4.2, 6, 8.5 }) do
			local a, b = along(L.p, up, o), along(L.p, up, o + 1)
			if ray(L.p, b, SOLID) then return end
			if not ray(a, along(a, dir, d + 8), SOLID) and not ray(b, along(b, dir, d + 8), SOLID) then return { way = up, off = o + 0.5, over = true } end
		end
		return
	end
	local side, up = unit(cross({ 0, 0, 1 }, n), L.f), unit(along({ 0, 0, 1 }, n, -n[3]))
	for i, o in ipairs({ 1.3, -1.3, 1.6, 2.3, -2.3, 2.8 }) do
		local over = i % 3 == 0
		local way = scale(over and up or side, o > 0 and 1 or -1)
		local a, b = along(L.p, way, math.abs(o)), along(L.p, way, math.abs(o) + 0.6)
		if not ray(L.p, b, SOLID) and not ray(a, along(a, dir, d + 8), SOLID) and not ray(b, along(b, dir, d + 8), SOLID) then
			return { way = way, off = math.abs(o) + 0.35, over = over }
		end
	end
end
Wall.see = function(a, dir, far)
	local b = along(a, dir, far)
	local q, n, d, e = ray(a, b, SOLID)
	local behind = q and e and (Hit.mine[e] or Hit.sort(Hit.whole(e))) and true or false
	if behind then q, n, d = ray(a, b, 1) end
	if q and Wall.flat(n) and dot(dir, n) < -0.3 then return q, n, d, behind end
end
Wall.room = function(n, at)
	local a = along(at, n, 1)
	return not ray(a, along(a, unit(along({ 0, 0, 1 }, n, -n[3])), 12), SOLID)
end
Wall.clear = function(n, d)
	local h = L.hero
	if not h.wish or dot(L.drive.way(h, h.wish), n) < -0.2 then return false end
	local into = clamp(-dot(L.drive.way(h), n), 0, 1)
	local r = h.speed * (h.boost or 1) / (CFG.hero_turn * clamp(90 / math.max(h.speed, 1), 0.6, 1))
	return d * into > r * (1 - math.sqrt(1 - into * into)) + 0.06 * h.speed * into + 1
end
local function loaded() return L.haul.o and L.haul.o.at == "hold" or E.H() or L.seize.o and L.seize.o.save end
local function holds() return loaded() or L.seize.o and L.seize.o.at == "hold" end
Wall.ahead = function()
	local most, far = 0, 0
	for _, m in ipairs(E.H().list) do
		most = math.max(most, m.r or 1)
		if m.p and m.phase == "hold" then far = math.max(far, math.min(len(E.minus(m.p, L.p)), 20) + (m.r or 1)) end
	end
	return math.max(CFG.hang_ahead + 0.55 * math.max(most, E.H().size or 0) + 1.1 * most, far) + 1
end
local function room()
	local o = L.haul.o and L.haul.o.at == "hold" and L.haul.o or nil
	local half = o and o.m.half
	return 2.2 + (half and math.max(half[1], half[2]) or o and 3 or E.H() and Wall.ahead() or L.seize.o and 1 or 0)
end
local HALT = 420
Wall.floor = function(h, dt)
	local o, dir, s = L.haul.o, h.dir, len(L.v)
	if not (o and o.at == "hold") or not h.plunge or h.strike or h.wall or L.deep.on or dir[3] > -0.12 then return false end
	local low = math.max(0.4 * o.long - 2.5, 0) / -dir[3]
	local q = ray(L.p, along(L.p, dir, s * s / (2 * HALT) + 0.1 * s + 6 + low), SOLID, o.e)
	local d = q and len(minus(q, L.p)) or nil
	local sea = L.water and L.water > 0 and L.water / -dir[3] or nil
	if sea and sea < (d or math.huge) then d = sea else sea = nil end
	if not d then return true end
	local most = math.sqrt(2 * HALT * math.max(d - low + CFG.seize.feet * 0.9 / dir[3] - s * dt, 0))
	if s > most then
		if now() > (Wall.floorT or 0) then Wall.say("a load in the hands: they brake from %.0f m/s, %.0f m above %s", s, -d * dir[3], sea and "the water" or "the ground"); sound("brake", 0.8, L.p) end
		Wall.floorT = now() + 1
		h.speed = most
		if most < 16 then
			heroOff("brake")
			L.move.turn("wall", scale(unit({ L.v[1], L.v[2], 0 }, { 0, 0, 0 }), math.min(len({ L.v[1], L.v[2], 0 }), 4)))
			if sea and L.ground - L.water > 1.1 then BTN.lowVoid, BTN.low.down = BTN.ctrl() or nil, false end
		end
	end
	return true
end
Wall.eases = function(dt)
	if L.haul.under then L.haul.under = nil; return end
	local v = { L.v[1], L.v[2], 0 }
	local s, t = len(v), now()
	if L.hero and s >= 14 or L.slam or L.wall or L.stun or not loaded() then Wall.held = {}; return end
	local g = E.H()
	local far = (g and Wall.ahead() or room()) + 1 + 0.1 * s + s * s / 60
	local ways, had = {}, Wall.held or {}
	Wall.held = {}
	for _, o in ipairs(had) do if t - o.t < 1.5 and #ways < 3 then Wall.held[#ways + 1] = o; ways[#ways + 1] = o.d end end
	if s > 0.05 then
		local dir = unit(v)
		Wall.sideT = not Wall.sideT
		ways[#ways + 1] = dir
		ways[#ways + 1] = Wall.sideT and { dir[2], -dir[1], 0 } or { -dir[2], dir[1], 0 }
	end
	for _, way in ipairs(ways) do
		local q, n = Wall.see(L.p, way, far)
		if q and math.abs(n[3]) < 0.6 and dot(L.v, n) < 0 then
			local d, known = unit({ -n[1], -n[2], 0 }), false
			for _, o in ipairs(Wall.held) do if dot(o.d, d) > 0.94 then o.d, o.t, known = d, t, true end end
			if not known then Wall.held[#Wall.held + 1] = { d = d, t = t } end
			local into, rest = -dot(L.v, n), -dot(minus(q, L.p), n)
			if g then
				rest = rest - 1
				for _, m in ipairs(g.list) do if m.p and m.phase == "hold" then rest = math.min(rest, -dot(minus(q, m.p), n) - (m.r or 1) - 0.3) end end
			else rest = rest - room() - 0.4 end
			local most = math.sqrt(60 * math.max(rest, 0))
			if into > most then L.move.turn("wall", along(L.v, n, math.min(into - most, 160 * dt))) end
		end
	end
end
Wall.look = function(dt, casting)
	local t, h = now(), L.hero
	local o, dir, s = h.edge, L.drive.way(h)
	Wall.why = (t < h.burst or h.kicked and t - h.t0 < 0.36) and "they had only just started" or L.flare and "they were landing"
		or s < 14 and "slow" or t < Wall.skip and "they had just left one" or nil
	if Wall.why then if t < h.burst or s < 14 then Wall.soon(dir, s, math.max(h.burst + 0.15 - t, 0), dt) end return end
	local past = o and clamp((t - o.t0) / o.s, 0, 1) or 1
	local from = past < 1 and along(L.p, o.way, o.off * (1 - smooth(past))) or L.p
	local far = math.max(s * 0.6, 9)
	if holds() then far = math.max(far, 1.6 * room() + 0.1 * s + s * s / (2 * HALT) + 3) end
	local q, n, d, behind = Wall.see(from, dir, far)
	local middle = q ~= nil
	if not q then
		Wall.look_ = Wall.look_ % 4 + 1
		local k = Wall.look_
		q, n, d = Wall.see(k < 3 and along(from, unit(cross(dir, { 0, 0, 1 }), { 1, 0, 0 }), k == 1 and 0.4 or -0.4) or along(from, { 0, 0, 1 }, k == 3 and 0.6 or -0.3), dir, far)
	end
	if not q then return end
	local into = -dot(dir, n)
	if Wall.clear(n, d) then Wall.why = "they were turning away"; return end
	local free = past >= 1 and not h.facade and not L.has and not Anim.cast
	local wants = Wall.wants()
	local own = free and Wall.free(casting) and h.speed0 == nil
	local looked = free and not loaded() and d / s < 0.42 and t > Wall.edgeT
	if looked then
		Wall.edgeT = t + 0.05
		o = Wall.edge(dir, n, d) or own and not wants and not h.rear and into > 0.5 and s > 34 and Wall.edge(dir, n, d, true) or nil
		if o then
			o.t0, o.s = t, math.max(d / s - 0.03, 0.12)
			o.clip = t + math.max(o.s - 0.32, 0)
			h.edge = o
			Wall.say("only its edge: %s by %.1f m in %.2f s, at %.0f m/s", o.over and "over it" or "past it", o.off, o.s, s)
			return
		end
	end
	local slant = not middle or into <= 0.5
	if into <= 0.5 or slant and not L.has and not loaded() then Wall.why = middle and "it stood at a slant" or "only a part of the body met it"; return end
	if L.seize.o and not loaded() and L.pin.takes(q, n) then Wall.why = "whoever is in the hand goes into it"; return end
	if holds() then
		local rest = d - room() / into - 0.1 * s
		local most = math.sqrt(2 * HALT * math.max(rest, 0))
		Wall.why = "they stop before it with the load"
		if s > most then
			if t > (Wall.loadT or 0) then Wall.say("a load in the hands: they brake from %.0f m/s, %.0f m before it", s, d); sound("brake", 0.8, L.p) end
			Wall.loadT = t + 1
			h.speed = most
			if most < 16 then heroOff("brake"); L.move.turn("wall", scale(unit(L.v, dir), math.min(len(L.v), 4)))
			elseif len(L.v) > most then L.move.turn("wall", scale(L.v, most / len(L.v))) end
		end
		return
	end
	if slant then Wall.why = "only a part of the body met it"; return end
	local v1 = math.min(13, 0.6 * s)
	local left = math.max(d - 1 / into, 0.05)
	local up = BTN.fast.down or BTN.jump.down
	local fate = own and Wall.fate(s, into, left, wants, h.rear, up) or not own and "feet"
	if fate == "stops" then Wall.why = "they stop before it"; return end
	if not fate then return end
	local wide = not behind and Wall.wide({ n = n, at = q })
	if fate == "skate" then
		local to = wide and unit(along(dir, n, into), L.f)
		local time = 2 * left / s
		local pace = s * math.sqrt(1 - into * into)
		if to and math.abs(to[3]) < 0.6 and Anim.of("wallskatel").ready and time > 0.2 and L.ground > 1.5 then
			local on = time * 0.5 * (pace + math.max(pace, 0.85 * s))
			local a = along(along(L.p, n, 1 - (d * into)), to, 0)
			local b = along(a, to, on)
			local wall = true
			for _, k in ipairs({ 0.7, 1 }) do
				local c = along(a, to, on * k)
				local q2, n2 = ray(c, along(c, n, -2.5), SOLID)
				if not q2 or dot(n2, n) < 0.8 then wall = false; break end
			end
			if wall and not ray(L.p, b, SOLID) and not ray(b, along(b, to, math.max(8, 0.35 * pace)), SOLID) then
				h.edge, L.hurt = nil, nil
				local side = dot(n, { to[2], -to[1], 0 }) > 0 and 1 or -1
				h.wall = { t0 = t, n = n, s = left, left = left * into, y = left * into, v0 = s, v1 = 0, time = time, T = time, skate = to, side = side, pace = pace }
				h.clipT = t
				sound("whoosh", 0.8, L.p)
				Wall.say("along it, %.0f m before it, at %.0f m/s, %.0f deg off straight, the touch %.0f m further on", d, s, math.deg(math.acos(clamp(into, -1, 1))), on)
				return
			end
		end
		fate = Wall.fate(s, into, left, wants, h.rear, true)
		if not fate then return end
	end
	if fate == "palm" and wide and Anim.of("wallpalm").ready and 2 * (d - 0.72 / into) / s > 0.16 and Wall.tall(n, q) then h.edge, L.hurt = nil, nil; Wall.palm(n, q, dir, d - 0.72 / into, s, dt); return end
	if fate == "palm" and t > (Wall.palmT or 0) then
		Wall.palmT = t + 2
		Wall.say("no palm: something before it %s, wide %s, the clip %s, %.2f s left, tall %s", tostring(behind), tostring(wide), tostring(Anim.of("wallpalm").ready), 2 * (d - 0.72 / into) / s, tostring(Wall.tall(n, q)))
	end
	local time = 2 * left / (s + v1)
	if time > 0.56 + 0.14 * clamp((s - 110) / 125, 0, 1) or time > 0.32 and free and not looked then return end
	if not Wall.wide({ n = n, at = q }) then Wall.why = "too narrow to stand on"; return end
	if time > 0.2 and len(h.w or { 0, 0, 0 }) > 0.2 then
		local q2, n2 = Wall.see(L.p, qrot(qvec(scale(h.w, 0.5 * d / s)), dir), d * 1.3)
		if not q2 or dot(n2, n) < 0.7 then Wall.why = "the way bent past it"; return end
	end
	if time < 0.3 and behind then Wall.why = "something stood before it"; return end
	h.edge, L.hurt = nil, nil
	if time < 0.3 then Wall.catch(n, q, s, 2 * left / s, string.format("first seen in front of them %.2f s before it", time), nil, dt); return end
	h.wall = { t0 = t, n = n, s = left, left = left, v0 = s, v1 = v1, time = time, flip = own and not wants, stops = not wants }
	h.dir, h.speed, h.slide = dir, s, 0
	h.clipT = t
	sound("whoosh", 0.8, L.p)
	Wall.say("feet first%s, %.0f m before it, at %.0f m/s", not wants and ", they are stopping" or "", d, s)
end
Wall.soon = function(dir, s, from, dt)
	if holds() then return end
	local far = CFG.wall_reach * s / 2 + 1
	local q, n, d, behind = Wall.see(L.p, dir, far * 1.4)
	if not q or behind then return end
	local into = -dot(dir, n)
	local time = 2 * math.max(d - 1 / into, 0.05) / s
	if L.hero and Wall.clear(n, d) or into < 0.6 or into * s < (L.hero and 9 or CFG.fly_speed + 3) or time > CFG.wall_reach or time / 2 < from or not Wall.wide({ n = n, at = q }) then return end
	Wall.catch(n, q, s, time, string.format("%s, %.2f s before it", Wall.why or "without the fast flight", time), nil, dt)
end
Wall.past = function(dt)
	local t, h = now(), L.hero
	local o = h.edge
	local u = (t - o.t0) / o.s
	if u < 1 then L.move.turn("wall", along(L.v, o.way, o.off / o.s * 6 * u * (1 - u))) end
	if o.small then if u >= 1 then h.edge = nil end return end
	if not o.played and t >= o.clip then
		o.played = true
		h.clipT, h.nextT = t, t + 5
		act(o.over and "vault" or dot(o.way, { L.f[2], -L.f[1], 0 }) > 0 and "slipr" or "slipl", 0.12, nil, true)
		sound("whoosh", 0.9, L.p)
	end
	if u >= 1 and not o.felt then
		o.felt = true
		local at = along(L.p, o.way, -1)
		dust(at, 1.2)
		sound(o.over and "step" or "rubble", o.over and 0.9 or 0.35, at)
		rumble(0.14, o.over and 0.6 or 0.3)
		shake(o.over and 0.35 or 0.15)
		h.speed = h.speed * 0.92
		Fx.front(at, 6, 0.4, true)
	end
	if u >= 1 and o.played and t > o.clip + 0.5 then h.edge = nil end
end
Wall.asks = function(cam, o)
	if BTN.fast.hit then o.go = true end
	if BTN.jump.hit then o.hop = true end
	if BTN.low.hit then o.quit = true end
	o.up = not o.quit and dot(cam.f, o.n) < 0.05 and (o.go or BTN.fast.down or BTN.jump.down or cam.f[3] > 0.32 and not o.stops)
end
Wall.come = function(cam, dt)
	local h = L.hero
	local o = h.wall
	if o.skate then
		local u = clamp((now() - o.t0) / o.T, 0, 1)
		o.pace = o.pace + (math.max(0.85 * o.v0, o.pace) - o.pace) * ease(4, dt)
		local u2 = math.min(u + dt / o.T, 1)
		L.move.lead("wall", along(scale(o.skate, o.pace), o.n, -o.y * ((1 - u) * (1 - u) - (1 - u2) * (1 - u2)) / math.max(dt, 0.001)))
		h.speed, h.dir, h.wish = len(L.v), unit(L.v, h.dir), nil
		o.left, o.time = o.y * (1 - u) * (1 - u), math.max(o.T * (1 - u), 0.02)
		Wall.asks(cam, o)
		local away = dot(cam.f, o.n) > 0.2
		h.wish = away and cam.f or nil
		if u < 0.6 and (o.go or BTN.jump.hit) or away and Wall.clear(o.n, (o.left + 1) / clamp(-dot(h.dir, o.n), 0.05, 1)) then h.wall, h.tuck, h.wish = nil, false, cam.f end
		return
	end
	local u = clamp(o.left / o.s, 0, 1)
	local v = math.sqrt(o.v1 * o.v1 + math.max(o.v0 * o.v0 - o.v1 * o.v1, 0) * u)
	L.move.lead("wall", scale(h.dir, v)); h.speed = v
	o.left = o.left - v * dt * (L.stop and now() < L.stop and 0.05 or 1)
	o.time = math.max(2 * o.left / (v + o.v1), 0.02)
	Wall.asks(cam, o)
	if u > 0.35 and dot(cam.f, o.n) > 0.2 then
		h.wish = cam.f
		if Wall.clear(o.n, o.left + 1) then h.wall, h.tuck = nil, false end
	end
end
Wall.hold = function(kind, n, at, v)
	if (L.tail or 0) > 0 and L.carried then
		local _, _, u = bodyAxes(true)
		local d = L.behind(u)
		L.p, Cam.slip, L.tail = plus(L.p, d), plus(Cam.slip or { 0, 0, 0 }, d), 0
	end
	if L.has then Hit.drop = true end
	local flew = L.hero ~= nil
	if flew then heroOff("wall") end
	local goal = along(at, n, 1)
	if L.ground < 0.2 then goal[3] = goal[3] + 0.2 - math.max(L.ground, -0.5) end
	L.state.go("wall", { kind = kind, flew = flew, t0 = now(), n = n, at = at, from = L.p, goal = goal, v = v, dustT = 0, reach = 0.09, s = Wall.other(), power = clamp((v - 20) / 150, 0.1, 1.25) })
	L.hurt, L.stun, L.flare, L.ride, L.dir = nil, nil, nil, nil, nil
	L.move.lead("wall", { 0, 0, 0 }); L.at, L.nose, L.floorZ, L.about, L.thrust = nil, 0, nil, nil, nil
	for k, x in pairs({ hum = 0.1, wind = 0.02 }) do if L[k] then L[k].level = x end end
	return L.wall
end
Wall.mark = function(o)
	local q, n, power = o.at, o.n, o.power
	if power > 0.62 then Hit.smash({ at = q, n = n }, 10 + 62 * power)
	else
		local floor = L.p[3] - 1 - math.min(L.ground, 40)
		Fx.crack(along(q, n, 0.02), n, 0.45 + 0.6 * power, true)
		for i = 0, 2 do Fx.after(0.03 * i, function() Fx.puff("ent_dst_concrete", along({ q[1] + drift(i, 3) * 0.5 * i, q[2] + drift(i, 5) * 0.5 * i, q[3] - 0.2 * i }, n, 0.12), 0.5 + 0.6 * power, 0.9) end) end
		sound("wall", 0.55 + 0.5 * power, q)
		shake(0.5 + 0.7 * power)
		rumble(0.28, 0.85)
		Cam.kick, Cam.dipv = 4 + 6 * power, (Cam.dipv or 0) - 2
		dust(along(q, n, 0.2), 1.4 + 1.5 * power)
		ring(along(q, n, 0.15), n, 0.8 + power, 0.7, 11, 0.4)
		Fx.bits(along(q, n, 0.25), math.floor(3 + 6 * power), 1.4 + 1.8 * power, 1.2, floor, scale(n, 1.6 + 2.4 * power))
		Fx.front(along(q, n, 0.5), 6, 0.5, true)
		Fx.after(0.4, function() sound("rubble", 0.5, q) end)
	end
	if o.catch then
		local hand = along(along(q, cross({ 0, 0, 1 }, n), o.s == "" and 0.36 or -0.36), { 0, 0, 1 }, 0.44)
		Fx.after(0.05, function() Fx.crack(along(hand, n, 0.02), n, 0.35 + 0.3 * power, true); dust(along(hand, n, 0.15), 0.8) end)
	end
	L.stop = now() + 0.04
end
Wall.land = function()
	local o = L.hero.wall
	local q, n, _, e = ray(L.p, along(L.p, o.n, -3.2), SOLID)
	L.hero.wall = nil
	if not q or not Wall.flat(n) or e and Hit.sort(Hit.whole(e)) then
		Wall.skip = now() + 0.3
		if o.skate then
			local h = L.hero
			h.speed, h.dir, h.wish, h.tuck, h.clipT = o.pace, o.skate, o.skate, false, now() - 1
			L.move.lead("wall", scale(h.dir, h.speed))
			Wall.say("no wall where they would have touched it: on, at %.0f m/s", o.pace)
		else heroOff("brake") end
		return
	end
	if o.skate then
		local w = Wall.hold("skate", n, q, o.v0)
		w.to, w.side, w.pace, w.lost, w.quit, w.go = o.skate, o.side, o.pace, 0, o.quit, o.go or o.hop
		act(o.side > 0 and "wallskatel" or "wallskater", 0.08)
		sound("wall", 0.4 + 0.3 * w.power, q)
		shake(0.3)
		rumble(0.18, 0.55)
		dust(along(q, n, 0.2), 1.2)
		return
	end
	o.up = o.up and Wall.room(n, q)
	if o.flip and not (o.up or o.go or o.quit or (L.ahead or 0) > 0.3) and L.ground > 1.2 and Anim.of("wallflip").ready then
		local w = Wall.hold("flip", n, q, o.v0)
		act(Wall.clip("wallflip"), 0.07)
		Wall.mark(w)
		return
	end
	local w = Wall.hold(o.up and "run" or "feet", n, q, o.v0)
	w.go, w.quit = o.go, o.quit or o.stops and (L.ahead or 0) <= 0.3 or nil
	if o.up then
		w.power = math.min(w.power, 0.6)
		act(w.s == "" and "wallrunl" or "wallrunr", 0.11)
		Wall.say("up it on foot, they came with %.0f m/s", o.v0)
	else act(Wall.clip(o.v0 > CFG.wall_hard and "wallhard" or "wallhit"), 0.07) end
	Wall.mark(w)
end
Wall.catch = function(n, at, v, time, why, e, dt)
	local stops = not Wall.wants()
	local o = Wall.hold("feet", n, at, v)
	o.catch, o.reach, o.wait, o.quit = true, clamp(time, 0.06, CFG.wall_reach), true, stops or nil
	local flown = math.min(dt or 0, 0.6 * o.reach)
	act(o.s == "" and "wallcatchl" or "wallcatchr", 0.07, nil, true, o.reach - flown)
	o.t0, o.skip = o.t0 - flown, math.min(bodyAge(), 0.1) - flown
	sound("whoosh", 1, L.p)
	Wall.say("caught it late at %.0f m/s, why: %s%s", v, why or "nobody saw it coming", e and ", a thing: " .. tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)) or "")
end
Wall.kick = function(cam, ip)
	local t, o = now(), L.wall
	local n = o.n
	local steer = len(ip) > 0.3 and unit(ip) or nil
	local back = steer and dot(steer, n) > 0.35 and dot(cam.f, n) < 0.15 or nil
	local goal = back and steer or dot(cam.f, n) > 0.05 and cam.f or nil
	act(Wall.clip("wallkick"), 0.14)
	L.state.go("fast", { t0 = t, burst = t + 0.21, fresh = true, kicked = n, back = back, dir = n, speed = 34, gear = 1, turn = 0, moodT = t + 9 + 5 * math.random() })
	local h = L.hero
	if goal then
		local s = dot(cross(n, goal), { 0, 0, 1 }) >= 0 and 1 or -1
		face(yawOf(unit({ n[1], n[2], 0 }, L.f)))
		L.a, L.av = { math.acos(clamp(n[3], -1, 1)), PI * s, math.asin(clamp(n[3], -1, 1)) }, { 0, 0, 0 }
		h.goal = unit(along(scale(n, 0.55), goal, 1), n)
	else
		h.goal = unit(along(along({ 0, 0, 1 }, n, Wall.room(n, o.at) and 0.3 or 1.2), steer and { steer[1], steer[2], 0 } or n, 0.12), n)
		h.facade = { n = n, t0 = t, seen = t }
	end
	L.at, L.spinT = nil, 0
	L.bursts = (L.bursts or 0) + 1
	L.hums()
	sound("takeoff", 0.6, L.p)
	rumble(0.25, 0.4)
	Fx.after(0.16, function()
		Fx.puff("ent_dst_concrete", along(o.at, n, 0.1), 0.8, 0.9)
		dust(along(o.at, n, 0.3), 1.8)
		ring(along(o.at, n, 0.3), n, 1.1, 0.8, 11, 0.4)
		sound("rubble", 0.55, o.at)
		shake(0.5)
	end)
	Wall.say("off it again, %s", goal and (back and "to where the stick points" or "to where they look") or "up along it")
end
Wall.run = function(cam, dt)
	local t, o = now(), L.wall
	local age = t - o.t0
	local up = unit(along({ 0, 0, 1 }, o.n, -o.n[3]))
	local v = 7.5 + 11 * age
	L.move.lead("wall", scale(up, v))
	local go = along(o.goal, up, v * dt)
	local q, n = ray(along(go, o.n, 0.3), along(go, o.n, -1.6), SOLID)
	if q and Wall.flat(n) then
		o.n = unit(mix(o.n, n, ease(14, dt)), n)
		go = along(go, o.n, (1 - dot(minus(go, q), o.n)) * ease(18, dt))
		o.at = q
	end
	o.goal = go
	local i = age > 0.4 and 3 or age > 0.23 and 2 or age > 0.05 and 1 or 0
	if i > (o.step or 0) then
		o.step = i
		local foot = along(along(o.at, up, -0.1), cross({ 0, 0, 1 }, o.n), (i % 2 == 1) == (o.s == "") and -0.12 or 0.12)
		sound("step", 1.2, foot)
		if i > 1 then sound("wall", 0.25 + 0.1 * i, foot); Fx.crack(along(foot, o.n, 0.02), o.n, 0.22 + 0.08 * i, true) end
		Fx.puff("ent_dst_concrete", along(foot, o.n, 0.1), 0.4, 0.8)
		dust(along(foot, o.n, 0.15), 0.7 + 0.2 * i)
		rumble(0.08, 0.5)
		shake(0.25)
	end
	if age < 0.49 and (q or age < 0.12) and not ray(go, along(go, up, 2.2), SOLID) then return end
	L.state.go("fast", { t0 = t, burst = t, fresh = true, dir = unit(along(up, o.n, 0.12)), speed = clamp(0.5 * o.v, 30, CFG.hero_gears[1]), gear = 1, turn = 0, moodT = t + 9 + 5 * math.random(), facade = { n = o.n, t0 = t, seen = t }, clipT = t, nextT = t + 6 })
	L.at, L.spinT = nil, 0
	L.bursts = (L.bursts or 0) + 1
	L.hums()
	sound("takeoff", 0.6, L.p)
end
Wall.climb = function(cam, want)
	local t, h = now(), L.hero
	local o = h.facade
	local q, n, far = ray(L.p, along(L.p, o.n, -9), 1)
	if q and Wall.flat(n) then o.seen, o.n = t, unit(mix(o.n, n, 0.2), n) end
	if dot(cam.f, o.n) > -0.1 or t - o.t0 > 7 or t - o.seen > 0.1 then h.facade = nil; return want end
	local go = along({ 0, 0, 1 }, o.n, clamp((1.9 - (far or 1.9)) * 0.3, -0.25, 0.35))
	local side = cross({ 0, 0, 1 }, o.n)
	go = along(go, side, 0.7 * dot(L.ip or { 0, 0, 0 }, side))
	local over, m = ray(L.p, along(L.p, h.dir, math.max(h.speed * 0.3, 6)), 1)
	if over and m[3] < 0.3 and dot(m, o.n) < 0.8 then go = along(go, o.n, 0.9) end
	return go
end
Wall.tick = function(cam, dt)
	local o, t = L.wall, now()
	local age, ip = t - o.t0, stick(cam)
	L.move.lead("wall", { 0, 0, 0 }); L.ip = ip
	L.ahead = dot(ip, unit({ cam.f[1], cam.f[2], 0 }, L.f))
	L.felt = scale(L.felt or { 0, 0, 0 }, math.exp(-8 * dt))
	L.ground, L.water = groundUnder(L.p, 140), waterUnder(L.p)
	if o.kind == "palm" then Wall.palms(cam, dt); L.turnOver(dt); place(); return end
	if o.kind == "skate" then Wall.skates(cam, dt); L.turnOver(dt); place(); return end
	if o.kind == "flip" and age >= 0.18 then Wall.flips(cam, dt); L.turnOver(dt); place(); return end
	local run = o.kind == "run"
	if run then Wall.run(cam, dt); if not L.wall then place(); return end end
	local yaw = yawOf(unit({ -o.n[1], -o.n[2], 0 }, L.f))
	face(L.yaw + clamp(wrap(yaw - L.yaw) * ease(16, dt), -9 * dt, 9 * dt))
	L.spinT = 0
	local off = run and -0.29 * smooth(age / 0.3) or o.catch and -0.17 * math.sin(PI * clamp((age + o.skip - 0.1) / 0.32, 0, 1)) or 0
	local u, was = clamp(age / o.reach, 0, 1), L.p
	L.p = along(mix(o.from, o.goal, o.catch and 1 - (1 - u) * (1 - u) or smooth(u)), o.n, off)
	if o.catch and u < 1 then
		L.move.lead("wall", scale(minus(o.goal, o.from), 2 * (1 - u) / o.reach))
		Hit.people(was)
	end
	if o.wait and age >= o.reach then o.wait = nil; Wall.mark(o) end
	local want = { Wall.lean(o.n) + (run and 0.85 * smooth(age / 0.3) or 0), 0, 0 }
	L.at = L.at or { L.a[1], L.a[2], L.a[3] }
	for i = 1, 3 do L.at[i] = L.at[i] + clamp(want[i] - L.at[i], -9.3 * dt, 9.3 * dt) end
	spring(L.a, L.av, L.at, 620, 1, dt)
	L.turnOver(dt)
	place()
	if run or o.kind == "flip" then return end
	if t > o.dustT and age > o.reach and age < 1.2 then
		o.dustT = t + 0.13
		dust({ o.at[1] + o.n[1] * 0.3 + drift(t * 9, 3) * 0.6, o.at[2] + o.n[2] * 0.3 + drift(t * 9, 5) * 0.6, o.at[3] - 0.3 - 1.4 * age }, 0.7 + 0.4 * o.power, nil, 0.4)
	end
	if o.off then
		if t - o.off > 0.25 then
			L.state.go("hover")
			L.brakeT, L.t0, L.stillT, L.kick, L.kicked = t, t - 1, t, t - 1, true
			L.move.lead("wall", along({ 0, 0, 0.5 }, o.n, 3.2))
		end
		return
	end
	if o.catch and age < 0.4 then Wall.asks(cam, o) end
	if not bodyIs(Wall.clip("wallcling")) and (not Anim.body or bodyAge() > Anim.body.c.s - 0.3) then act(Wall.clip("wallcling"), 0.3) end
	local since = age - (o.catch and 0.16 or 0)
	local into = not o.flew and len(ip) > 0.3 and dot(unit(ip), o.n) < -0.5
	local steer = not into and len(ip) > 0.45 and since > (o.power > 0.6 and 0.5 or 0.42)
	if since > 0.2 and (BTN.fast.hit or o.go) or o.flew and (since > 0.2 and (BTN.jump.hit or o.up) or steer) then Wall.kick(cam, ip); return end
	if since > 0.2 and (BTN.low.hit or BTN.grab.hit or BTN.jump.hit or o.quit) or steer or len(ip) < 0.3 and since > CFG.wall_rest or age > 2 then
		o.off = t
		act(Wall.clip("walloff"), 0.15)
		Wall.say("let go of it")
	end
end

E.Wall = Wall
end
