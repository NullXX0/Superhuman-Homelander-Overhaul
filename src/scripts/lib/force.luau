-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local Anim, log, now, L, minus, len, exists, velocity, call, Fx, Hit = E.Anim, E.log, E.now, E.L, E.minus, E.len, E.exists, E.velocity, E.call, E.Fx, E.Hit
local loopStart, rumble, sound, shake, CFG, ray, SOLID, dust, loopStop = E.loopStart, E.rumble, E.sound, E.shake, E.CFG, E.ray, E.SOLID, E.dust, E.loopStop
local clamp, BTN, H, Tk, act, unit, flat, dot, along, scale, shoot = E.clamp, E.BTN, E.H, E.Tk, E.act, E.unit, E.flat, E.dot, E.along, E.scale, E.shoot
local flying, S = E.flying, E.S

local X = { told = 0 }
local OPEN, ROUND = 0.31, 0.9

local function ready(id) local c = Anim.of(id); return c ~= nil and c.ready == true end
local function say(fmt, ...)
	X.told = X.told + 1
	if X.told <= 80 then log("force: " .. string.format(fmt, ...)) end
end

local EYE = { "SKEL_L_Hand", "SKEL_R_Hand" }
local function finish()
	local o = X.eye
	X.eye, X.told = nil, X.told + 1
	if X.told > 80 then return end
	local fine, words = pcall(o.words or function() return "broken off" end)
	log(string.format("check: %s %s; a hand moved %.0f cm at most in one frame of %.0f ms (%s), %d frames", o.what, fine and words or "?", 100 * o.top, 1000 * (o.dt or 0), o.at or "-", o.n))
end
local function watch(what)
	if X.eye then finish() end
	X.eye = { what = what, t0 = now(), top = 0, n = 0 }
end
local function told(what, wait, words)
	local o, t = X.eye, now()
	if o and o.what == what and not o.till then o.till, o.hands, o.words = t + wait, t + math.min(wait, 0.85), words end
end
local function see(t)
	local o = X.eye
	if not o then return end
	if o.till and t > o.till or t - o.t0 > 20 or not (L.on or L.footCast) then finish(); return end
	if o.hands and t > o.hands then return end
	local hips, id = L.bone("SKEL_Pelvis"), Anim.body and Anim.body.c.id or "the game"
	local r = {}
	for i, n in ipairs(EYE) do
		local b = hips and L.bone(n)
		r[i] = b and minus(b, hips)
		if b and o.r and o.r[i] and t - o.t < 0.05 then
			local d = len(minus(r[i], o.r[i]))
			if d > o.top then o.top, o.dt, o.at = d, t - o.t, (i == 1 and "left, " or "right, ") .. (o.id == id and id or tostring(o.id) .. " > " .. id) end
		end
	end
	o.r, o.t, o.id, o.n = r, t, id, o.n + 1
end
local function pace(list)
	local n, low, high, dead = 0, 999, 0, 0
	for _, e in ipairs(list) do
		if exists(e) then
			local v = len(velocity(e))
			n, low, high = n + 1, math.min(low, v), math.max(high, v)
			if call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then dead = dead + 1 end
		end
	end
	return n, n > 0 and low or 0, high, dead
end
X.struck = function(o, reach, power, v, k)
	local top, s = 0, L.smash or {}
	local how = X.eye and X.eye.fast and "in the fast flight" or s.went and string.format("held %.2f s", s.long) or k > 0 and "with a load" or "short"
	for _, wait in ipairs({ 0.15, 0.3, 0.45 }) do
		Fx.after(wait, function()
			for e in pairs(o.hit) do if exists(e) and Hit.what[e] and Hit.what[e].kind == "car" then top = math.max(top, len(velocity(e))) end end
		end)
	end
	told("charge", 0.6, function()
		local n = o.n.car + o.n.ped + o.n.obj
		return string.format("%s, %.2f of the whole, down at %.0f m/s, a wave of %.0f m and %.2f, met %d, the fastest car %.0f m/s", how, k, v, reach, power, n, top)
	end)
end

local function strain(t, k, o)
	X.hum = X.hum or loopStart("charge", 0.75)
	X.hum.level, X.humT = 0.12 + 0.88 * k, t
	if t >= (o.buzz or 0) then o.buzz = t + 0.09; rumble(0.12, 0.1 + 0.42 * k) end
	if k >= 1 and not o.full then
		o.full = true
		sound("strain", 0.9, L.p)
		rumble(0.2, 0.8)
		shake(0.2)
	end
