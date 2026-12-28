-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local L, BTN, CFG, Anim, Fx, Cam, Tk, Hit = E.L, E.BTN, E.CFG, E.Anim, E.Fx, E.Cam, E.Tk, E.Hit
local now, log, call, me, J = E.now, E.log, E.call, E.me, E.J
local clamp, smooth, ease, len, unit, scale, along, minus, mix, dot, flat, wrap, yawOf = E.clamp, E.smooth, E.ease, E.len, E.unit, E.scale, E.along, E.minus, E.mix, E.dot, E.flat, E.wrap, E.yawOf
local ray, SOLID, stick, face, place, spring, slide = E.ray, E.SOLID, E.stick, E.face, E.place, E.spring, E.slide
local act, bodyBusy, sound, rumble, shake, dust, heroOff = E.act, E.bodyBusy, E.sound, E.rumble, E.shake, E.dust, E.heroOff
local C = CFG.seize
local X = { said = 0, waitT = 0 }
local HIT = 0.17
local HOP, THERE, FREE, RISE = 0.3, 0.134, 0.86, 1.27
local FAR, THICK = 1.2, 0.17

local LAST = 0.24
local BESIDE = { { 0.8, 0 }, { -0.8, 0 }, { 0, 0.9 }, { 1.5, 0 }, { -1.5, 0 }, { 0, -0.9 }, { 2.3, 0 }, { -2.3, 0 }, { 1.5, 0.9 }, { -1.5, 0.9 }, { 3, 0 }, { -3, 0 } }

local function say(...) X.said = X.said + 1; if X.said <= 40 then log("check: held by hand, " .. string.format(...)) end end
local function begins(o)
	if L.hero then heroOff() end
	L.catch, L.toss, L.floorZ, L.ride, L.spinT, L.flare = nil, nil, nil, nil, 0, nil
	L.kick, L.kicked = math.min(L.kick or now(), now()), true
	X.o = o
end
X.off = function(why)
	local o = X.o
	if not o or o.freed and not o.over and why == "into the ground" then return end
	X.o, X.waitT = nil, now() + 0.8
	L.brakeT, L.at, L.nose = now() - 0.3, nil, 0
	if o.wall and o.hit then say("held at the wall %.1f s, %d blows, %s; their back was %.2f m from it at most", now() - o.hitT, o.deep, type(why) == "string" and why or "let go", o.most or 0) end
end
local function seen(cam) return (L.fights.w or 0) > 0 and L.fights.eye or cam end
local function lies(lean, stiff, dt)
	spring(L.a, L.av, { lean, 0, 0 }, stiff, 1, dt)
	L.at = { L.a[1], L.a[2], L.a[3] }
	L.turnOver(dt)
	place()
end
local function turns(to, dt)
	L.spinT = clamp(wrap(yawOf(to) - L.yaw) * 18, -14, 14)
	face(L.yaw + L.spinT * dt)
end

local function can(t)
	local g, h = L.seize.o, L.hero
	if X.o or not g or g.at ~= "hold" or g.save or g.windT or g.outT or g.dropT or C.pin_from <= 0 then return false end
	if (t < X.waitT or BTN.jump.down or BTN.low.down) and t - (X.sureT or -9) > 0.3 then return false end
	return not (h and (t < h.burst or h.strike or h.wall or h.facade) or L.flare or L.slam or L.stun or L.sink or not (Anim.of("gslam").ready and Anim.of("gpin").ready))
end
local function stands(q, n, e, what)
	if math.abs(n[3]) > 0.6 or what and (not E.exists(what) or Hit.mine[what] or len(E.velocity(what)) > 0.3 or call("ENTITY::GET_ENTITY_TYPE", "h->i32", what) ~= 3) then return false end
	local out = unit(flat(n))
	local side, met = { out[2], -out[1], 0 }, { false, false }
	for i, w in ipairs({ { 0.5, 0 }, { -0.5, 0 }, { 0, 0.7 }, { 0, -0.7 } }) do
		local a = along(along(along(q, side, w[1]), { 0, 0, 1 }, w[2]), out, 1)
		if ray(a, along(a, out, -2), SOLID, e) then met[i < 3 and 1 or 2] = true end
	end
	return met[1] and met[2]
