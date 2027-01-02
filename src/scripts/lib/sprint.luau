-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt



return function(E)
local call, now, log, L, BTN, CFG, pad, Hit, S = E.call, E.now, E.log, E.L, E.BTN, E.CFG, E.pad, E.Hit, E.S
local clamp, smooth, ease, len, unit, scale, along, plus, minus, mix, dot, flat, wrap, yawOf = E.clamp, E.smooth, E.ease, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.dot, E.flat, E.wrap, E.yawOf
local ray, coords, exists, me, stick, face, place, land, spring = E.ray, E.coords, E.exists, E.me, E.stick, E.face, E.place, E.land, E.spring
local act, bodyIs, bodyAge, Anim, sound, rumble, shake, dust, Fx, Cam, loopStart, loopStop = E.act, E.bodyIs, E.bodyAge, E.Anim, E.sound, E.rumble, E.shake, E.dust, E.Fx, E.Cam, E.loopStart, E.loopStop
local C = CFG.run
local FEET = 1
local LOOPS = { "sprint1", "sprint2", "sprint3" }
local X = { said = 0, path = {}, long = 9 }

local function step(t)
	local a, b, v = L.bone("SKEL_R_Foot"), L.bone("SKEL_L_Foot"), E.velocity(me())
	if not a or not b or not v or len(flat(v)) < 2.5 then X.feet = nil; return end
	local d, o = dot(minus(a, b), unit(flat(v))), X.feet
	if not o or t - o.t > 0.2 then X.feet = { t = t, d = d, most = 0.45, k = 0 }; return end
	if t > o.t then o.k, o.d, o.t = (d - o.d) / (t - o.t), d, t end
	o.most = math.max(o.most, math.abs(d))
end
X.wakes = function(t, walking)
	local raw = E.Pad.bind.down("run")
	if walking and X.downT and t - X.downT < 1 then step(t) end
	local was = X.raw
	X.raw = raw
	if raw and not was then
		X.second = X.upT ~= nil and X.long <= C.first and t - X.upT <= C.gap
		X.downT = t
	elseif was and not raw then X.upT, X.long, X.second = t, t - X.downT, false end
	if not (raw and X.second and t - X.downT >= C.hold) then return false end
	X.second = false
	if not walking or C.top <= 0 or E.carrier.phase ~= "ready" or not Anim.of("sprint1").ready then return false end
	if BTN.push() < 0.35 or L.on or L.rights.away() or L.busy() or call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me()) == true or call("PED::IS_PED_JUMPING", "h->b", me()) == true then return false end
	return E.groundUnder(coords(me()), 3) < 0.6
end
X.start = function()
	local p = coords(me())
	if not p then return end
	L.begin(p)
	L.from = { L.p[1], L.p[2], L.p[3] }
	local v = flat(L.v)
	local t = now()
	L.state.go("run", { t0 = t, dir = unit(v, L.f), line = unit(v, L.f), foot = L.p[3] - 1, s = math.max(len(v), 4), mode = "ground", vz = 0, step = -1, top = 0, leaps = 0, walls = 0, jump = 0 })
	local f = X.feet
	if f and t - f.t < 0.2 then
		local u = math.acos(clamp(f.d / f.most, -1, 1)) / (2 * math.pi)
		if f.k > 0 then u = 1 - u end
		L.run.ran = true
		act("sprint1", 0.25, u % 1)
		log(string.format("check: into the run out of theirs, %.1f m/s, the right foot %.2f m ahead of the left, so %.2f of the circle", len(v), f.d, u))
	else act("sprintin", 0.12) end
	X.path, X.dashT, X.jraw = {}, 0, true
	local keys = not E.Pad.bind.down("run",2)
	if keys then L.run.flew = true end
	BTN.fast.down, BTN.fast.seen, BTN.low.down, BTN.low.seen, BTN.jump.down, BTN.jump.seen = true, t, keys, t, true, t
	sound("strain", 0.35, L.p)
	rumble(0.12, 0.3)
	if not L.wind then L.wind = loopStart("wind", 0.9); L.wind.level = 0.05 end
end

X.sync = function()
	local b = Anim.body
	return b and b.c.loop and bodyAge() / b.c.s % 1 or nil