end
local function drawn(t, k, o)
	if t < (o.airT or 0) then return end
	o.airT = t + 0.07
	local near, wet = L.ground, L.water ~= nil and L.water < L.ground
	if wet then near = L.water end
	if near > CFG.slam_air or near < -1 then return end
	if t > (o.kindT or 0) then
		o.kindT = t + 0.5
		local q, n = ray(L.p, { L.p[1], L.p[2], L.p[3] - near - 3 }, SOLID)
		o.kind = wet and Fx.marks.KINDS.wet or q and Fx.marks.ground(q, n, SOLID) or nil
	end
	if not o.kind then return end
	local z, thin = L.p[3] - 1 - near, 1 - 0.6 * near / CFG.slam_air
	for i = 1, Fx.room(3) do
		local u = ((t - o.t0) * (1.1 + 0.7 * k) + i / 3) % 1
		local a, r = i * 2.1 + 5 * math.random(), 0.7 + (4 + 3 * k) * (1 - u) ^ 1.3
		local x, y = L.p[1] + math.cos(a) * r, L.p[2] + math.sin(a) * r
		local floor = wet and z or Fx.floor(x, y, z)
		if floor then
			local p, size, alpha = { x, y, floor + 0.1 + 0.9 * u * u * thin }, 0.5 + 0.6 * k * (1 - 0.5 * u), (0.12 + 0.26 * k) * thin
			if wet then dust(p, size, 1, 0.6 * alpha) else Fx.marks.dust(p, size, alpha, o.kind) end
		end
	end
end
local function quiet() if X.hum then loopStop(X.hum); X.hum = nil end end
local function full(t, t0, from) return clamp((t - t0 - from) / math.max(CFG.slam_charge - from, 0.05), 0, 1) end
X.wind = function(t)
	local s = L.smash
	local o = s.held
	if not o then
		if s.done or t - L.slam < s.hop then return end
		s.done = true
		watch("charge")
		if CFG.slam_charge <= 0 or s.hop < 0.1 or not BTN.slam.down then return end
		o = { t0 = L.slam, since = t }
		s.held = o
	end
	local k = full(t, o.t0, s.hop)
	L.slam = t - s.hop
	if BTN.slam.down and t - o.since < CFG.slam_most then
		strain(t, k, o)
		drawn(t, k, o)
		return
	end
	s.held, s.went, s.long, L.wound = nil, t, t - o.since, k
	s.v0 = CFG.slam_speed * (1 + 0.5 * k)
	quiet()
	sound("whoosh", 1 + 0.3 * k, L.p)
	sound("shove", 0.4 + 0.5 * k, L.p)
	rumble(0.15, 0.4 + 0.5 * k)
end
X.gather = function(h, t)
	local o = h.press
	if not o then return end
	if not o.seen then o.seen = true; watch("charge"); X.eye.fast = true end
	if not BTN.slam.down or CFG.slam_charge <= 0 then h.press = nil; return end
	L.wound = full(t, o.t0, 0.35)
	if L.wound > 0 then strain(t, L.wound, o) end
end
X.still = function() return L.slam ~= nil and L.smash.held ~= nil or X.waits == true end
X.takes = function()
	local k = L.wound or 0
	L.wound = nil
	return 1 + CFG.slam_more * k, k
end
X.slam = function(t)
	local s = L.smash
	if s.held and ready("slamin") and ready("slaml") then
		if t - s.held.since < 0.38 then return "slamin", 0.12 end
		return "slaml", 0.12
	end
	if s.went and ready("slamgo") then return "slamgo", 0.1 end
	return "slam", 0.14
end
X.load = function(o, t)
	o.press = o.press or o.t0
	X.waits = nil
	if L.hero or CFG.slam_charge <= 0 or o.cut then return false end
	if t - o.press < 0.13 then return false end
	if not BTN.slam.down or t - o.press > CFG.slam_most then
		o.cut = t
		if o.up then quiet(); o.up = nil; say("a hammer held for %.2f s: %.2f of the whole", t - o.press, o.k or 0) end
		return false
	end
	o.up = true
	if t - o.press < 0.3 then return false end
	o.t0 = t - 0.17
	X.waits, o.k = true, full(t, o.press, 0.3)
	o.air = o.air or { t0 = t }
	strain(t, o.k, o.air)
	drawn(t, o.k, o.air)
	return true
end
X.arm = function(o, t)
	if o.up and ready("fhammerl") then return "hammerl", 0.12 end
	if o.cut and o.cut - o.press > 0.13 and o.cut - o.press < 90 then return "hammer", 0.06, clamp((0.17 + t - o.cut) / 0.3, 0, 0.98) end
	return "hammer", 0.1
end

local function broken()
	local o = X.open
	X.open = nil
	if o and not o.hit and H() == o.g then
		o.g.windT, o.g.go, o.g.goal = nil, nil, nil
		for _, m in ipairs(o.g.list) do m.out = nil; if m.phase == "wind" then m.phase = "hold" end end
	end