end
X.takes = function(q, n)
	local t, g = now(), L.seize.o
	if not can(t) then return false end
	if not X.seenT or t - X.seenT > 0.1 then
		local _, _, _, what = ray(along(q, n, 0.5), along(q, n, -0.5), SOLID, g.m.e)
		X.seenT, X.fits = t, stands(q, n, g.m.e, what)
	end
	if X.fits and len(minus(q, L.p)) < C.pin_time * len(L.v) + FAR + 2 then X.sureT = t end
	return X.fits
end
X.look = function()
	local g, t = L.seize.o, now()
	if not can(t) then return false end
	local s = len(L.v)
	if s < C.pin_from then return false end
	local dir, e = unit(L.v), g.m.e
	local q, n, d, what = ray(L.p, along(L.p, dir, s * C.pin_time + FAR), SOLID, e)
	if not q or -dot(dir, n) < 0.35 or -dot(dir, n) * s < C.pin_from or not stands(q, n, e, what) then return false end
	local out = unit(flat(n))
	local side = { out[2], -out[1], 0 }
	local function flatAt(q, tells)
		for _, w in ipairs({ { 0.5, 0 }, { -0.5, 0 }, { 0, 0.6 }, { 0, -0.6 } }) do
			local a = along(along(along(q, side, w[1]), { 0, 0, 1 }, w[2]), out, 0.8)
			local p, m, far, other = ray(a, along(a, out, -1.3), SOLID, e, 7)
			if not p or other or math.abs((far or len(minus(p, a))) - 0.8) > 0.35 or dot(m, n) < 0.85 then return false end
		end
		local pane, name = Fx.marks.pane(q, n)
		if tells and X.told ~= name then X.told = name; say("the wall there is %s%s", name, pane and ": a window, no place for a back" or "") end
		return not pane
	end
	local function niche(q)
		for _, w in ipairs({ 2.2, -2.2 }) do
			local a = along(along(q, side, w), out, 2)
			local p, _, far = ray(a, along(a, out, -2.6), SOLID, e, 7)
			if p and 2 - (far or len(minus(p, a))) > 0.4 then return true end
		end
		return false
	end
	local plain = flatAt(q, true)
	if not plain or niche(q) then
		local found = nil
		for _ = 1, d < LAST * s + FAR + 1 and #BESIDE or 4 do
			X.k = (X.k or 0) % #BESIDE + 1
			local w = BESIDE[X.k]
			local a = along(along(along(q, side, w[1]), { 0, 0, 1 }, w[2]), out, 1.6)
			local p, m, _, other = nil, nil, nil, nil
			if math.max(math.abs(w[1]), math.abs(w[2])) < 0.35 * d then p, m, _, other = ray(a, along(a, out, -2.4), SOLID, e) end
			if p and not other and dot(m, n) > 0.85 and flatAt(p) and not niche(p) and not ray(L.p, along(p, out, 0.5), SOLID, e) then found = { p, m }; break end
		end
		if found then
			q, n = found[1], found[2]
			out = unit(flat(n))
		elseif d > LAST * s + FAR + 1 then return false end
	end
	X.seenT, X.sureT = nil, nil
	local goal = along(q, out, FAR)
	local time = clamp(len(minus(goal, L.p)) / s, 0.18, 0.42)
	begins({ wall = out, q = q, slope = n, from = L.p, goal = goal, t0 = t, hitT = t + time, s = s, e = e, p = g.m.p, line = scale(out, -1), n = 2, wide = 4.4, tilt = 0.1, near = FAR, deep = 0 })
	sound("whoosh", 1, L.p)
	return true
