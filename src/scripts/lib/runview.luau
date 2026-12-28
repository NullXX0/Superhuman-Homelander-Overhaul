-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local CFG, L, BTN, scale, clamp, yawOf, loopStop, now, unit, len = E.CFG, E.L, E.BTN, E.scale, E.clamp, E.yawOf, E.loopStop, E.now, E.unit, E.len
local Anim, act, shake, dot, flat, S, ray, log, along, SOLID = E.Anim, E.act, E.shake, E.dot, E.flat, E.S, E.ray, E.log, E.along, E.SOLID
local loopStart, dust, Fx, sound, rumble, coords, me, smooth, wrap = E.loopStart, E.dust, E.Fx, E.sound, E.rumble, E.coords, E.me, E.smooth, E.wrap
local Pad, ease, bodyAge, minus, Cam, Hit, mix, plus = E.Pad, E.ease, E.bodyAge, E.minus, E.Cam, E.Hit, E.mix, E.plus

local C = CFG.run
local X = L.sprint

X.fly = function(o, cam, off)
	BTN.lowVoid = BTN.ctrl() or nil
	X.told(o, off and "off into the air" or "into the flight")
	local v = scale(o.dir, o.s)
	v[3] = o.mode == "air" and (off and o.vz or clamp(o.vz, -0.03 * o.s, 0.06 * o.s)) or 0
	if X.cam and not off then X.cam.go = { yawOf(o.dir), -0.03 } end
	X.returns(o)
	X.off()
	for _, n in ipairs({ "hum", "wind", "roar" }) do loopStop(L[n]); L[n] = nil end
	E.toggle()
	if off then
		L.state.go("hover")
		L.move.lead("runview", off); L.t0, L.kick, L.kicked = now(), now() - 1, true
		return
	end
	L.move.lead("runview", v)
	L.ground = E.groundUnder(L.p, 140)
	L.spring(cam, o.dir)
	local h = L.hero
	if not h then return end
	h.dir = unit(v, h.dir)
	h.speed = math.max(len(v), 30)
	h.burst = now()
	local x, y = E.BTN.move()
	h.course = { dir = h.dir, x = x, y = y, t = now() }
	h.spent = true
	h.flow = math.max(h.speed, CFG.hero_gears[1])
	for i, s in ipairs(CFG.hero_gears) do if i < 4 and h.flow >= 0.985 * s then h.gear = i end end
	if Anim.of("sfly").ready then act("sfly", 0.12, nil, true) end
	L.bend.pulse(-0.12, 0.05, 0.35)
	shake(0.35)
end

X.soon = function() return false end
local function means(h) return h.runs or BTN.low.raw and now() - BTN.low.since > CFG.settle.fast and L.ip ~= nil and dot(L.ip, unit(flat(h.dir), L.f)) > 0.45 and h.dir[3] > -0.95 end
local function full(casting) return casting or E.H() ~= nil or L.seize.o ~= nil or L.haul.o ~= nil or L.arms.view end
local function deg(d) return -math.deg(math.asin(clamp(d[3], -1, 1))) end
local function firm(q)
	if S.firmT and now() - S.firmT < 0.12 then return S.firm end
	S.firmT, S.firm = now(), false
	local function map(x, y) return ray({ x, y, q[3] + 1.5 }, { x, y, q[3] - 4 }, 1) ~= nil end
	if not map(q[1], q[2]) then return false end
	local d = unit(flat(L.v), L.f)
	S.firm = map(q[1] + 12 * d[1], q[2] + 12 * d[2]) or map(q[1] - 12 * d[1], q[2] - 12 * d[2])
	return S.firm