end
X.brake = function(o, t)
	o.stop, o.s0 = t, o.s
	o.long = clamp(0.4 + o.s / 200, 0.45, 0.9)
	act("sprintstop", 0.1, nil, true)
	if not X.skids and o.s > 8 then X.skids = loopStart("skid", 0.8) end
	L.bend.pulse(-0.05 * clamp(o.s / 80, 0, 1), 0.06, 0.4)
	X.returns(o)
end
X.returns = function(o)
	if L.time.k > 0.6 or not o.marks or #o.marks < 3 then return end
	local n, dir = #o.marks, o.dir
	sound("surge", 0.8, L.p)
	for i, m in ipairs(o.marks) do
		Fx.after(0.12 + 0.3 * i / n, function() if Fx.room(3) > 0 then Fx.marks.dust(m.p, 1.6 + i / n, 0.5, m.kind) end end)
	end
	Fx.after(0.42, function()
		local p = along(L.p, dir, 2)
		Fx.front(p, 12, 0.9, true)
		Fx.gust(14, 0.8)
		L.bend.pulse(-0.12, 0.04, 0.35)
		sound("whoosh", 1, p); rumble(0.2, 0.5); shake(0.3)
	end)
	o.marks = nil
end
X.told = function(o, why)
	X.said = X.said + 1
	if X.said > 40 or not o then return end
	log(string.format("check: run, %.1f s, %s, at most %.0f m/s, the world at %.2f, %d leaps, %d steps over, %d ways round, %d walls%s, the body is never more than %.0f cm off its way in one picture%s; the lower sole comes down to %.1f cm over where it stands, moved by %.1f cm", now() - o.t0, why, o.top, o.slowest or 1, o.leaps, o.hops or 0,
		o.rounds or 0, o.walls, o.climbed and string.format(" of %.0f m", o.climbed) or "", o.jump * 100, o.jump > 0.3 and ": BAD (" .. tostring(o.jumpAt) .. ")" or "", (o.sole or 0) * 100, -(L.runLow or 0) * 100))
end
local function finish(o, why)
	X.told(o, why)
	if BTN.low.raw then S.lowHeld = now() end
	L.move.lead("sprint", scale(o.dir, math.min(o.s, 5)))
	if X.cam then X.cam.handed = true; L.fights.handOver(X.cam.yaw, X.cam.pitch) end
	land("the run: " .. why)
	X.off()
	S.anew()
	S.flip, S.fxT = now(), math.max(S.fxT or 0, now() + 6)
end
local function pace(s) return 4.2 + 6 * clamp((s - 10) / 85, 0, 1) ^ 0.8 end
local function gait(o)
	local b = Anim.body
	if b and b.c.loop and o.mode ~= "air" then Anim.gait = pace(o.s) * b.c.s / 2 end
end
X.means = function(o) return not o.stop and not o.halt and (BTN.fast.down or o.flew and len(L.ip or { 0, 0, 0 }) > 0.4) end
local TOES = { "SKEL_R_Toe0", "SKEL_L_Toe0" }
local function soles(o, t, was)
	local b = Anim.body
	if not b or not b.c.loop or o.mode ~= "ground" or o.wet or t - o.t0 < 0.3 or math.abs(o.slope or 0) > 0.12 * math.max(o.s, 1) then o.low, o.foot_, o.lowT = nil, nil, nil; return end
	for _, n in ipairs(TOES) do
		local p = L.bone(n)
		if p and (not o.low or p[3] - was[3] + 1 < o.low) then o.low, o.foot_ = p[3] - was[3] + 1, minus(p, was) end
	end
