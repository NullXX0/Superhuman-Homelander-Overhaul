-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local ray, Hit, len, minus, call, exists, Near, along, coords, dot = E.ray, E.Hit, E.len, E.minus, E.call, E.exists, E.Near, E.along, E.coords, E.dot
local scale, clamp, now, unit, L, loopStop, sound, log, S = E.scale, E.clamp, E.now, E.unit, E.L, E.loopStop, E.sound, E.log, E.S
local loopStart, rumble, mix, ease, smooth, Cam, cross = E.loopStart, E.rumble, E.mix, E.ease, E.smooth, E.Cam, E.cross
local note, BTN, shake = E.note, E.BTN, E.shake

local CFG = E.CFG.laser
local Tube = require("@/tube")(E)
local X = { burnt = { 0.05, 0.035, 0.028 }, lit = 0, k = 0, heat = {}, hot = {}, scars = {}, fires = {}, kx = 1, ky = 1, aspect = 16 / 9, boomT = -9, outT = -9, picT = 0, tries = 0, near = {}, deaf = {}, saints = {} }

local THROUGH = 95
local function sees(a, b, flags)
	flags = flags or THROUGH
	local q, n, far, e = ray(a, b, flags)
	for _ = 1, 3 do
		if not (q and e and (E.made[e] or Hit.mine[e] and not (X.open and L.singe.has(e)) or e == E.me())) then break end
		q, n, far, e = ray(a, b, flags, e)
	end
	return q, n, q and len(minus(q, a)) or nil, e
end
local function owner(e)
	if not e or call("ENTITY::IS_ENTITY_A_PED", "h->b", e) ~= true or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) ~= true then return e end
	local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false)
	return car and exists(car) and car or e
end
X.sees, X.owner, X.THROUGH, X.Tube = sees, owner, THROUGH, Tube
local beam, burn = require("@/beam")(E, X), require("@/burn")(E, X)
local pictures, lens, eyes, draw = beam.pictures, beam.lens, beam.eyes, beam.draw
local strike, douse = burn.strike, burn.douse
X.pictures, X.lens, X.spot, X.strip, X.at = pictures, lens, beam.sprite, beam.strip, beam.at
local sx = buffer.create(16)