end
local function hits(o)
	local k = clamp((o.s - 5) / 70, 0.15, 1)
	local q, n = o.q, o.slope
	o.hit = true
	Fx.crack(along(q, n, 0.02), n, 0.8 + 1.2 * k, true)
	Fx.bits(q, math.floor(3 + 7 * k), 2.6, 3, q[3] - 1)
	dust(along(q, n, 0.3), 2 + 2.4 * k)
	sound("wall", 0.7 + 0.5 * k, q)
	sound("body", 1, q)
	if k > 0.4 then sound("hammer", 0.4 + 0.5 * k, q) end
	Fx.after(0.05, function() L.panes.hit(along(q, n, 1), scale(n, -1), 4 + 6 * k, 4) end)
	Fx.after(0.22, function() sound("rubble", 0.5 + 0.5 * k, q); dust(along({ q[1], q[2], q[3] - 0.8 }, n, 0.5), 1.6 + 1.6 * k) end)
	shake(0.5 + 0.7 * k)
	rumble(0.25, 0.6 + 0.4 * k)
	Cam.kick = math.max(Cam.kick or 0, 4 + 5 * k)
	L.bend.pulse(-0.05 - 0.08 * k, 0.04, 0.3)
	call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", o.e, math.floor(8 + 22 * k), 0, me(), false, J("WEAPON_UNARMED"))
	Tk.cry(o.e)
	L.crowd.event("fight", q, nil, o.e)
	say("into the wall at %.0f m/s", o.s)
end
X.deeper = function()
	local o = X.o
	if not o or not o.wall or not o.hit then return end
	o.deep = math.min(o.deep + 1, 5)
	local at = along(o.q, o.wall, -0.04 * o.deep)
	Fx.crack(at, o.slope, 1 + 0.4 * o.deep, true)
	Fx.bits(at, 4 + 2 * o.deep, 2.8, 3, at[3] - 1)
	dust(along(at, o.wall, 0.4), 1.8 + 0.6 * o.deep)
	sound("wall", 0.9, at)
	Fx.after(0.15, function() sound("rubble", 0.7, at) end)
	shake(0.5 + 0.1 * o.deep)
	if o.deep > 1 then L.panes.hit(along(at, o.wall, 1), scale(o.wall, -1), 5 + 2 * o.deep, 3) end
end
local function wall(o, cam, dt)
	local t, g = now(), L.seize.o
	turns(o.line, dt)
	if not o.hit then
		if not o.went then o.went = true; o.t0, o.hitT = o.t0 - dt, o.hitT - dt end
		if t >= o.hitT - HIT and not o.on then
			o.on = true
			act("gslam", 0.1, clamp((t - o.hitT + HIT) / Anim.of("gslam").s, 0, 0.2), true)
		elseif not o.on then act("ghold", 0.14) end
		local u = clamp((t - o.t0) / (o.hitT - o.t0), 0, 1)
		L.p = mix(o.from, o.goal, u)
		L.move.lead("pin", u < 1 and scale(minus(o.goal, o.from), 1 / (o.hitT - o.t0)) or { 0, 0, 0 })
		lies(0.1 * u, 260, dt)
		if u >= 1 then hits(o) end
		return
	end
	local gap = dot(minus(g.m.p, o.q), o.wall)
	if t > o.hitT + 0.15 then o.most = math.max(o.most or 0, math.abs(gap)) end
	o.near = clamp(o.near + (THICK - 0.03 * math.min(o.deep, 3) - gap) * ease(14, dt), 0.84, 1.35)
	L.p = mix(L.p, along(o.q, o.wall, o.near), ease(30, dt))
	L.move.lead("pin", { 0, 0, 0 })
	lies(0.1, 190, dt)
	if g.windT or g.outT or g.dropT then X.off(g.dropT and "let go" or "a throw"); return end
	local ip = stick(seen(cam))
	o.awayT = dot(ip, o.wall) > 0.45 and (o.awayT or t) or nil
	local why = BTN.jump.hit and "A" or BTN.low.hit and "B" or BTN.fast.hit and "L3" or o.awayT and t - o.awayT > 0.12 and "the stick" or t > o.hitT + C.pin_stay and "long enough" or nil
	if why and not g.hitT then
		L.move.lead("pin", along(scale(o.wall, 5), { 0, 0, 1 }, 1))
		X.off(why)
		return
	end
	if not (bodyBusy("gslam", 0.12) or bodyBusy("ghit", 0.1) or bodyBusy("ghit2", 0.1) or bodyBusy("ghit3", 0.1)) then act("gpin", 0.18) end