end
local function steps(o, t)
	local b = Anim.body
	if not b or not b.c.loop or o.mode == "air" then return end
	local i = math.floor(bodyAge() / b.c.s * 2 - 0.3)
	if i == o.step then return end
	o.step, o.stepT = i, t
	if o.low and L.h0 and o.lowT and t - o.lowT < 0.5 then
		o.sole = o.low - L.h0
		if math.abs(o.sole) < 0.35 then L.runLow = clamp((L.runLow or 0) + 0.7 * o.sole, -0.08, 0.24) end
	end
	local foot = o.foot_
	o.low, o.foot_, o.lowT = nil, nil, t
	local k = clamp(o.s / C.top, 0, 1)
	local n = o.mode == "wall" and o.wall or { 0, 0, 1 }
	local at = along(along(L.p, n, -1), o.dir, o.mode == "wall" and 0 or 0.1)
	if foot and o.mode == "ground" then at = { L.p[1] + clamp(foot[1], -0.6, 0.6), L.p[2] + clamp(foot[2], -0.6, 0.6), at[3] } end
	sound("step", (0.55 + 0.35 * k) * (o.s > 45 and i % 2 == 0 and 0.6 or 1), at, "me")
	rumble(0.05, 0.14 + 0.2 * k)
	if o.s > 45 then L.bend.pulse(-0.022 * k, 0.03, 0.1) end
	if o.wet then
		for s = -1, 1, 2 do dust({ at[1] + o.dir[2] * s * 0.5, at[2] - o.dir[1] * s * 0.5, at[3] + 0.2 }, 0.8 + 1.4 * k, 1, 0.5) end
		if t > (o.splashT or 0) then o.splashT = t + 0.2; sound("splash", 0.3 + 0.3 * k, at); Fx.puff("exp_grd_fire_hydrant_jet_mist", { at[1], at[2], at[3] - 0.3 }, 0.5 + 0.5 * k, 0.6) end
		return
	end
	if t > (o.kindT or 0) then
		o.kindT = t + 0.25
		local q, up = ray(along(at, n, 0.5), along(at, n, -0.6), E.SOLID)
		o.kind = q and Fx.marks.ground(q, up, E.SOLID) or nil
	end
	if o.kind and Fx.room(2) > 0 and math.random() < L.time.k + 0.25 then Fx.marks.dust(along(at, n, 0.06), 0.45 + 0.8 * k, 0.3 + 0.2 * k, o.kind) end
