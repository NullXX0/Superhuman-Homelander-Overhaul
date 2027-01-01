local bundled_hammer = (function()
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

end)()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local K = E.CFG.combo
local call, now, log = E.call, E.now, E.log
local dot, cross, len, unit, scale, along, minus = E.dot, E.cross, E.len, E.unit, E.scale, E.along, E.minus
local clamp, smooth = E.clamp, E.smooth
local exists, coords, velocity, setCoords, setRotation, setVelocity, ray, waterUnder, gravity = E.exists, E.coords, E.velocity, E.setCoords, E.setRotation, E.setVelocity, E.ray, E.waterUnder, E.gravity
local dust, sound, rumble, shake = E.dust, E.sound, E.rumble, E.shake
local L, Tk, Hit, Fx, Anim, CLIPS = E.L, E.Tk, E.Hit, E.Fx, E.Anim, E.CLIPS
local X = { set = {}, told = {}, air = {} }

local function say(name, fmt, ...)
	X.told[name] = (X.told[name] or 0) + 1
	if X.told[name] <= 60 then log("combo: " .. name .. ", " .. string.format(fmt, ...)) end
end
local function yes(name, e) return call(name, "h->b", e) == true end
local ARM = { hammer = "fhammer", hammerl = "fhammerl", setdown = "fsetdown" }
local function clip(id, other)
	local name = ARM[id] or "f" .. id
	local c = Anim.of(name)
	return c and c.ready and id or other
end
local function apart(e) call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", e, E.me(), true) end
local function foot(e)
	local x, y, z = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
	local s = { e = e }
	local m = Tk.middle(s)
	local h = s.half
	if not x then return h[3] - m[3], { 0, 0, 1 } end
	local u = { math.cos(y) * math.sin(x) * math.sin(z) + math.sin(y) * math.cos(z), math.sin(y) * math.sin(z) - math.cos(y) * math.sin(x) * math.cos(z), math.cos(x) * math.cos(y) }
	local f = { -math.sin(z) * math.cos(x), math.cos(z) * math.cos(x), math.sin(x) }
	local r = cross(f, u)
	return math.abs(r[3]) * h[1] + math.abs(f[3]) * h[2] + math.abs(u[3]) * h[3] - (r[3] * m[1] + f[3] * m[2] + u[3] * m[3]), u
end