end
X.burst = function(now_)
	local g, t = H(), now()
	if CFG.burst_speed <= 0 or X.open or X.row or not g or g.windT or g.go or not (L.on or L.footCast) or not L.rights.may("clap") then return false end
	if not now_ and not Tk.there() then X.wants = { g = g, t = t }; return true end
	X.open = { t0 = t, g = g, hero = L.hero ~= nil }
	watch("burst")
	g.windT, g.go = t, t
	for _, m in ipairs(g.list) do m.out = math.huge; if m.phase == "hold" then m.phase = "wind" end end
	if L.hero then act("hclap", 0.1, nil, true) end
	sound("whoosh", 0.8, L.p)
	sound("strain", 0.55 + 0.4 * g.heavy, L.p)
	rumble(0.12, 0.35)
	return true
end
local function flung(cam, o, t)
	local list, r, sent, all, meant = {}, unit(flat(cam.r), L.f), {}, {}, 0
	for i, m in ipairs(o.g.list) do list[i] = m end
	table.sort(list, function(a, b) return dot(minus(a.p, L.p), r) < dot(minus(b.p, L.p), r) end)
	local n = #list
	local half = math.rad(math.min(CFG.burst_fan, 13 * (n - 1)))
	o.hit, o.g.sent, o.g.many = t, 0, n
	for i, m in ipairs(list) do
		local a = n > 1 and half * (2 * (i - 1) / (n - 1) - 1) or 0
		local dir = along(scale(cam.f, math.cos(a)), r, math.sin(a))
		dir[3] = dir[3] + (i % 2 == 0 and 0.12 or 0.02)
		sent[m.e], all[i] = true, m.e
		shoot(cam, L.p, m, { dir = unit(dir, cam.f), k = CFG.burst_speed })
		meant = math.max(meant, flying[#flying] and flying[#flying].speed or 0)
	end
	local chest = { L.p[1], L.p[2], L.p[3] + 0.35 }
	local reach, power = CFG.burst_reach, CFG.burst_power
	local w = Fx.front(chest, reach, power, false, nil, nil, 0.35)
	for e in pairs(sent) do w.hit[e] = true end
	w.cool = true
	local q, up = ray(chest, { chest[1], chest[2], chest[3] - 8 }, SOLID)
	local wet = L.water ~= nil and L.water < 7 and L.water < L.ground
	if wet then q, up = { L.p[1], L.p[2], L.p[3] - 1 - L.water }, nil end
	if q then w.run = Fx.surge.go({ clap = true, c = q, reach = reach, k = 0.5 * power, g = up and Fx.marks.ground(q, up, SOLID) or Fx.marks.KINDS.wet })
	else w.run = Fx.surge.clock(reach, true) end
	L.panes.hit(chest, nil, 0.6 * reach, 3)
	if L.hero then L.hero.speed = L.hero.speed * 0.92 elseif not L.footCast then L.move.push("force", along(along(L.v, cam.f, -3), { 0, 0, 1 }, 0.8)) end
	sound("clapair", 1.1, L.p)
	Fx.after(0.03, function() sound("shove", 1, chest) end)
	Fx.after(0.05, function() sound("boom", 0.55, chest) end)
	shake(0.7)
	rumble(0.25, 1)
	L.crowd.event("burst", L.p)
	local low, high = 0, 0
	Fx.after(0.25, function() local _, a, b = pace(all); low, high = a, b end)
	told("burst", 1.6, function()
		local _, _, _, dead = pace(all)
		return string.format("%d things %.0f degrees wide, meant to have %.0f m/s, after 0.25 s they had %.0f to %.0f, %d wrecks", n, 2 * math.deg(half), meant, low, high, dead)
	end)
end

X.ask = function()
	local g = H()
	if CFG.row_step <= 0 or not g or #g.list < 2 or X.open then return false end
	for _, m in ipairs(g.list) do if m.kind == "ped" then return false end end
	X.row = { g = g, ask = now(), n = 0, all = {}, fast = 0 }
	watch("volley")
	rumble(0.06, 0.25)
	return true
end
local function next_(cam, g)
	local best, most = nil, -2
	for _, m in ipairs(g.list) do
		local x = dot(unit(minus(m.p, cam.p), cam.f), cam.f)
		if x > most then best, most = m, x end
	end
	if best and best.phase == "hold" then best.phase = "wind" end
	return best
end
X.volley = function(cam, at, held)
	local g, r, t = H(), X.row, now()
	if r and r.g ~= g then X.row, r = nil, nil end
	if not g then return false end
	if not r then
		if not held or not BTN.fire.hit or g.go or g.windT or not X.ask() then return false end
		r = X.row
	end
	if BTN.fire.hit and t > r.ask then r.more = true end
	if not r.out then
		if not (BTN.flies or L.footCast) then X.row = nil; return false end
		if not Tk.there() and t - r.ask <= 0.9 then return true end
		local id, wait = Tk.swing()
		S.throw = { id = id, t = t }
		r.out, r.m, g.sent, r.goal = t + wait, next_(cam, g), 0, Tk.grip.aim(cam, at)
	end
	if t < r.out then return true end
	if r.n == 0 and not BTN.fire.down and not r.more then
		table.sort(g.list, function(u, v) return u.r < v.r end)
		X.row, X.eye = nil, nil
		g.go, g.windT, g.goal, g.many = r.ask, t, r.goal, #g.list
		for i, x in ipairs(g.list) do x.phase, x.out = "wind", t + (i - 1) * math.min(0.05, 0.42 / math.max(g.many - 1, 1)) end
		return false
	end
	local m = nil
	for _, x in ipairs(g.list) do if x == r.m then m = x end end
	m = m or next_(cam, g)
	g.goal, g.many = nil, 1
	local e = m.e
	shoot(cam, at, m)
	r.n, r.last, r.first, r.now = r.n + 1, t, r.first or cam.f, cam.f
	r.all[r.n] = e
	Fx.after(0.2, function() if exists(e) then r.fast = math.max(r.fast, len(velocity(e))) end end)
	r.gaps = (r.gaps or "") .. string.format(" %.2f", r.n > 1 and t - r.was or t - r.ask)
	r.was = t
	local on = H() == g and held and (BTN.flies or L.footCast) and (BTN.fire.down or r.more)
	r.more = nil
	if on then
		r.out = math.max(r.out + CFG.row_step, t + 0.75 * CFG.row_step)
		r.m = next_(cam, g)
		if not r.rowT then r.rowT = r.out - CFG.row_step end
	else
		local left = H() == g and #g.list or 0
		told("volley", 0.6, function() return string.format("%d gone, %d left in the hand, s after the press and between them:%s, the look turned %.0f degrees, the fastest %.0f m/s", r.n, left, r.gaps, math.deg(math.acos(clamp(dot(r.first, r.now), -1, 1))), r.fast) end)
		X.row = nil
		if r.rowT then X.tail = { rowT = r.rowT, last = t }; if S.throw then S.throw.over = true end end
	end
	return true
end

X.pose = function(cam)
	local t, o = now(), X.open
	if X.posed then return X.shown, X.blend, X.phase end
	X.posed, X.shown, X.blend, X.phase = true, X.which(cam, t, o)
	return X.shown, X.blend, X.phase
end
X.which = function(cam, t, o)
	if o then
		if o.hero or not ready("fburst") then return nil end
		return "burst", 0.1
	end
	local r = X.row and X.row.rowT and X.row or X.tail
	if not r or not ready("fvol") then return nil end
	local up, was = cam.f[3], X.lean
	X.lean = up > (was == "u" and 0.24 or 0.36) and "u" or up < (was == "d" and -0.24 or -0.36) and "d" or ""
	local id = X.lean == "u" and "fvolu" or X.lean == "d" and "fvold" or "fvol"
	if not ready(id) then id = "fvol" end
	return string.sub(id, 2), was and was ~= X.lean and 0.15 or S.throw and S.throw.id == "hurl" and t - r.rowT < 0.25 and 0.2 or 0.08, (t - r.rowT) * 0.09 / math.max(CFG.row_step, 0.03) / ROUND % 1
end
X.tick = function(cam)
	local t, o = now(), X.open
	X.posed = nil
	if X.wants then
		if H() ~= X.wants.g or t - X.wants.t > 1.5 then X.wants = nil
		elseif Tk.there() or t - X.wants.t > 0.6 then X.wants = nil; X.burst(true); o = X.open end
	end
	see(t)
	if X.eye and X.eye.what == "charge" and not X.eye.till and not L.slam and not (L.hero and L.hero.strike) and not L.down then told("charge", 0, nil) end
	if X.hum and t - X.humT > 0.05 then quiet() end
	if X.waits and not L.combo.winds() then X.waits = nil end
	if o then
		if not o.hit then
			if BTN.cross and t - o.t0 < 0.12 then broken()
			elseif H() ~= o.g or not (L.on or L.footCast) or not L.rights.may("clap") or (L.hero ~= nil) ~= o.hero then broken()
			elseif t - o.t0 >= OPEN then flung(cam, o, t) end
		elseif t - o.t0 > 0.85 or H() or L.clap or L.eyes.o or L.slam or L.stun then X.open = nil end
	end
	if X.tail and (t - X.tail.last > 0.12 or L.clap or L.eyes.o) then X.tail = nil end
	if not X.row and not X.tail then X.lean = nil end
	if X.row and X.row.g ~= H() then X.row = nil end
end
X.stop = function()
	pcall(broken)
	quiet()
	X.row, X.tail, X.waits, X.lean, L.wound, X.eye = nil, nil, nil, nil, nil, nil
end
L.force = X
end
