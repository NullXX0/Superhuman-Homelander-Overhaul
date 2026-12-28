-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E, X)
local Hit, call, L, exists, coords, now, Tk, gravity, minus, Anim = E.Hit, E.call, E.L, E.exists, E.coords, E.now, E.Tk, E.gravity, E.minus, E.Anim
local sound, setVelocity, unit, ray, along, dot, setCoords, clamp = E.sound, E.setVelocity, E.unit, E.ray, E.along, E.dot, E.setCoords, E.clamp
local rumble, len, scale, smooth = E.rumble, E.len, E.scale, E.smooth
local say, yes, apart, theirs = X.own.say, X.own.yes, X.own.apart, X.own.theirs
local K = E.CFG.combo
local HIGH, HOP = 6.5, 0.32

local function weight(m) local k = Hit.what[m.e]; return k and k.mass or call("ENTITY::_GET_ENTITY_MASS", "h->f32", m.e) or 0 end
X.winds = function() return X.ham ~= nil and not X.ham.go end
X.busy = function() return X.ham ~= nil end
X.hammer = function(cam)
	if X.ham then return not X.ham.go end
	local g, best, most = E.H(), nil, K.hammer_mass
	if K.hammer <= 0 or not g or g.windT or g.go or not L.on or L.stun or L.wall or L.down or L.ground <= K.hammer_low or L.water and L.water < L.ground then return false end
	for _, m in ipairs(g.list) do
		if m.kind == "ped" then if not m.dead then return false end
		elseif m.phase == "hold" and not m.rail and not m.gone and m.r <= 7 and weight(m) >= most then best, most = m, weight(m) end
	end
	local p = best and exists(best.e) and coords(best.e)
	if not p or best.kind == "car" and Hit.saint(best.e) then return false end
	local e, t = best.e, now()
	Tk.leave(best)
	Hit.mine[e] = true
	gravity(e, false)
	while E.H() do Tk.putDown(E.H().list[#E.H().list]) end
	X.ham = { e = e, kind = best.kind, r = best.r, mass = most, t0 = t, rel = minus(p, L.p), from = L.p[3], add = math.min(K.hammer, most / 12000) }
	if L.hero then
		local own = "hhammer"
		local c = Anim.of(own)
		E.act(c and c.ready and own or "hthrow", 0.1, nil, true)
	end
	sound("strain", 0.9, p)
	return true
end
local function letGo(o)
	Hit.mine[o.e] = nil
	X.ham = nil
	if L.through == o.e then L.through = nil end
	if exists(o.e) then gravity(o.e, true) end
end
local function giveBack(o, why)
	local e = o.e
	letGo(o)
	say("hammer", "broken off: %s", why)
	if not exists(e) then return end
	if L.on and E.BTN.flies and E.BTN.grab.down and L.ground > K.hammer_back and not E.H() then setVelocity(e, L.v); E.take(e, o.kind, L.p, 1, 0); return end
	local v = L.on and L.v or { 0, 0, 0 }
	setVelocity(e, v)
	if o.kind == "car" then Tk.fallen(e, v, now() + 10) end
end
local function meets(e, a, b)
	local dir, last, skips = unit(minus(b, a)), nil, 0
	while skips < 5 do
		local q, n, _, x = ray(a, b, 31, last or e)
		if not q then return nil end
		local pass = x and (x == e or x == E.me() or Hit.mine[x] or yes("ENTITY::IS_ENTITY_A_PED", x) and call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", x, false) == e or Hit.thin(x, q))
		if not x then
			local near = 0
			for i = 0, 3 do
				local c = { q[1] + math.cos(i * 1.571 + 0.4) * 0.9, q[2] + math.sin(i * 1.571 + 0.4) * 0.9, q[3] + 0.4 }
				if ray(c, { c[1], c[2], c[3] - 1.4 }, E.SOLID, e) then near = near + 1 end
			end
			pass = near < 2 and n[3] > 0.2
		end
		if not pass then return q, n, x end
		a, last, skips = along(q, dir, 0.15), x ~= e and x or nil, skips + 1
		if dot(minus(b, a), dir) <= 0 then return nil end
	end
end
local function arrives(o, at, x, dir, speed, t, n)
	local e = o.e
	local calm = theirs(at, 12)
	if not calm and (x or n and n[3] < 0.6) then calm = not ray({ at[1], at[2], at[3] + 0.3 }, { at[1], at[2], at[3] - 4 }, 1, e) end
	letGo(o)
	local k = x and Hit.sort(x)
	if k and (k.story or k.kind == "car" and Hit.saint(x)) then x = nil end
	Hit.seen[e] = t + 0.6
	X.clear = { e = e, t = t + 0.8 }
	L.through, L.throughT = e, t + 0.6
	local p = along(at, dir, -0.6 * math.min(o.r, 5))
	if o.put then setCoords(e, p) end
	local m = { e = e, kind = o.kind, r = o.r, heavy = 1, k = 1, p = p, dir = dir, speed = clamp(speed + 25, 45, 170), t0 = t, calm = calm }
	setVelocity(e, { dir[1] * 0.3 * speed + L.f[1] * 5, dir[2] * 0.3 * speed + L.f[2] * 5, 0 })
	Tk.impact(m, at, x)
	sound("hammer", 0.7 + o.add, at)
	rumble(0.3, 1)
	X.heft = { add = o.add, t = t }
	say("hammer", "a %s of %.0f kg meets %s at %.0f m/s, %.0f m further down, the blow is worth %.2f more%s", o.kind == "car" and "car" or "thing", o.mass, x and "somebody" or "the ground", m.speed, o.from - L.p[3], o.add, calm and ", no blast" or "")
end
X.extra = function() local o = X.heft; return o and now() - o.t < 1.2 and o.add or 0 end
X.wide = function() return 1 + 0.86 * X.extra() end
local function swing(cam, t, dt)
	local o = X.ham
	local e = o.e
	local p = exists(e) and coords(e)
	if not p then letGo(o); return end
	local strikes = L.slam ~= nil or L.hero ~= nil and L.hero.strike ~= nil
	if not o.go then
		if not L.on or L.stun or L.wall or L.down or strikes or L.hero and L.hero.wall then giveBack(o, "something came in between"); return end
		if E.BTN.jump.hit then giveBack(o, "A"); return end
		local waits = L.force.load(o, t)
		local u = clamp((t - o.t0) / 0.3, 0, 1)
		if not waits and t > (o.buzz or 0) then o.buzz = t + 0.08; rumble(0.1, 0.15 + 0.5 * u) end
		if u >= 1 then
			o.go = t
			o.held = minus(p, L.p)
			L.strikeOn(cam)
			L.wound = o.k
			local s, miss = L.slam and L.smash, HIGH - L.ground
			if s then s.hop = 0.04 end
			if s and miss > 0 then
				s.hop, s.up, s.v0, s.done = HOP, clamp(miss / (HOP - 0.06), 5, 18), 0, true
				o.go = t + HOP
				say("hammer", "from %.1f m: a hop first", L.ground)
			end
		end
	elseif L.down and t - L.down.t0 < 0.3 then
		arrives(o, { p[1], p[2], L.down.stand - 1 }, nil, { 0, 0, -1 }, len(o.v or { 0, 0, 0 }), t)
		return
	elseif not strikes or t - o.go > 12 then giveBack(o, E.BTN.jump.down and "A" or "no blow any more"); return end
	local speed = len(L.v)
	local dir = L.hero and L.hero.strike and L.hero.dir or { 0, 0, -1 }
	local rel
	if o.go and t >= o.go then
		local to = scale(dir, clamp(2.4 + o.r, 4, 7))
		if dir[3] < -0.9 then to = along(to, L.f, math.min(o.r, 5) + 1.5) end
		rel = along(scale(o.held, 1), minus(to, o.held), smooth((t - o.go) / 0.22))
		o.v = L.v
	elseif o.go then rel = o.held
	else rel = along(o.rel, { 0, 0, 1 }, 1.5 * smooth((t - o.t0) / 0.18)) end
	local q = { L.p[1] + rel[1], L.p[2] + rel[2], L.p[3] + rel[3] }
	Hit.seen[e] = t + 0.3
	L.through, L.throughT = e, t + 0.15
	apart(e)
	if o.kind == "car" and t > (o.spareT or 0) then o.spareT = t + 0.5; Hit.spare(e, 2) end
	if o.go and t >= o.go then
		local a = o.put and q or p
		local at, n, x = meets(e, a, along(a, dir, 0.6 * math.min(o.r, 5) + speed * dt * 1.6))
		if at then arrives(o, at, x, dir, speed, t, n); return end
	end
	if speed > E.CFG.hang_quick then
		o.put = true
		setCoords(e, q)
		setVelocity(e, { 0, 0, 0 })
	else
		o.put = nil
		local miss = minus(q, p)
		if len(miss) > 6 then miss = scale(miss, 6 / len(miss)) end
		setVelocity(e, along(L.v, miss, 14))
	end
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e, 0, 0, 0)
end
return { swing = swing, letGo = letGo }
end