end
X.comes = function(h, want)
	local t = now()
	if L.ground < 2.5 then h.lowT, h.lowSeen = h.lowT or t, t elseif t - (h.lowSeen or -9) > 0.7 then h.lowT = nil end
	local path = deg(h.dir)
	local eye = BTN.low.down and path or deg(want)
	local long = h.lowT and t - h.lowT > 0.6
	if long and t > (X.lowT or 0) then X.lowT = t + 3; log(string.format("check: flying low, %.0f m/s, the view %.0f degrees down, the way %.0f", h.speed, eye, path)) end
	local ran = h.runs
	h.runs = nil
	if L.deep.on then h.dipT = nil; return false end
	if C.top <= 0 or C.dip <= 0 or h.speed < 18 or h.speed > C.flown or h.strike or h.wall or h.facade or h.edge and not h.edge.small or L.eyes.o or full(false) or BTN.jump.down or not L.ip or dot(L.ip, unit(flat(h.dir), L.f)) < 0.45
		or eye < (long and C.dip_low or C.dip) or path > (ran and 45 or 33) or not Anim.of("sfoot").ready then h.dipT = nil; return false end
	h.dipT = h.dipT or t
	if t - h.dipT < (long and 0.25 or 0.1) or not long and path < 4 then return false end
	local down = h.speed * math.sin(math.rad(math.max(path, 4)))
	local time = L.ground / math.max(down, 1)
	if time > (eye > 33 and 0.85 or 0.5) then return false end
	local to = along(L.p, unit(flat(h.dir), L.f), h.speed * time)
	local q, n = ray({ to[1], to[2], L.p[3] + 0.5 }, { to[1], to[2], L.p[3] - L.ground - 5 }, SOLID)
	if not q or n[3] < 0.8 or L.water and L.water < L.ground + 0.3 or not firm(q) then return false end
	h.runs = true
	return true
end
X.near = function(h, casting) return C.top > 0 and not L.deep.on and h ~= nil and not h.strike and not h.wall and means(h) and h.speed >= 18 and L.ground / math.max(-h.dir[3] * h.speed, 1) < 1.1 and not full(casting)
	and (L.water ~= nil and L.water < L.ground or firm(along({ L.p[1], L.p[2], L.p[3] - L.ground - 1 }, unit(flat(h.dir), L.f), len(flat(h.dir)) / math.max(-h.dir[3], 0.05) * L.ground))) end
X.lands = function(h, casting)
	if C.top <= 0 or L.deep.on or not means(h) or full(casting) or h.strike or h.wall or h.speed < 18 or not Anim.of("sfoot").ready then return false end
	local t, dt = now(), S.dt or 0.02
	local down = -h.dir[3] * h.speed
	if L.ground > math.max(0.6, 2 * dt * down) then return false end
	local q, n = ray(L.p, { L.p[1], L.p[2], L.p[3] - 6 }, SOLID)
	local wet = L.water and L.water < L.ground
	if not wet and (not q or n[3] < 0.75 or not firm(q)) then return false end
	local v = { L.v[1], L.v[2], L.v[3] }
	local dir = unit(flat(v), L.f)
	log(string.format("check: out of the flight into the run%s, %.0f m/s, %.0f deg down", h.runs and " by itself" or ", B", len(v), -math.deg(math.asin(clamp(h.dir[3], -1, 1)))))
	S.on = false
	BTN.grab.spent = true
	S.flip = t
	L.rights.lock(true)
	S.anew()
	L.own.some("into the run", { ["the hands"] = true, ["the fight"] = true, ["the hand that holds"] = true, ["the combos"] = true, ["the clap"] = true, ["the strength"] = true, ["the haze"] = true, ["the shield"] = true, ["the air"] = true, ["what was thrown"] = true, ["the gestures"] = true,
		["the grip"] = true, ["the eyes"] = true, ["the gears"] = true, ["the deep"] = true, ["what is near"] = true })
	for _, n_ in ipairs({ "hum", "roar" }) do loopStop(L[n_]); L[n_] = nil end
	if not L.wind then L.wind = loopStart("wind", 0.9); L.wind.level = 0.5 end
	L.state.go("run", { t0 = t, dir = dir, line = dir, s = clamp(len(flat(v)), 14, C.flown), mode = "air", vz = clamp(v[3], -30, -2), fall = 30, step = -1, top = 0, leaps = 0, walls = 0, jump = 0, foot = L.p[3] - 1, gone = true, flew = true })
	X.path, X.dashT = {}, 0
	act("sfoot", 0.12, nil, true)
	BTN.fast.down, BTN.fast.seen, BTN.low.down, BTN.low.seen, X.jraw = true, t, BTN.low.raw or false, BTN.low.raw and t or BTN.low.seen, true
	local g = { L.p[1], L.p[2], L.p[3] - 0.95 - math.min(L.ground, 3) }
	for i = 0, 3 do dust(along(g, dir, 1.2 * i), 1.2 + 0.3 * i, nil, 0.5) end
	Fx.front({ g[1], g[2], g[3] + 1 }, 9, 0.7, true)
	sound("landhard", 0.7, g)
	sound("whoosh", 0.9, g)
	rumble(0.25, 0.8)
	shake(0.6)
	L.bend.pulse(-0.1, 0.05, 0.3)
	return true