local function release(o, held)
	if o.free then return end
	o.free = true
	local e = o.e
	if not exists(e) then return end
	if o.kind ~= "ped" then
		if not held then gravity(e, true) end
		return
	end
	if o.clip then pcall(vise.anim.stop, e, o.clip.dict, o.clip.clip, 0.25) end
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, false)
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, true, true, false)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, true)
end
X.gentle = function(m)
	if K.gentle <= 0 or not L.on or L.hero or L.slam or L.stun or L.wall then return false end
	if m.deaf or m.phase ~= "hold" or m.hung and m.kind ~= "ped" or m.rail or m.stuck or m.caught or len(L.v) > 8 or len(m.v) > K.gentle_still then return false end
	local e, p = m.e, coords(m.e)
	if not p then return false end
	local q, n, _, on = ray(p, { p[1], p[2], p[3] - 14 }, E.SOLID, e)
	local w = waterUnder(p)
	local sea = w and p[3] - 1 - w or nil
	if sea and q and sea < q[3] + 0.2 then sea = nil end
	if on and not sea then return false end
	local o = { e = e, kind = m.kind, t0 = now(), n = n, z = q and q[3] or nil }
	if m.kind == "ped" then
		if not m.human or m.dead or sea or not q or n[3] < 0.7 or p[3] - 1 - q[3] > K.gentle then return false end
		local woman = not yes("PED::IS_PED_MALE", e)
		local c = woman and CLIPS.held1_f or CLIPS.held1
		if not (c and c.ready) then return false end
		o.high, o.from, o.to = math.max(p[3] - 1 - q[3], 0), p[3], q[3] + 1
		o.p, o.s, o.yaw = p, clamp(o.high / 2.2, 0.35, 0.9), call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
		X.set[#X.set + 1] = o
		if m.hung then Tk.unhang(m) end
		Tk.leave(m)
		call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", e, false, false)
		call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, false)
		call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, false, false, false)
		call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, true)
		gravity(e, true)
		E.rawPlay(c, 0.2, 0, e)
		o.clip = c
	else
		local down = foot(e)
		if sea then
			local model = m.kind == "car" and call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
			if not model or call("VEHICLE::IS_THIS_MODEL_A_BOAT", "u64->b", model) ~= true then return false end
			o.boat, o.z = true, sea
		end
		if not o.z or not o.boat and n[3] < 0.7 then return false end
		o.high = p[3] - down - o.z
		if o.high > K.gentle + math.max(math.min(m.r, 7) - 2.6, 0) or o.high < -1 then return false end
		X.set[#X.set + 1] = o
		Tk.leave(m)
		gravity(e, false)
	end
	X.poseT = o.t0
	sound("rest", 0.4, p)
	return true
end
local function settled(o, t)
	local e = o.e
	local k = Hit.sort(e)
	local at = { o.at[1], o.at[2], (o.z or o.at[3]) + 0.1 }
	sound("setdown", 0.8, at)
	rumble(0.08, 0.2)
	if not o.boat then dust(at, o.kind == "car" and 1.1 or 0.5, nil, 0.35) end
	say("gentle", "a %s of %.0f kg from %.1f m in %.2f s", o.kind == "ped" and "person" or o.boat and "boat" or o.kind == "car" and "car" or "thing", k and k.mass or 0, o.high, t - o.t0)
end
local function person(o, t)
	local e = o.e
	if o.done then
		if t - o.done < 0.4 then return false end
		if yes("PED::IS_PED_RAGDOLL", e) or yes("ENTITY::IS_ENTITY_IN_AIR", e) then
			Tk.fling(e, 0, 700, 1800)
			Tk.wake(e, nil, true)
			say("gentle", "the person did not stand after %.2f s: they fall as ever", t - o.done)
			return true
		end
		if L.dread.has(e) then return true end
		call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", e, E.me(), 0, 0, 0, E.J("default_shocked"), 2.5, 0, 4)
		L.crowd.event("free", E.coords(e), nil, e)
		Fx.after(1.5, function()
			if exists(e) and not Hit.mine[e] and not L.dread.has(e) and not yes("PED::IS_PED_RAGDOLL", e) and not yes("ENTITY::IS_ENTITY_DEAD", e) then call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", e, E.me(), 0, 0) end
		end)
		return true
	end
	if yes("ENTITY::IS_ENTITY_DEAD", e) then release(o); Tk.fling(e, 0, 700, 1800); return true end
	local u = clamp((t - o.t0) / o.s, 0, 1)
	o.at = { o.p[1], o.p[2], o.from + (o.to - o.from) * smooth(u) }
	setCoords(e, o.at)
	setRotation(e, 0, 0, o.yaw)
	if u >= 1 then release(o); o.done = t; settled(o, t) end
	return false
end
local function thing(o, t, dt)
	local e, p = o.e, coords(o.e)
	if not p then return true end
	local down, u = foot(e)
	if not o.boat then local q, n = ray(p, { p[1], p[2], p[3] - 14 }, 1, e); if q then o.z, o.n = q[3], n end end
	local h, late = p[3] - down - o.z, t - o.t0 > 2.4
	apart(e)
	if h < (o.boat and 0.3 or 0.12) or late then
		o.at = p
		release(o)
		setVelocity(e, { 0, 0, -0.3 })
		call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e, 0, 0, 0)
		if o.kind == "car" and not o.boat and not late and u[3] > 0.9 and not X.jumps then
			call("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", e, false, 0, false)
			Fx.after(0.12, function()
				local a = exists(e) and not Hit.mine[e] and coords(e)
				if a and len(minus(a, p)) > 0.7 then X.jumps = true; say("gentle", "the game sets the car %.1f m off: not asked again", len(minus(a, p))) end
			end)
		end
		settled(o, t)
		return true
	end
	local v, k = velocity(e), math.exp(-6 * dt)
	setVelocity(e, { v[1] * k, v[2] * k, -clamp(2.2 * h + 0.3, 0.3, 4.5) * smooth((t - o.t0) / 0.2) })
	local w = { 0, 0, 0 }
	if dot(u, o.n or { 0, 0, 1 }) > 0.906 then w = scale(cross(u, o.n or { 0, 0, 1 }), 7) end
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e, w[1], w[2], w[3])
	return false