local LOOK = { { 1, 30, 34 }, { 2, 60, 70 }, { 1, 90, 36 }, { 2, 170, 70 }, { 1, 155, 40 }, { 1, 250, 60 }, { 2, 310, 80 }, { 1, 0, 24 }, { 2, 0, 32 } }
local function around(cam, t)
	if t < (X.nearT or 0) then return end
	X.nearT, X.turn = t + 0.03, (X.turn or 0) % #LOOK + 1
	local q, o = LOOK[X.turn], X.last
	if q[2] == 0 and (not o or o.none) then X.near[X.turn] = nil; return end
	local list = {}
	for _, e in ipairs(Near.list(q[2] == 0 and o.p or along(cam.p, cam.f, q[2]), q[3], q[1])) do
		local k = Hit.sort(e)
		local p = k and k.kind ~= "obj" and coords(e)
		if p then
			local d = minus(p, cam.p)
			local z = dot(d, cam.f)
			if z > 0 then list[#list + 1] = { len(minus(d, scale(cam.f, z))) / math.max(z, 1), e } end
		end
	end
	table.sort(list, function(u, v) return u[1] < v[1] end)
	local near = {}
	for i = 1, math.min(#list, 24) do near[i] = list[i][2] end
	X.near[X.turn] = near
end
local function pick(cam, a, far)
	local best, who, where, z_, off_ = nil, nil, nil, nil, nil
	local seen = {}
	for i = 1, #LOOK do
		for _, e in ipairs(X.near[i] or {}) do
			local k, p = not seen[e] and Hit.sort(e), nil
			seen[e] = true
			if k then p = coords(e) end
			if p then
				local dead = k.kind == "ped" and X.heat[e] and X.heat[e].dead
				local d = minus(p, a)
				local z = dot(d, cam.f)
				if z > 1 and z < CFG.range then
					local his = k.story or k.kind == "car" and Hit.saint(e)
					local w = minus(d, scale(cam.f, z))
					local off, on
					local small = k.kind == "ped" and k.mass < 15
					if dead then on, off = p, len(w) - 0.35
					elseif k.kind == "ped" then
						local up, r = clamp(-w[3], small and -0.15 or -0.75, small and 0.15 or 0.68), small and 0.15 or 0.24
						local x = { -w[1], -w[2], -w[3] - up }
						on = along({ p[1], p[2], p[3] + up }, x, math.min(1, r / math.max(len(x), 0.01)))
						off = len(x) - r
					else
						local r = 0.55 * math.min(k.r, 6)
						on = along(p, w, -math.min(1, r / math.max(len(w), 0.01)))
						off = len({ w[1], w[2], w[3] * 1.7 }) - r
					end
					off = math.deg(math.atan2(math.max(0, off), z))
					if off <= 0 then on = along(a, cam.f, z) end
					if off < ((dead or his) and 0.001 or small and 0.35 or X.lock == e and CFG.lose or CFG.grip) and z < far + (k.kind == "ped" and 1 or k.r) then
						local s = off * 40 + z * (off > 0 and 0.05 or 1) + (off > 0 and 400 or 0) - (X.lock == e and 3 or 0)
						if not best or s < best then best, who, where, z_, off_ = s, e, on, z, off end
					end
				end
			end
		end
	end
	return who, where, z_, off_
end
local function aim(cam, eye, dt, face)
	local t = now()
	local v = L.seize.face(cam)
	if v then
		local dir = unit(minus(v.p, eye), face)
		X.off_, X.lock, X.glide = math.deg(math.acos(clamp(dot(face, dir), -1, 1))), nil, nil
		local p = v.through and along(v.p, dir, v.through) or v.p
		return { p = p, n = scale(dir, -1), dir = dir, far = len(minus(p, eye)), want = v.p, none = true, held = true, face = v.p }
	end
	around(cam, t)
	local a = along(cam.p, cam.f, math.max(0, dot(minus(eye, cam.p), cam.f)) + 0.35)
	X.open = E.H() ~= nil
	local q, n, far, e = sees(a, along(a, cam.f, CFG.range))
	e = owner(e)
	if X.open and not L.singe.has(e) then
		local who, where, z = L.singe.meets(a, cam.f)
		if who and z < (far or 1e9) then q, n, far, e = where, scale(cam.f, -1), z, who else X.open = false end
	end
	local p = q or along(a, cam.f, CFG.range)
	far = far or CFG.range
	if not X.open and not (e and Hit.sort(e) and Hit.sort(e).kind ~= "obj") then
		local who, where, z, off = pick(cam, a, far)
		if who and off > 0 then
			local _, _, l, on = sees(a, where)
			if l and not on and l < len(minus(where, a)) - 1.5 then who = nil end
		end
		if who and (off == 0 or not e or z < far) then p, n, e = where, scale(cam.f, -1), who end
	end
	if len(minus(p, eye)) < 1.2 then p = along(eye, cam.f, 1.2) end
	local dir = unit(minus(p, eye), cam.f)
	local want, aimed = p, e
	local x, y, g = dot(dir, cam.r), dot(dir, cam.u), X.glide
	if (aimed or 0) ~= (X.lock or 0) then X.softT = t end
	local soft = 1 - smooth(clamp((t - (X.softT or -9) - 0.3) / 0.3, 0, 1))
	if not g or dot(dir, cam.f) < 0.2 then g = { x, y, 0, 0 }; X.glide = g end
	local w = CFG.glide + (CFG.glide_soft - CFG.glide) * soft
	local e0 = math.exp(-w * dt)
	for i, goal in ipairs({ x, y }) do
		local d = g[i] - goal
		local s = (g[i + 2] + w * d) * dt
		g[i + 2], g[i] = (g[i + 2] - w * s) * e0, goal + (d + s) * e0
	end
	dir = unit(along(along(scale(cam.f, math.sqrt(math.max(0.04, 1 - g[1] ^ 2 - g[2] ^ 2))), cam.r, g[1]), cam.u, g[2]))
	if (g[1] - x) ^ 2 + (g[2] - y) ^ 2 < 0.004 ^ 2 then X.softT = nil; p = along(eye, dir, dot(minus(p, eye), dir))
	else
		local b = along(eye, dir, 0.2)
		q, n, far, e = sees(b, along(b, dir, CFG.range))
		e = owner(e)
		p = q or along(b, dir, CFG.range)
		local k = aimed and e ~= aimed and Hit.sort(aimed, X.open)
		local z = k and dot(minus(want, eye), dir) or 0
		if z > 0 and len(minus(p, eye)) > z - 1 and len(minus(along(eye, dir, z), want)) < (k.kind == "ped" and 0.35 or 0.5 * math.min(k.r, 6)) then p, n, e = along(eye, dir, z), scale(dir, -1), aimed end
	end
	local off = math.deg(math.acos(clamp(dot(face, dir), -1, 1)))
	X.off_ = off
	local most = X.socket()
	if off > most then
		local side = unit(minus(dir, scale(face, dot(face, dir))), cam.r)
		local w = math.rad(most)
		dir = unit(along(scale(face, math.cos(w)), side, math.sin(w)))
		local b = along(eye, dir, 0.2)
		q, n, far, e = sees(b, along(b, dir, CFG.range))
		e = owner(e)
		p = q or along(b, dir, CFG.range)
	end
	local o = { p = p, n = (q or e) and unit(n or scale(dir, -1), { 0, 0, 1 }) or nil, e = e, dir = dir, none = not q and not e }
	X.lock = aimed
	buffer.fill(sx, 0, 0)
	if call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", o.p[1], o.p[2], math.max(o.p[3], 0) + 1, sx) == true then
		local z = buffer.readf32(sx, 0)
		if o.p[3] < z - 0.05 and eye[3] > z + 0.1 and not e then
			o.p, o.n, o.e, o.none, o.wet = along(eye, dir, (eye[3] - z) / math.max(-dir[3], 1e-3)), { 0, 0, 1 }, nil, false, true
		elseif o.n and not o.e and o.n[3] > 0.7 and o.p[3] < z + 0.05 and eye[3] > z + 0.1 then o.n, o.wet = { 0, 0, 1 }, true end
	end
	if o.none and dir[3] < -0.003 and eye[3] / -dir[3] < 4000 and eye[3] > 0.1 then
		o.p, o.n, o.none, o.wet = along(eye, dir, eye[3] / -dir[3]), { 0, 0, 1 }, false, true
	end
	o.far = len(minus(o.p, eye))
	local from = along(eye, dir, 0.3)
	local bq, bn, _, be = sees(from, along(from, dir, math.max(0.1, o.far - 0.8)))
	be = owner(be)
	if bq and be and be ~= e then o.before = { p = bq, n = unit(bn, scale(dir, -1)), e = be, dir = dir, far = len(minus(bq, eye)) } end
	if bq and not be then o.p, o.n, o.e, o.none, o.wet, o.far = bq, unit(bn, scale(dir, -1)), nil, false, nil, len(minus(bq, eye)) end
	o.want = want
	if X.open then
		if L.singe.has(o.e) then o.load = true end
		if o.before and L.singe.has(be) then o.before.load = true end
		X.open = false
	end
	return o
end

local function may() return (L.rights.may("eyes")) end
X.stop = function(why, still)
	X.shotP = nil
	local o = X.o
	if not o then return end
	X.o = nil
	if o.charge then L.seize.lost() end
	for _, x in ipairs({ "rise", "hum", "beam", "burn", "steam" }) do loopStop(o[x]); o[x] = nil end
	if o.on then
		X.outT = now()
		if not still then sound("cool", 0.9, L.p) end
		X.n = (X.n or 0) + 1
		if X.n <= 8 then log(string.format("eyes: %.1f s, %d sprites at most, %s, %s, the face %.0f deg off the look%s", now() - o.on, X.most or 0, Tube.made and "a beam in the world" or "no beam, only its light", X.ready and "the glow drawn" or "without pictures", (o.sum or 0) / math.max(o.n or 0, 1), why and ", ended by " .. why or "")) end
	end
	X.mark, X.lock, X.ground, X.glide = nil, nil, nil, nil
end
X.off = function(why)
	Tube.off()
	X.stop("the end", why ~= "powers off")
	if why ~= "powers off" then
		for e in pairs(X.lits) do if exists(e) then call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false) end end
		X.lits = {}
	end
	douse(math.huge)
	X.lit, X.k, X.late, X.way, X.last, X.heat, X.hot, X.fires, X.near, X.outT = 0, 0, nil, nil, nil, {}, {}, {}, {}, -9
end
local function lights(cam)
	if not L.on or L.seize.spent() then return false end
	S.throw = nil
	X.o = { t0 = now(), hum = loopStart("glow", 1) }
	X.o.hum.level = 0.15
	X.o.charge = L.seize.face(cam) and L.seize.scares() or nil
	if X.o.charge then X.o.rise = loopStart("charge", 1.1); X.o.rise.level = 0.05 end
	X.lock, X.glide, X.way, X.outT = nil, nil, nil, -9
	X.halo, X.open, X.eyeT, X.veil = nil, nil, nil, nil
	sound("ignite", 0.9, L.p)
	rumble(0.1, 0.18)
	return true
end
X.steer = function(cam, dt)
	local h = L.hero
	if X.o and h then
		local c = X.way or h.dir
		local a = math.acos(clamp(dot(c, cam.f), -1, 1))
		if a > CFG.free then c = unit(mix(c, cam.f, ease(4, dt) * clamp((a - CFG.free) / 0.4, 0, 1)), c) end
		X.way, X.wayK = c, 1
		return c
	elseif X.way then
		X.wayK = X.wayK - dt / 0.5
		if X.wayK <= 0 or not h then X.way = nil; return cam.f end
		return unit(mix(cam.f, X.way, smooth(X.wayK)), cam.f)
	end
	return cam.f
end

X.weigh = function(cam, dt)
	local w = X.look
	local on = X.o ~= nil and L.on and Cam.id ~= nil and CFG.trail > 0
	if not w and not on or Cam.id == nil then X.look = nil; return cam end
	local pitch, yaw = cam.rot[1], cam.rot[3]
	if not w then w = { yaw = yaw, pitch = pitch, vy = 0, vp = 0 }; X.look = w end
	w.out = not on and (w.out or now()) or nil
	local left = on and 1 or 1 - (now() - w.out) / 0.3
	local most, k = math.rad(CFG.trail) * math.max(left, 0), on and CFG.weight or 14
	local dy, dp = E.wrap(yaw - w.yaw), pitch - w.pitch
	if left <= 0 then X.look = nil; return cam end
	w.vy = w.vy + (dy * k - w.vy) * ease(28, dt)
	w.vp = w.vp + (dp * k - w.vp) * ease(28, dt)
	dy, dp = E.wrap(dy - w.vy * dt), dp - w.vp * dt
	w.yaw, w.pitch = E.wrap(yaw - clamp(dy, -most, most)), clamp(pitch - clamp(dp, -most, most), -1.45, 1.45)
	local cy, sy_, cp, sp = math.cos(w.yaw), math.sin(w.yaw), math.cos(w.pitch), math.sin(w.pitch)
	local f, r = { -sy_ * cp, cy * cp, sp }, { cy, sy_, 0 }
	local u = cross(r, f)
	local d = minus(cam.p, L.p)
	return { p = along(along(along(L.p, f, dot(d, cam.f)), r, dot(d, cam.r)), u, dot(d, cam.u)), f = f, r = r, u = u, rot = { w.pitch, cam.rot[2], w.yaw }, fov = cam.fov }
end
X.neck = function(p)
	if CFG.neck <= 0 then return end
	if not X.necked then X.necked = true; note("eyes: the neck is asked to follow") end
	call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", E.me(), 1, E.nobody, 0, p[1], p[2], p[3], 0, 200, 300)
end
X.lies = function(lean, f)
	if X.lit <= 0 then return lean end
	local up = math.asin(clamp(f[3], -1, 1))
	return lean + (clamp(lean, math.rad(76 - CFG.nose) - up, math.rad(76 + CFG.nose) - up) - lean) * smooth(X.lit)
end
X.socket = function()
	return L.hero and CFG.socket_fast or CFG.socket
end
X.level = function(f, was)
	local lean = math.deg(L.a[1])
	local x = clamp((math.deg(math.asin(clamp(f[3], -1, 1))) + lean + 60) / 12, 0, 10)
	local i = was and tonumber(string.match(was, "^look(%d+)$"))
	return "look" .. tostring(i and math.abs(x - i) < 0.62 and i or math.floor(x + 0.5))
end

X.tick = function(cam, dt, full)
	pictures()
	local t, b, o = now(), BTN.eyes, X.o
	if not L.hero then X.way = nil end
	douse(t - 14)
	if b.hit and full ~= true then X.late = t end
	if o then
		local age, wait = t - o.t0, nil
		if not L.on or not may() then X.stop("the body"); wait, X.wait = b.down and t or nil, t + 0.5
		elseif full then X.stop("the hands"); if full ~= true then wait = b.down and t or nil end
		elseif o.charge and (not b.down and L.seize.k() < 1 or not L.seize.face(cam)) then X.stop("not after all")
		elseif not b.down and age > CFG.light + CFG.least then X.stop() end
		X.late = wait
	elseif X.late then
		if full == true then X.late = nil
		elseif full then X.late = b.down and t or X.late
		elseif t > (X.wait or 0) and may() and lights(cam) then X.late = nil
		elseif b.down then X.late = t
		elseif t - X.late > 0.35 then X.late = nil end
	end
	o = X.o
	if not o and X.lit <= 0 and X.k <= 0 and #X.hot == 0 then
		X.was = nil
		Tube.off()
		if t > (X.sweepT or 0) then X.sweepT = t + 3; for e, h in pairs(X.heat) do if t - h.t > 6 and not h.held or not exists(e) then X.heat[e] = nil end end; for e in pairs(X.lits) do if not exists(e) then X.lits[e] = nil end end end
		return
	end
	local frame = call("MISC::GET_FRAME_COUNT", "->i32")
	lens(cam, dt)
	local eye = eyes()
	if not eye then X.off(); return end
	if o then
		local age = t - o.t0
		local full_ = o.charge or CFG.light
		X.lit = o.charge and not o.on and clamp(0.12 + 0.88 * (age / full_) ^ 1.6, 0, 1) or math.max(X.lit, smooth(age / CFG.light))
		X.gather = o.charge and not o.on and age / full_ or 0
		X.swell = o.charge and 0.5 + 1.1 * L.seize.k() or 1
		if o.rise then o.rise.level = o.on and 0 or 0.1 + 0.9 * X.gather ^ 1.5 end
		if o.hum then o.hum.level = 0.15 + (o.charge and 0.85 or 0.6) * X.lit end
		if X.gather > 0 and t > (o.buzz or 0) then o.buzz = t + 0.1; rumble(0.12, 0.05 + 0.3 * X.gather) end
		if age >= full_ and not o.on then
			o.on = t
			o.beam, o.burn, o.steam = loopStart("beam", 1), loopStart("burn", 1), loopStart("steam", 1)
			shake(0.35)
			rumble(0.12, 0.6)
			Cam.kick = math.max(Cam.kick or 0, 1.5)
		end
		Cam.aimed, Cam.eye = true, minus(eye.mid, L.p)
		local hit = aim(cam, eye.mid, dt, eye.face)
		X.neck(hit.want)
		o.sum, o.n = (o.sum or 0) + X.off_, (o.n or 0) + 1
		if o.on and (X.k > 0 or X.off_ < X.socket() + 25) then
			X.k = clamp(X.k + dt / 0.05, 0, 1)
			strike(hit, dt)
			local gone = hit.held and L.seize.burns(dt, o.charge ~= nil)
			o.beam.level, o.burn.at, o.steam.at = hit.held and 0.6 + 0.5 * L.seize.k() or 0.9, hit.face or hit.p, hit.face or hit.p
			o.burn.level = math.max(0.05, X.burns and clamp(1.1 - hit.far / 70, 0.1, 0.9) or 0.05)
			o.steam.level = math.max(0.05, hit.wet and clamp(1.1 - hit.far / 70, 0.1, 1) or 0.05)
			if hit.held then o.burn.level, o.steam.level = 0.45 + 0.45 * L.seize.k(), 0.25 + 0.6 * L.seize.k() end
			if t > (o.buzz or 0) then o.buzz = t + 0.1; rumble(0.14, X.burns and 0.2 or 0.1) end
			if t - o.on < 0.3 and not L.hero and not L.wall then L.move.push("eyes", along(L.v, hit.dir, -2.5 * dt)) end
			for _, w in ipairs({ L.wind or false, L.roar or false, L.roar and L.roar.also or false }) do if w then w.level = (w.level or 1) * 0.6 end end
			if gone then X.stop("the head"); X.late = nil end
		else
			X.last, X.burns = hit, false
			X.k = math.max(0, X.k - dt / 0.12)
			if o.on then o.beam.level, o.burn.level, o.steam.level = 0.9 * X.k, math.min(o.burn.level or 0, X.k), math.min(o.steam.level or 0, X.k) end
		end
	else
		X.k = math.max(0, X.k - dt / 0.12)
		if X.last and dot(unit(minus(X.last.p, eye.mid), eye.face), eye.face) < 0.8 then X.k = 0 end
		X.lit, X.gather = math.max(0, X.lit - dt / 0.5), math.max(0, (X.gather or 0) - dt / 0.4)
	end
	for e, h in pairs(X.heat) do if h.t < t - 0.1 and not h.dead and not h.held then h.s = math.max(0, h.s - 0.15 * dt) end end
	if frame == nil or frame ~= X.frame then
		X.frame, X.count = frame, 0
		draw(cam, eye, t)
		X.most = math.max(X.most or 0, X.count)
	end
end
return X
end