end

X.dives = function()
	local g, t = L.seize.o, now()
	if X.o and X.o.wall and X.o.hit then X.off("down with them"); X.waitT = 0 end
	if X.o or not g or g.at ~= "hold" or C.dive <= 0 or not Anim.of("gdive").ready then return false end
	local under = math.min(E.groundUnder(L.p, 300), E.waterUnder(L.p) or 999)
	begins({ dive = true, e = g.m.e, p = g.m.p, line = unit(flat(L.f)), n = 2, wide = 5.4, look = -0.5, tilt = 1.8, t0 = t, top = L.p[3], v0 = L.v, hop = under < C.dive_from and HOP or 0 })
	sound("whoosh", 1, L.p)
	rumble(0.15, 0.4)
	return true
end
local function crashes(o, cam, dt)
	local t, g = now(), L.seize.o
	if not o.hit then
		local u = clamp((t - o.endT) / math.max(o.hitT - o.endT, 0.01), 0, 1)
		L.p = mix(o.from, o.goal, u)
		L.move.lead("pin", scale(minus(o.goal, o.from), 1 / math.max(o.hitT - o.endT, 0.01)))
		L.a, L.av = { o.lean * (1 - smooth(u)), 0, 0 }, { 0, 0, 0 }
		L.at = { L.a[1], 0, 0 }
		L.turnOver(dt)
		place()
		if u >= 1 then
			o.hit = true
			L.move.lead("pin", { 0, 0, 0 })
			local high = o.top - o.q[3]
			local k = clamp(0.45 + high / 60, 0.45, 1)
			L.impact.ground(o.q, o.n_, k, o.e)
			Tk.cry(o.e)
			L.crowd.event("slam", o.q, nil, o.e)
			say("down with them from %.0f m into the ground at %.0f m/s, strength %.2f", high, o.fast, k)
		end
		return
	end
	local age = t - o.hitT
	L.move.lead("pin", { 0, 0, 0 }); L.ground, L.water = 1, nil
	if not o.freed then
		if g then o.sunk = math.max(o.sunk or 0, g.m.p[3] - o.q[3]) end
		if age > FREE then
			o.freed = true
			L.seize.pushed("into the ground")
			call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", o.e, 500, 0, me(), false, J("WEAPON_UNARMED"))
		end
	else
		local away = age > FREE + 0.12 and (len(stick(seen(cam))) > 0.4 or BTN.jump.hit or BTN.fast.hit)
		if away or age > RISE + 0.35 then
			L.move.lead("pin", along(scale(stick(seen(cam)), 3), { 0, 0, 1 }, 3))
			o.over = true
			X.off("up again")
			return
		elseif age > RISE then L.p = along(o.goal, { 0, 0, 1 }, 0.7 * smooth((age - RISE) / 0.35)) end
	end
	lies(0, 260, dt)