end
local function wake(o, t)
	if o.mode ~= "ground" or o.wet or o.s < 30 or not o.kind or t < (o.wakeT or 0) or Fx.room(4) <= 0 then return end
	local k = smooth((o.s - 30) / 50)
	o.wakeT, o.wakeS = t + (0.09 - 0.03 * k) / math.max(L.time.k, 0.3) ^ 0.7, -(o.wakeS or 1)
	local s = o.wakeS * (1.2 + 0.6 * math.random())
	local a = clamp(o.s * 0.12, 3, 10)
	local p = { L.p[1] + o.dir[1] * a + o.dir[2] * s, L.p[2] + o.dir[2] * a - o.dir[1] * s, L.p[3] - 0.85 + (o.slope or 0) * a / math.max(o.s, 1) }
	Fx.marks.dust(p, 0.9 + 1.1 * k, 0.22 + 0.2 * k, o.kind)
	o.marks = o.marks or {}
	local m = o.marks[#o.marks]
	if not m or len(minus(L.p, m.p)) > 7 then
		o.marks[#o.marks + 1] = { p = { L.p[1], L.p[2], L.p[3] - 0.7 }, kind = o.kind }
		if #o.marks > 9 then table.remove(o.marks, 1) end
	end
end
local ONCE = { sprintin = 0.12, sland = 0.1, shop = 0.1, sfoot = 0.1 }
local ENDS = { sprintin = 0, sland = 0, shop = 0.75, sfoot = 0.6 }
local function clips(o, t)
	if o.mode == "air" and o.pose then
		if o.vz < -1 and t - o.airT > 0.3 and bodyIs("sjump") then act("sfall", 0.25) end
		return
	end
	if o.stop or o.due then return end
	local b = Anim.body
	local early = b and ONCE[b.c.id]
	if early and bodyAge() < b.c.s - early then return end
	local s, i = o.s, o.circle or 1
	if s > (i == 1 and 17 or 13) then i = math.max(i, 2) else i = 1 end
	if i > 1 then i = s > (o.circle == 3 and 38 or 46) and 3 or 2 end
	if not bodyIs(LOOPS[i]) then
		o.circle, o.step = i, -1
		local ends = b and ENDS[b.c.id]
		act(LOOPS[i], early or 0.2, ends and (ends - early / Anim.of(LOOPS[i]).s) % 1 or X.sync())
	end
end
local function turned(d, a) return unit({ d[1] * math.cos(a) - d[2] * math.sin(a), d[2] * math.cos(a) + d[1] * math.sin(a), 0 }, d) end

local function touch(o, g, wet, x, y, z, hard, t)
	if g - z > 0.04 then Cam.slip = plus(Cam.slip or { 0, 0, 0 }, { 0, 0, g - z }) end
	local k = clamp(hard / 30, 0, 1)
	o.mode, o.slope, o.wet, o.step, o.g = "ground", 0, wet, -1, g
	o.soft = 0
	if o.hop then o.hop = nil; sound("touch", 0.5, L.p); return g end
	sound(hard > 16 and "landhard" or "touch", 0.6 + 0.5 * k, L.p)
	shake(0.1 + 0.6 * k)
	rumble(0.12, 0.3 + 0.6 * k)
	Cam.dipv = (Cam.dipv or 0) - 0.4 - 1.6 * k
	if hard > 12 and not wet then
		for i = 0, 5 do dust({ x + math.cos(i * 1.05) * 0.7, y + math.sin(i * 1.05) * 0.7, g + 0.1 }, 0.8 + k, nil, 0.4) end
		if hard > 17 then Fx.crack({ x, y, g + 0.02 }, { 0, 0, 1 }, 0.5 + 0.5 * k, false); Fx.front({ x, y, g + 1 }, 9, 0.8 * k, true); L.bend.pulse(-0.1 * k, 0.04, 0.3) end
	end
	if o.stop then act("sprintstop", 0.14, clamp((t - o.stop) / o.long, 0, 0.8), true)
	elseif o.pose and not bodyIs("sfoot") then act("sland", 0.08, nil, true) end
	o.pose = nil
	return g
end
local function moves(o, t, dt)
	local r = { o.dir[2], -o.dir[1], 0 }
	local d = plus(scale(o.dir, o.s), scale(r, o.push or 0))
	local parts = math.max(1, math.ceil(len(d) * dt / 0.8))
	local h = dt / parts
	local z, met = L.p[3] - 1, false
	for _ = 1, parts do
		local x, y = L.p[1] + d[1] * h, L.p[2] + d[2] * h
		for _, up in ipairs({ 0.25, -0.4 }) do
			local wall, wn, _, thing = ray({ L.p[1], L.p[2], L.p[3] + up }, { x + o.dir[1] * 0.45, y + o.dir[2] * 0.45, L.p[3] + up }, E.SOLID)
			local n_ = wall and thing and wn[3] < 0.6 and unit(flat(wn), scale(o.dir, -1))
			local left = n_ and Hit.shove(Hit.whole(thing), wall, n_, o.s)
			if left then
				local into = clamp(-dot(o.dir, n_), 0, 1)
				local by = into > 0.85 and { -n_[2], n_[1], 0 } or nil
				if by and dot(by, o.dir) < 0 then by = scale(by, -1) end
				o.dir = by or unit(flat(along(o.dir, n_, into + 0.05)), o.dir)
				o.line, o.aim, o.s = o.dir, o.dir, o.s * left
				d, x, y = scale(o.dir, o.s), L.p[1], L.p[2]
				break
			end
			if wall and wn[3] < 0.6 and not (up < 0 and o.hop and o.vz > 0) then
				local n = unit(flat(wn), scale(o.dir, -1))
				local into = clamp(-dot(o.dir, n), 0, 1)
				if o.mode == "air" and not o.hop and into > 0.4 and o.s >= C.wall_from and t - (o.wallT or 0) > 0.35 and X.means(o) then
					L.p[3] = z + 1
					X.wallOn(o, n, t)
					return true
				end
				x, y = L.p[1], L.p[2]
				if not met and (o.mode == "ground" or o.vz < 0) then
					met = true
					if into < 0.85 then o.dir = unit(flat(along(o.dir, n, into + 0.05)), o.dir); o.line = o.dir end
					o.s = o.s * (1 - 0.7 * into)
					d = scale(o.dir, o.s)
					if o.s < 5 and o.mode == "ground" and not o.stop then X.brake(o, t) end
				end
				break
			end
		end
		local g, _, wet, bed = X.under(x, y, z, o.mode == "air" and math.max(1.4, 0.3 + math.abs(o.vz) * h) or 1, 40)
		local deep = g == nil and (o.mode == "ground" or o.flew) and X.under(x, y, z, 1, 400) or nil
		o.blind = g == nil and deep == nil
		local on = wet and (o.mode == "ground" or z - g < 0.3) and o.s < C.water
		if on and (not bed or g - bed > 0.9) then
			L.p = { x, y, z + 1 }
			finish(o, "in the water")
			return false
		end
		if on and bed and g - bed <= 0.9 then g, wet = bed, false end
		if o.mode == "ground" then
			if g and z - g < math.max(0.5, 0.7 * o.s * h) then
				local steep = 0.7 * math.max(o.s, 1)
				local s = o.g and clamp((g - o.g) / math.max(h, 1e-3), -steep, steep) or 0
				o.slope = (o.slope or 0) + (s - (o.slope or 0)) * ease(10, h)
				local to = z + o.slope * h
				to = to + (g - to) * ease(26, h)
				if not o.soft then o.soft = clamp(z - g, -0.25, 0.25) end
				o.soft = math.abs(o.soft) > 0.004 and o.soft * math.exp(-h / 0.12) or 0
				if o.soft ~= 0 then to = g + o.soft
				elseif to < g then
					local up = g - to
					if up > 0.24 then
						if up > 0.4 and t > (o.roseT or 0) then
							o.roseT, X.rose = t + 1, (X.rose or 0) + 1
							if X.rose <= 12 then local _, _, _, e = ray({ x, y, z + 1 }, { x, y, z - 1 }, E.SOLID); local w = e and exists(e) and Hit.sort(Hit.whole(e)); log(string.format("check: run, %.0f cm up at %.0f m/s: %s", up * 100, o.s, w and w.kind or "the map")) end
						end
						up = math.max(up * (1 - math.exp(-h / 0.045)), up - 0.5)
					end
					if up > 0.04 then Cam.slip = plus(Cam.slip or { 0, 0, 0 }, { 0, 0, up }) end
					to = to + up
				end
				z, o.g, o.wet = to, g, wet
			elseif g or deep then
				o.g = nil
				X.leap(o, clamp(o.slope or 0, -4, 7), "edge")
				if g and z - g > 2.5 and not o.pose then o.pose = true; act("sfall", 0.25) end
				if not o.pose then o.fall = 34 end
			end
		end
		if o.mode == "air" then
			o.vz = o.askT and o.vz * math.exp(-8 * h) or math.max(o.vz - (o.fall or C.fall) * h, -70)
			z = z + o.vz * h
			if g and (z <= g + 0.02 and o.vz <= 0 or z < g - 0.05) then z = touch(o, g, wet, x, y, z, math.max(-o.vz, 0), t) end
		end
		L.p = { x, y, z + 1 }
	end
	L.move.lead("sprint", { d[1], d[2], o.mode == "air" and o.vz or clamp(o.slope or 0, -20, 20) })
	L.ground = o.mode == "air" and 5 or 0
	Hit.early(0)
	return true
end

local function begins(o)
	o.gone = true
	if not o.ran then o.s = math.max(o.s, C.begin) end
	sound("shove", 0.8, L.p)
	sound("whoosh", 0.7, L.p)
	shake(0.35)
	rumble(0.2, 0.7)
	Cam.kick = -9
	L.bend.pulse(-0.1, 0.05, 0.3)
	local c = { L.p[1], L.p[2], L.p[3] - 0.95 }
	Fx.gust(12, 0.7)
	Fx.blow(c, 1.2, 0.4)
	Fx.crack({ c[1], c[2], c[3] + 0.02 }, { 0, 0, 1 }, 0.7, false)
	for i = -1, 1 do dust({ c[1] - o.dir[1] * 0.8 + o.dir[2] * i * 0.5, c[2] - o.dir[2] * 0.8 - o.dir[1] * i * 0.5, c[3] }, 0.9, nil, 0.45) end
	L.crowd.event("dash", L.p)
end
local function jumps(o, cam, t)
	local raw = BTN.jump.raw == true
	local hit = raw and not X.jraw
	X.jraw = raw
	if hit and t - o.t0 > 0.3 then
		if o.mode == "wall" then X.wallJump(o)
		elseif o.mode == "ground" and not o.due or o.hop then
			X.leap(o, C.jump + C.jump_more * o.s + math.max(o.slope or 0, 0), "jump")
			local c = { L.p[1], L.p[2], L.p[3] - 0.95 }
			Fx.crack({ c[1], c[2], c[3] + 0.02 }, { 0, 0, 1 }, 0.6 + 0.004 * o.s, false)
			for i = 0, 2 do dust(along(c, o.dir, -0.8 * i), 1 + 0.3 * i, nil, 0.45) end
			Cam.kick = -5
			L.bend.pulse(-0.08, 0.05, 0.3)
		elseif o.mode == "air" or o.due then o.askT = t end
	end
	if o.due and o.mode ~= "wall" and t >= o.due.t then X.leap(o, o.due.vz, "up") end
	if o.askT and not raw then o.askT = nil end
	if o.askT and o.mode == "air" and t - o.askT > 0.18 then X.fly(o, cam); return true end
	return false
end
X.tick = function(cam, dt)
	local o, t = L.run, now()
	E.keepHanging()
	if L.run ~= o then X.off(); S.anew(); S.flip, S.fxT = t, math.max(S.fxT or 0, t + 6); return end
	local ip = stick(X.eye or cam)
	L.ip = ip
	local was = { L.p[1], L.p[2], L.p[3] }
	if jumps(o, cam, t) then return end
	local who = o.mode ~= "wall" and not o.stop and t - o.t0 > 0.4 and L.fights.runs(o.dir, clamp(o.s * 0.45, 8, 28)) or nil
	if who then
		X.fly(o, cam, scale(o.dir, math.min(o.s, 60)))
		if L.state.at == "hover" then L.fights.begin(who, cam) end
		return
	end
	if o.stop and o.mode ~= "ground" then o.stop = o.stop + dt end
	if BTN.low.hit then o.halt = true end
	if len(ip) > 0.4 or not o.flew then o.stickT = t end
	local on = BTN.fast.down or o.flew and t - (o.stickT or o.t0) < 0.15
	if not o.stop and (not on or o.halt) and o.mode == "ground" and not o.due and t - o.t0 > 0.35 then X.brake(o, t) end
	local top = C.top
	if t > (o.roofT or 0) then o.roofT = t + 0.2; o.roof = ray(L.p, { L.p[1], L.p[2], L.p[3] + 4 }, FEET) ~= nil end
	if o.roof then o.roofs = (o.roofs or 0) + dt else o.roofs = 0 end
	if o.roofs > 0.5 then top = 24 end
	if o.blind then top = math.min(top, 28) end
	if o.stop then
		local u = clamp((t - o.stop) / o.long, 0, 1)
		o.s = o.s0 * (1 - u) ^ 1.4 + 2.5 * u
		if u >= 1 then finish(o, "they stand"); return end
	elseif not o.gone and not o.ran and t - o.t0 < 0.14 then o.s = o.s * math.exp(-3 * dt); Cam.want = 0.5
	else
		if not o.gone then begins(o) end
		if o.ran and o.s < C.begin then o.s = math.min(o.s + 25 * dt, C.begin) end
		if o.mode == "ground" and (BTN.fast.down or o.s > top) then o.s = o.s + (o.s < top and C.gain * (1 - o.s / (top * 1.08)) or -math.max(40, 1.3 * (o.s - top))) * dt end
	end
	local slow = C.slow ^ clamp((o.s - C.slow_from) / (C.top - C.slow_from), 0, 1)
	L.time.want(slow)
	o.slowest = math.min(o.slowest or 1, L.time.k)
	if o.mode ~= "wall" then
		local want = len(ip) > 0.3 and unit(ip) or o.line
		local most = C.turn + (C.turn_fast - C.turn) * smooth((o.s - 15) / (C.top - 15))
		if o.mode == "air" or o.stop then most = most * 0.35 end
		o.w = (o.w or 0) + (clamp(wrap(yawOf(want) - yawOf(o.line)) * 6, -most, most) - (o.w or 0)) * ease(9, dt)
		o.line = turned(o.line, o.w * dt)
		if o.mode == "ground" and not o.due then X.ahead(o, t, dt); if L.run ~= o then return end else o.aim = o.line end
	end
	if o.mode ~= "wall" then
		o.wd = (o.wd or 0) + (clamp(wrap(yawOf(o.aim) - yawOf(o.dir) - o.w * dt) * 9, -5.5, 5.5) - (o.wd or 0)) * ease(16, dt)
		o.dir = turned(o.dir, (o.w + o.wd) * dt)
		if not o.stop then o.s = o.s * (1 - 0.25 * math.abs(o.w) / 3.6 * dt) end
		X.people(o, dt)
	end
	if o.mode == "wall" then
		if not X.wallTick(o, ip, t, dt) then X.fly(o, cam, along(scale(o.wall, 5), { 0, 0, 1 }, 2)); return end
		L.ground = 5
	elseif not moves(o, t, dt) then return end
	o.blindT = o.blind and o.flew and o.mode ~= "wall" and (o.blindT or t) or nil
	if o.blindT and t - o.blindT > 0.3 then log("check: run, nothing under them: into the flight again"); X.fly(o, cam); return end
	local wall = o.mode == "wall"
	local yaw = wall and yawOf(scale(o.wall, -1)) or yawOf(o.dir)
	face(L.yaw + clamp(wrap(yaw - L.yaw), -14 * dt, 14 * dt))
	local bank = o.mode == "ground" and clamp(-((o.w or 0) + 0.6 * (o.wd or 0)) * o.s / 9.8 * 0.5 + (o.push or 0) * 0.012, -0.3, 0.3) or 0
	spring(L.a, L.av, { wall and -math.pi / 2 or 0, wall and o.th or bank, 0 }, wall and 300 or 160, 1, dt)
	clips(o, t)
	gait(o)
	E.bodyKeep()
	L.felt = mix(L.felt or { 0, 0, 0 }, scale(minus(L.v, o.was or L.v), 1 / dt), ease(8, dt))
	o.was = L.v
	L.turnOver(dt)
	soles(o, t, was)
	place()
	steps(o, t)
	wake(o, t)
	o.top = math.max(o.top, o.s)
	local gap = len(minus(minus(L.p, was), scale(L.v, dt)))
	if o.jumps and o.mode == "ground" and o.last == "ground" and gap > o.jump then o.jump, o.jumpAt = gap, string.format("%.0f %.0f %.0f", L.p[1], L.p[2], L.p[3]) end
	o.jumps, o.last = t - o.t0 > 0.1, o.mode
	o.way = (o.way or 0) + len(minus(L.p, was))
	X.path[#X.path + 1] = { L.p[1], L.p[2], L.p[3], t, o.s }
	while #X.path > 2 and t - X.path[1][4] > 0.8 do table.remove(X.path, 1) end
	X.airs(o, t)
end
X.airs = function(o, t)
	local k = clamp(o.s / C.top, 0, 1)
	if L.wind then L.wind.level = clamp(0.05 + 1.1 * k, 0.05, 1.1) end
	if o.s > 45 and not L.roar then L.roar = loopStart("roar", 0.8); L.roar.also = loopStart("trail", 0.8) end
	if L.roar then L.roar.level = clamp((o.s - 40) / 80, 0.02, 0.9); L.roar.also.level, L.roar.also.at = clamp((o.s - 40) / 90, 0.02, 0.8), along(L.p, o.dir, -4) end
	if X.skids then X.skids.level, X.skids.at = clamp(o.s / 40, 0.05, 1), L.p end
	if o.stop and o.mode == "ground" and not o.wet and o.kind and t > (o.skidT or 0) then
		o.skidT = t + 0.05
		local c = { L.p[1], L.p[2], L.p[3] - 0.97 }
		Fx.marks.dust(along(c, o.dir, 0.4), 0.7 + o.s / 60, 0.3, o.kind)
		if o.s > 12 then Fx.smear(c, { 0, 0, 1 }, o.dir, 0.3, 0.9 + o.s * 0.03, 16, 0.3) end
	end
	local bent, blue = smooth((o.s - 30) / 60), smooth((o.s - C.yellow) / (C.blue - C.yellow))
	L.air.bow(o.mode == "wall" and 0 or bent)
	L.bend.hold("run", o.s > 30 and -C.lens * bent or nil)
	L.bend.paint("fringe", bent)
	L.bend.paint("pale", 0.8 * blue)
	L.bend.blur(o.s > 30 and C.blur * smooth((o.s - 30) / 70) or 0)
	if o.s > C.blue and not o.broken then
		o.broken = true
		L.bend.pulse(-0.14, 0.04, 0.4)
		sound("surge", 1, L.p); sound("hammer", 0.5, L.p)
		shake(0.5); rumble(0.25, 0.8)
		Cam.kick = -7
		Fx.front(along(L.p, o.dir, 4), 14, 0.9, true)
	elseif o.s < 0.75 * C.blue then o.broken = nil end
	if o.s > 25 and t > X.dashT and o.mode ~= "wall" then X.dashT = t + 0.8; L.crowd.event("dash", along(L.p, o.dir, o.s * 0.4)) end
	if o.s > 45 and t > (o.frontT or 0) and o.mode == "ground" then o.frontT = t + 0.3; Fx.front(along(L.p, o.dir, clamp(0.08 * o.s, 3, 8)), 7, 0.5 + 0.4 * k, true) end
end
X.off = function()
	if X.skids then loopStop(X.skids); X.skids = nil end
	X.path, X.second = {}, false
	L.bend.hold("run")
	L.air.bow(0)
end
return X
end