end

local function where(l)
	local n, t = #X.path, now()
	local a = X.path[n]
	for i = n - 1, 1, -1 do
		local b = X.path[i]
		local d = len({ a[1] - b[1], a[2] - b[2], a[3] - b[3] })
		if d >= l then
			local u = l / math.max(d, 1e-3)
			return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u }, t - a[4] - (b[4] - a[4]) * u, a[5]
		end
		l, a = l - d, b
	end
	return nil
end
X.unseen = function() X.w, X.cam, X.eye = 0, nil, nil end
X.light = function(cam, dt)
	local o = L.run
	if not o or #X.path < 3 then return end
	o.shown = o.shown or { at = where }
	local s, up = o.shown, o.mode == "wall"
	s.p, s.dir, s.n, s.v, s.way, s.air, s.step = L.p, up and unit(L.v, { 0, 0, 1 }) or o.dir, up and o.wall or { 0, 0, 1 }, o.s, o.way or 0, o.mode == "air", o.stepT
	L.trail.draw(cam, dt, s)
end

local function looks(rx, rz) return { -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx) } end
X.view = function(cam, p, rot, fov, dt)
	local o, t = L.run, now()
	X.w = clamp((X.w or 0) + (o and dt / 0.45 or -dt / (L.on and 0.6 or 0.42)), 0, 1)
	if X.w <= 0 then X.w, X.cam = 0, nil; return nil end
	local body = L.on and L.p or coords(me()) or L.p
	local q = X.cam
	if o then
		if not q then q = { yaw = cam.rot[3], pitch = cam.rot[1], far = 3.3, up = 0.45, roll = 0, bob = 0, freeT = 0, inv = 1, rx = cam.rot[1], rz = cam.rot[3] }; X.cam = q end
		local k = smooth((o.s - 8) / 62)
		local dx, dz = wrap(cam.rot[1] - q.rx), wrap(cam.rot[3] - q.rz)
		local x, y = Pad.axis("RX"), Pad.axis("RY")
		local l = math.sqrt(x * x + y * y)
		if l > 0.15 then
			if math.abs(y) > 0.4 and math.abs(dx) > 5e-4 then q.inv = dx * y < 0 and -1 or 1 end
			local g = clamp((l - 0.15) / 0.8, 0, 1) ^ 1.6 / l
			q.freeT = t + 0.9
			q.yaw, q.pitch = q.yaw - x * g * 3 * dt, clamp(q.pitch + q.inv * y * g * 1.9 * dt, -1.2, 0.8)
		elseif t > (L.fights.handT or 0) + 0.12 and L.fights.turned("INPUT_LOOK_LR") + L.fights.turned("INPUT_LOOK_UD") > 0.08 then
			q.freeT = t + 0.9
			q.yaw, q.pitch = q.yaw + dz, clamp(q.pitch + dx, -1.2, 0.8)
		elseif t > q.freeT then
			local wall = o.mode == "wall"
			local way = o.dir
			if wall then way = along(scale(o.wall, -math.max(math.cos(o.th), 0.15)), { -o.wall[2], o.wall[1], 0 }, math.sin(o.th)) end
			q.yaw = q.yaw + wrap(yawOf(way) - q.yaw) * ease(3.4, dt)
			q.pitch = q.pitch + ((wall and 0.6 * math.cos(o.th) or o.mode == "air" and not o.hop and clamp((o.vz or 0) * 0.012, -0.35, 0.2) - 0.1 or clamp((o.slope or 0) / math.max(o.s, 8), -0.35, 0.35) * 0.7 - 0.07) - q.pitch) * ease(2.6, dt)
		end
		local push = clamp((o.s - (q.s or o.s)) / math.max(dt, 1e-3), -90, 60)
		q.s = o.s
		q.far = q.far + (3.4 - 0.5 * k + clamp(push * 0.02, -0.9, 0.9) + (o.pose and 0.7 or 0) - q.far) * ease(5, dt)
		q.up = q.up + (0.45 - 0.2 * k - q.up) * ease(3, dt)
		q.roll = q.roll + ((o.mode == "ground" and clamp(-(o.w or 0) * k * 0.08, -0.07, 0.07) or 0) - q.roll) * ease(4, dt)
		local b = Anim.body
		q.bob = o.mode ~= "air" and not o.stop and b and b.c.loop and 0.028 * math.sin(bodyAge() / b.c.s * 4 * math.pi) * smooth(o.s / 14) * (1 - 0.4 * k) or q.bob * math.exp(-9 * dt)
		q.k = k
		q.handed = nil
	elseif not q then X.w = 0; return nil
	elseif not q.handed then q.handed = true; L.fights.handOver(q.go and q.go[1] or q.yaw, q.go and q.go[2] or q.pitch) end
	q.rx, q.rz = cam.rot[1], cam.rot[3]
	local w, k = smooth(X.w), q.k
	local rx, rz = rot[1] + wrap(q.pitch - rot[1]) * w, rot[3] + wrap(q.yaw - rot[3]) * w
	local f = looks(rx, rz)
	local hub = minus(body, Cam.slip or { 0, 0, 0 })
	local r = { math.cos(rz), math.sin(rz), 0 }
	local own = along(along(along(hub, f, -q.far), r, 0.22), { 0, 0, 1 }, q.up + 0.12 + q.bob)
	if t > q.freeT and o then own[3] = math.max(own[3], hub[3] - 0.55) end
	local d = minus(own, hub)
	local wall, _, e = Hit.ray(hub, along(own, unit(d), 0.25))
	if wall then own = along(hub, unit(d), math.max(0.3, e - 0.25)) end
	local rough = 0.011 * k * k
	own = along(along(own, r, rough * math.sin(t * 71)), { 0, 0, 1 }, rough * math.sin(t * 93 + 1))
	local a, b = minus(p, hub), minus(own, hub)
	local c = mix(a, b, w)
	c = scale(unit(c, b), len(a) + (len(b) - len(a)) * w)
	return plus(hub, c), { rx, (rot[2] or 0) + q.roll * w, rz }, fov + (C.wide * k) * w
end

X.frame = function(t, dt, run)
	BTN.flies = false
	local why = L.rights.taken(t) or L.rights.away()
	if why then X.told(L.run, why); E.stopAll(why); S.anew(); return end
	local cam = E.camera()
	if not cam then return end
	E.readButtons(true)
	L.rights.runs()
	run("gears", L.gears.watch)
	run("arms", L.arms.look)
	run("sprint", X.tick, cam, dt)
	run("street", L.street.tick, dt)
	run("crowd", L.crowd.tick, L.p)
	run("dread", L.dread.tick, t)
	cam = run("camera", E.flightCam, cam, dt) or cam
	run("sprint", L.eyes.pictures)
	run("light", X.light, cam, dt)
	run("blows", Hit.tick, dt)
	run("effects", Fx.tick)
	run("stones", E.crumbsTick, dt)
	L.state.check()
end
end