end
local function dive(o, cam, dt)
	local t = now()
	if o.endT then crashes(o, cam, dt); return end
	local age = t - o.t0
	if BTN.jump.hit then
		L.catch = { a = 0, t0 = t, s = clamp(1.6 * math.max(L.ground, 1) / math.max(-L.v[3], 1), 0.15, 0.5), v = L.v[3] }
		X.off("out of the dive")
		say("out of the dive at %.0f m, %.0f m/s", L.ground, -L.v[3])
		return
	end
	local fall = age - o.hop
	local v = C.dive * smooth((fall - 0.05) / 0.5)
	local ip = stick(seen(cam))
	o.side = mix(o.side or flat(o.v0), scale(ip, 14), ease(5, dt))
	L.move.lead("pin", { o.side[1], o.side[2], o.v0[3] * math.exp(-10 * age) + (fall < 0 and 34 * math.sin(math.pi * age / o.hop) or 0) - v })
	local was, n = L.p, math.max(1, math.ceil(len(L.v) * dt / 1.2))
	for _ = 1, n do L.p = slide(L.p, scale(L.v, dt / n), true) end
	L.ground, L.water = E.groundUnder(L.p, 300), E.waterUnder(L.p)
	act("gdive", 0.22)
	lies(2.85 * (o.hop > 0 and smooth(age / o.hop) or 1), 150, dt)
	if v > 40 then
		L.air.tail(o.e, v)
		if not o.loud and v > 80 then o.loud = true; sound("surge", 0.8, L.p); shake(0.4) end
		rumble(0.05, 0.1 + 0.4 * v / C.dive)
	end
	if fall < 0.1 then return end
	local down, e, high = math.max(-L.v[3], 6), o.e, o.top
	if L.water and L.water < L.ground - 0.5 then
		if L.water < 2.4 + 0.2 * v then
			act("gpush", 0.06, 0.03 / Anim.of("gpush").s, true)
			sound("shove", 1, L.p)
			rumble(0.2, 0.8)
			say("dive from %.0f m up, %.0f m/s, pushed off %.1f m above the water", high - L.p[3] + L.water, down, L.water)
			L.seize.pushed()
			L.fights.drops(e, cam, high, down + 25)
		end
		return
	end
	local q, m, _, on = ray(L.p, along(L.p, { 0, 0, -1 }, 2 + THERE * down + down * dt), SOLID, e)
	if q then
		local ahead = along(q, flat(L.v), 0.5 * THERE)
		local q2, m2 = ray({ ahead[1], ahead[2], L.p[3] }, along(ahead, { 0, 0, -1 }, 1.5), SOLID, e)
		if q2 and math.abs(q2[3] - q[3]) < 1.5 then q, m = q2, m2 end
		o.q, o.n_, o.goal, o.from, o.fast, o.lean = q, m[3] > 0.4 and m or { 0, 0, 1 }, { q[1], q[2], q[3] + 1 }, L.p, down, L.a[1]
		o.endT = t
		local rest = clamp(len(minus(o.goal, L.p)) / down, 0.05, THERE)
		o.hitT = t + rest
		o.tilt, o.look, o.wide = 1.57, -0.35, 4.6
		local id = Anim.of("gcrash").ready and "gcrash" or "hero2"
		act(id, 0.05, id == "gcrash" and (THERE - rest) / Anim.of(id).s or 0.12, true)
		if on then say("onto a thing or a car") end
	elseif age > 0.7 + o.hop and len(minus(L.p, was)) < 0.15 * len(L.v) * dt then
		o.stuck = (o.stuck or 0) + dt
		if o.stuck > 0.2 then X.off("something is in the way"); say("something is in the way of the dive") end
	elseif age > 7 then X.off("no ground") end
end

X.holds = function() return X.o ~= nil and (X.o.dive or not X.o.hit) end
X.tick = function(cam, dt)
	local o, g = X.o, L.seize.o
	if not o then return end
	if o.freed then g = nil elseif not g or g.m.e ~= o.e then X.off(); place(); return end
	if g then o.p = g.m.p end
	if o.wall then wall(o, cam, dt) else dive(o, cam, dt) end
	if o.wall then L.ground, L.water = E.groundUnder(L.p, 140), E.waterUnder(L.p) end
end
return X
end