end
local function setting(t, dt)
	for i = #X.set, 1, -1 do
		local o = X.set[i]
		local over = true
		if not exists(o.e) then o.free = true
		elseif Hit.mine[o.e] then release(o, true)
		else
			Hit.seen[o.e] = t + 0.3
			if o.kind == "ped" then over = person(o, t) else over = thing(o, t, dt) end
		end
		if over then table.remove(X.set, i) end
	end
end

local function near_(m, t) return m.kind ~= "chunk" and not m.chip and not m.served and t - m.t0 < K.serve_time and len(minus(m.p, L.p)) < K.serve_reach and exists(m.e) end
X.ball = function()
	local t = now()
	if K.serve > 0 then for _, m in ipairs(Hit.flying()) do if near_(m, t) then return true end end end
	return false
end
X.keeps = function() local g = E.H(); return K.serve > 0 and g ~= nil and g.windT ~= nil end
X.serve = function(dir, cam)
	local t, out, list = now(), {}, {}
	if K.serve <= 0 then return out end
	for _, m in ipairs(Hit.flying()) do
		local d = near_(m, t) and minus(m.p, L.p)
		if d and dot(d, dir) > 0.82 * len(d) then list[#list + 1] = { m = m, far = len(d) } end
	end
	if #list == 0 then return out end
	table.sort(list, function(a, b) return a.far < b.far end)
	local g = Tk.grip.aim(cam, L.p)
	local first, fast, was = list[1], 0, 0
	local a = along(cam.p, cam.f, math.max(dot(minus(first.m.p, cam.p), cam.f), 0) + first.m.r + 0.5)
	local q, n = ray(a, along(a, cam.f, E.CFG.hand.range), 31, first.m.e)
	for i = 1, math.min(#list, 3) do
		local m = list[i].m
		local speed = m.kind == "ped" and math.max(m.speed, math.min(1.2 * m.speed, 1.3 * E.CFG.throw_ped)) or math.max(m.speed, math.min(K.serve * m.speed, 150))
		local goal, target = Tk.grip.at({ e = g.e ~= m.e and g.e or nil, p = q or along(a, cam.f, E.CFG.hand.range), n = q and n or nil }, m.p, speed, m.r)
		local to = unit(minus(goal, m.p), cam.f)
		if dot(to, cam.f) < 0.2 then goal, target, to = along(m.p, cam.f, 60), nil, cam.f end
		local top = math.max(to[3], 0) + 0.3
		if i == 1 then was, fast = len(velocity(m.e)), speed end
		m.dir = Tk.lob(minus(goal, m.p), speed, 0, top) or to
		m.goal, m.target, m.top, m.speed, m.fall, m.far, m.had, m.way = goal, target, top, speed, 0, 0, nil, m.dir
		m.t0, m.served = t - 0.12, true
		m.side = unit(cross(m.dir, { 0, 0, 1 }), m.side)
		if m.kind == "car" then Hit.spare(m.e, 2.5) end
		setVelocity(m.e, scale(m.dir, 0.8 * speed))
		out[m.e] = true
		dust(along(m.p, m.dir, -0.6 * math.min(m.r, 3)), 0.8 + 0.4 * math.min(m.r, 3), nil, 0.5)
	end
	sound("serve", 1.15, first.m.p)
	shake(0.3)
	rumble(0.06, 0.9)
	Fx.after(0.12, function() rumble(0.08, 0.7) end)
	say("serve", "%d on the way, the first a %s %.0f m off, from %.0f to %.0f m/s", math.min(#list, 3), first.m.kind, first.far, was, fast)
	return out
end

local function theirs(p, r)
	local n = 0
	for _, e in ipairs(E.near(p, r, 1)) do
		if e ~= E.me() and yes("ENTITY::IS_ENTITY_A_PED", e) then
			n = n + 1
			if n > 40 or not Hit.street(e) then return true end
		end
	end
	return false
end
local function burns(p, r)
	local n = call("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", "v3,f32->i32", p[1], p[2], p[3], r)
	local own = 0
	for _, x in ipairs(L.eyes.fires) do if len(minus(x.p, p)) < r then own = own + 1 end end
	return math.max(type(n) == "number" and n or 0, own)
end
local function out(p, r)
	call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", p[1], p[2], p[3], r)
	local list = L.eyes.fires
	for i = #list, 1, -1 do if len(minus(list[i].p, p)) < r then table.remove(list, i) end end
end
local function steam(p, size) for i = 0, 2 do Fx.after(0.22 * i, function() dust({ p[1], p[2], p[3] + 0.3 + 0.5 * i }, size * (1 + 0.3 * i), 0.85, 0.24 - 0.06 * i) end) end end
local function quench(e)
	local h = L.eyes.heat[e]
	if h and h.dies and not h.dead or not exists(e) then return false end
	local on = call("FIRE::IS_ENTITY_ON_FIRE", "h->b", e)
	if on ~= true and not (on == nil and h and h.lit) then return false end
	if yes("ENTITY::IS_ENTITY_A_VEHICLE", e) and not yes("ENTITY::IS_ENTITY_DEAD", e) and (call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", e) or 1) < 0.1 then return false end
	call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false)
	if h then h.lit = nil end
	return true
end
local function bodies(a, b, r)
	local way = minus(b, a)
	local l = math.max(len(way), 0.01)
	local mid = along(a, way, 0.5)
	way = scale(way, 1 / l)
	for kind = 1, 2 do Fx.after(0.05 * kind, function()
		local n, asked = 0, 0
		for _, e in ipairs(E.near(mid, l / 2 + r, kind)) do
			local p = asked < 40 and coords(e)
			if p then
				asked = asked + 1
				local d = minus(p, a)
				if len(minus(d, scale(way, clamp(dot(d, way), 0, l)))) < r + 2 and quench(e) then n = n + 1; steam(p, 0.9) end
			end
		end
		if n > 0 then say("flames", "%d %s burn no more", n, kind == 1 and "people" or "cars") end
	end) end
end
local function low(t)
	local h = L.hero
	local under = math.min(L.ground, L.water or 99)
	if not h or h.wall or L.down or under > K.flames or len(L.v) < 0.9 * E.CFG.hero_gears[3] then X.wayP = nil; return end
	if t < (X.fireT or 0) then return end
	X.fireT = t + 0.2
	local b = { L.p[1], L.p[2], L.p[3] - 1 - under }
	local a = X.wayP or along(b, L.v, -0.1)
	X.wayP = b
	local l = len(minus(b, a))
	if l > 150 then return end
	local r = K.flames_wide * (len(L.v) > 340 and 2 or 1)
	local mid = along(a, minus(b, a), 0.5)
	local n = burns(mid, l / 2 + r)
	if n == 0 then return end
	if theirs(mid, l / 2 + 15) then say("flames", "%d fires left alone, somebody of the story is near", n); return end
	local parts = math.max(1, math.ceil(l / (1.6 * r)))
	for i = 1, parts do
		local p = along(a, minus(b, a), (i - 0.5) / parts)
		Fx.after(0.08 + 0.2 * i / parts, function() out(p, r); steam(p, 1.1) end)
	end
	bodies(a, b, r)
	sound("cool", 0.6, b)
	rumble(0.1, 0.35)
	say("flames", "%d fires under a flight at %.0f m/s, %.1f m up", n, len(L.v), under)
end
X.stamp = function(c, reach, run)
	local n = K.flames > 0 and burns(c, reach) or 0
	if n == 0 then return end
	if theirs(c, reach + 15) then say("flames", "%d fires left alone, somebody of the story is near", n); return end
	for i = 1, 4 do Fx.after(Fx.surge.due(run, reach * i / 4), function() out(c, reach * i / 4); if i == 4 then bodies(c, c, reach) end end) end
	Fx.after(0.3, function() steam(c, 1.6); sound("cool", 0.7, c) end)
	say("flames", "%d fires under a blow, %.0f m wide", n, reach)
end
local function sea(t)
	if t < (X.seaT or 0) then return end
	X.seaT = t + 0.2
	local list, g = {}, E.H()
	for e, h in pairs(L.eyes.heat) do if h.lit and #list < 6 then list[#list + 1] = e end end
	for i = 1, math.min(g and #g.list or 0, 6) do list[#list + 1] = g.list[i].e end
	for _, e in ipairs(list) do
		local p = exists(e) and coords(e)
		local w = p and waterUnder(p)
		if w and w < -0.5 and quench(e) then
			steam({ p[1], p[2], p[3] - 1 - w }, 1.8)
			sound("cool", 0.9, p)
			rumble(0.1, 0.3)
			say("flames", "one that burned is in the water, %.1f m deep", -1 - w)
		end
	end
end

X.theirs = theirs
X.own = { say = say, yes = yes, apart = apart, theirs = theirs }
local hammer = bundled_hammer(E, X)
local swing, letGo = hammer.swing, hammer.letGo

X.midair = function(e, h)
	local t = now()
	if not h.mid then
		local at = X.air[e]
		if K.midair <= 0 or not at or t - at > 0.5 or h.dies or Hit.saint(e) then return nil end
		h.mid = t
	elseif t - (X.air[e] or 0) > 1.5 then return nil end
	local p = coords(e)
	if not p then return nil end
	local far = len(minus(p, L.p))
	if far < K.midair_near or h.s < K.midair or t - L.eyes.boomT < 0.21 then return math.min(h.s / h.need, 0.39) end
	if not h.shot then
		h.shot = true
		local q, n = ray(p, { p[1], p[2], p[3] - 10 }, 1, e)
		Fx.after(0.04, function()
			Fx.front(p, 14, 0.5)
			if q and n[3] > 0.5 then Fx.surge.go({ c = q, reach = 12, k = 0.5, g = Fx.marks.ground(q, n, E.SOLID) }) end
			sound("boom", 0.8, p)
			shake(clamp(1 - far / 90, 0.1, 0.8))
			rumble(0.5, clamp(1 - far / 120, 0.2, 0.9))
		end)
		if not L.hero and not L.wall then L.move.push("combo", along(L.v, unit(minus(p, L.p)), -1.5)) end
		say("shot", "a car of %.0f kg in the air, %.0f m away, %.2f s in the beam", h.k.mass, far, t - h.mid)
	end
	return 1
end

local function scoop(h, t, deep)
	local k = clamp(1 - (deep - 1.2) / 7.8, 0, 1)
	X.pull, X.pullT = { h = h, t0 = t, gain = K.dive_gain * (0.27 + 0.73 * k) }, t + 3
	local wet = L.water ~= nil and L.water < L.ground
	local c = { L.p[1], L.p[2], L.p[3] - 0.95 - deep }
	if not wet then
		for i = 0, 9 do Fx.after(0.06 * i, function()
			if L.hero == h and L.ground < 14 and not h.wall then L.gears.lines(h, math.max(h.gear, 3), 0.6 + 0.4 * k, L.p[3] - 1 - L.ground, false, 1.6) end
		end) end
	end
	Fx.front({ c[1], c[2], c[3] + 1 }, 10, 0.5, true)
	L.crowd.event("pass", c, 18)
	sound("surge", 0.6, L.p)
	sound("whoosh", 0.9, L.p)
	if deep < 3 then sound("boom", 0.4, c) end
	shake(0.2 + 0.4 * k)
	rumble(0.25, 0.5 + 0.4 * k)
	say("dive", "caught %.1f m up at %.0f m/s, %.0f%% faster for a while", deep, len(L.v), 100 * X.pull.gain)
end
X.out = function(cam)
	local f, h, t = L.flare, L.hero, now()
	if K.dive_gain <= 0 or h.strike or h.wall or L.slam or E.BTN.low.down then return false end
	if f.look == nil then f.look = cam.f[3] < -0.3 end
	if not f.look or cam.f[3] < -0.208 or f.time - (t - f.t0) < 0.25 then return false end
	local v, down = len(L.v), clamp(-h.dir[3], 0, 1)
	local need = v / E.CFG.hero_tip * (1 - math.sqrt(1 - down * down)) + 0.04 * v * down + 1.5
	if math.min(L.ground, L.water or 99) < need then return false end
	X.out_ = { h = h, v = v, to = f.v0, t0 = t }
	h.speed, L.noFlare = v, t + 0.4
	say("out", "no landing after all, %.0f m up at %.0f m/s", L.ground, v)
	return true
end
local function regain(t, dt)
	local o, h = X.out_, L.hero
	if not o then return end
	if o.h ~= h or L.flare or L.wall or L.down or h.strike or h.wall or t - o.t0 > 2 or h.speed >= o.to then X.out_ = nil; return end
	if h.dir[3] < -0.15 then h.speed = math.min(h.speed, o.v)
	else h.speed = h.speed + (o.to - h.speed) * (1 - math.exp(-5 * dt)); if h.speed > 0.97 * o.to then X.out_ = nil end end
end
local function dive(t)
	local h, d, o = L.hero, X.dive, X.pull
	if not h or h.strike or h.wall or L.wall or L.flare or L.down then
		if h and h.boost then h.speed, h.boost = h.speed * h.boost, nil end
		X.pull = nil
		if d and h and L.flare and not h.strike then d.t = t else X.dive = nil end
		return
	end
	if o then
		local age = t - o.t0
		if o.h ~= h or age > 2.4 or (h.boost or 1) > 1.04 and math.abs(len(L.v) - h.speed) < 0.01 * h.speed then h.boost, X.pull = nil, nil
		else
			local gears = E.CFG.hero_gears
			h.boost = 1 + math.min(o.gain * smooth(age / 0.15) * (1 - smooth((age - 0.6) / 1.8)), math.max(gears[#gears] / math.max(h.speed, 1) - 1, 0))
		end
	elseif h.boost then h.boost = nil end
	local z, near, fast = h.dir[3], math.min(L.ground, L.water or 99), 0.9 * E.CFG.hero_gears[3]
	if z < -0.574 and len(L.v) >= fast then
		if not d or t - d.t > 0.25 then d = { t0 = t, low = 99 }; X.dive = d end
		d.t = t
	end
	if not d then return end
	d.low = math.min(d.low, near)
	if t - d.t > 1.4 then X.dive = nil
	elseif z > -0.208 and (z > -0.03 or near > d.low + 0.05) then
		X.dive = nil
		if d.t - d.t0 >= 0.4 and d.low <= 9 and d.low > 0.3 and h.speed > 0.4 * fast and t > (X.pullT or 0) then scoop(h, t, d.low) end
	end
end

X.pose = function()
	local t = now()
	if X.ham then
		local id, blend, at = L.force.arm(X.ham, t)
		return clip(id, "hurl"), blend, at
	end
	if L.clap or E.H() or L.eyes.o then return nil end
	if X.poseT and t - X.poseT < 0.4 then return clip("setdown", "holdd"), 0.12 end
end
X.rest = function(dt) if #X.set > 0 and not X.late then setting(now(), dt) end end
X.tick = function(cam, dt)
	local t = now()
	if X.ham then swing(cam, t, dt) end
	if X.clear then if t < X.clear.t and exists(X.clear.e) then
		apart(X.clear.e)
		local v = velocity(X.clear.e)
		local flat = math.sqrt(v[1] ^ 2 + v[2] ^ 2)
		if v[3] > 1.5 or flat > 6 then local k = math.min(1, 6 / math.max(flat, 0.1)); setVelocity(X.clear.e, { v[1] * k, v[2] * k, math.min(v[3], 1.5) }) end
	else X.clear = nil end end
	for _, m in ipairs(Hit.flying()) do if m.kind == "car" then X.air[m.e] = t end end
	if t > (X.airT or 0) then X.airT = t + 3; for e, a in pairs(X.air) do if t - a > 3 then X.air[e] = nil end end end
	if K.dive_gain > 0 then dive(t); regain(t, dt) end
	if K.flames > 0 then low(t); sea(t) end
end
local function ends(o)
	local e = o.e
	if o.free or not exists(e) then return end
	if o.kind == "ped" then
		setCoords(e, { o.p[1], o.p[2], o.to })
		setRotation(e, 0, 0, o.yaw)
	else
		local p = coords(e)
		if p and o.z then setCoords(e, { p[1], p[2], o.z + foot(e) + 0.08 }) end
		setVelocity(e, { 0, 0, 0 })
		call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", e, 0, 0, 0)
	end
end
local function after()
	if not X.late then return end
	local t = now()
	setting(t, clamp(t - X.late, 0.001, 0.1))
	X.late = #X.set > 0 and t or nil
	if X.late then Fx.after(0.001, after) end
end
X.off = function(why)
	if why == "powers off" and #X.set > 0 then
		if not X.late then X.late = now(); Fx.after(0.001, after) end
	else
		for _, o in ipairs(X.set) do pcall(ends, o); pcall(release, o) end
		X.set, X.late = {}, nil
	end
	if X.ham then pcall(letGo, X.ham) end
	if L.hero then L.hero.boost = nil end
	X.ham, X.clear, X.heft, X.dive, X.pull = nil, nil, nil, nil, nil
	X.air, X.poseT, X.wayP, X.out_ = {}, nil, nil, nil
end
return X
end
