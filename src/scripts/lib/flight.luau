local bundled_out = (function()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local L, now, len, minus, plus, along, unit, dot, clamp, smooth, ray = E.L, E.now, E.len, E.minus, E.plus, E.along, E.unit, E.dot, E.clamp, E.smooth, E.ray
local SOLID = 1
local X = { clean = {}, walls = {}, blocked = 0, since = 0, checkT = 0, cleanT = 0, count = 0, hitT = -9 }
local ALL = {}
for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do
	local n = math.abs(x) + math.abs(y) + math.abs(z)
	if n == 1 or n == 3 then ALL[#ALL + 1] = unit({ x, y, z }) end
end end end
local function open(a, b) return not ray(a, b, SOLID) and not ray(b, a, SOLID) end
local function roomy(p)
	for i = 1, 3 do
		local d = { i == 1 and 0.9 or 0, i == 2 and 0.9 or 0, i == 3 and 1.2 or 0 }
		if not open(minus(p, d), plus(p, d)) then return false end
	end
	return true
end
local function ways(p, far)
	local n = 0
	for _, d in ipairs(ALL) do if open(p, along(p, d, far)) then n = n + 1 end end
	return n
end
local function sky(p) return open(p, { p[1], p[2], p[3] + 60 }) end
local function goal(p)
	for i = #X.clean, math.max(#X.clean - 4, 1), -1 do
		local c = X.clean[i]
		if len(minus(c, p)) < 150 and roomy(c) and ways(c, 4) >= 3 then return c, "where they were" end
	end
	for _, r in ipairs({ 4, 9, 16 }) do
		for _, d in ipairs(ALL) do
			local q = along(p, d, r)
			if d[3] > -0.1 and sky(q) and roomy(q) then return q, "close by" end
		end
	end
	local q = ray({ p[1], p[2], p[3] + 150 }, { p[1], p[2], p[3] - 5 }, SOLID)
	return { p[1], p[2], (q and q[3] or p[3] + 20) + 3 }, "over it"
end
local function anew(p, t) X.anchor, X.since, X.blocked, X.walls = p, t, 0, {} end
local function leave(t, why)
	local to, where = goal(L.p)
	X.count = X.count + 1
	E.log(string.format("shut in at %.0f %.0f %.0f (%s): out to %.1f m from here, %s", L.p[1], L.p[2], L.p[3], why, len(minus(to, L.p)), where))
	if L.hero then E.heroOff("brake") end
	L.state.go("hover")
	L.stun, L.hurt = nil, nil
	X.go = { flight = L.t0, from = L.p, to = to, t0 = t, s = clamp(len(minus(to, L.p)) / 40, 0.2, 0.6) }
	E.sound("whoosh", 0.7, L.p)
end
X.off = function() X.go = nil end
X.carry = function()
	local o, t = X.go, now()
	if o and o.flight ~= L.t0 then o, X.go = nil, nil end
	if not o then return false end
	local u = clamp((t - o.t0) / o.s, 0, 1)
	L.p = along(o.from, minus(o.to, o.from), smooth(u))
	L.move.lead("out", { 0, 0, 0 })
	if u >= 1 then
		X.go, X.clean, X.link = nil, { L.p }, L.p
		L.move.lead("out", along({ 0, 0, 1 }, unit(minus(o.to, o.from), L.f), 3))
		anew(L.p, t)
	end
	return true
end
X.watch = function(dt, hit, w, clear)
	local t, p = now(), L.p
	if X.t0 ~= L.t0 then X.t0, X.go, X.clean, X.link = L.t0, nil, {}, p; anew(p, t) end
	if hit > 0 then X.hitT = t end
	if t > X.cleanT then
		X.cleanT = t + 0.15
		local far = len(minus(p, X.link))
		if far > 150 then X.link, X.clean = p, {}
		elseif clear or far > 0.05 and (open(X.link, p) or far > 10 and t - X.hitT > 3 or sky(p)) then X.link = p end
		local last = X.clean[#X.clean]
		if hit <= 0 and X.link == p and (not last or len(minus(p, last)) > 0.8) and roomy(p) then
			X.clean[#X.clean + 1] = p
			if #X.clean > 12 then table.remove(X.clean, 1) end
		end
	end
	if len(minus(p, X.anchor)) > 2.5 then anew(p, t); return end
	if hit > 0 and w then
		X.blocked = X.blocked + dt
		local new = true
		for _, n in ipairs(X.walls) do if dot(n, w.n) > 0.5 then new = false end end
		if new then X.walls[#X.walls + 1] = w.n end
	elseif X.blocked > 0 then X.blocked = math.max(0, X.blocked - 0.3 * dt); if X.blocked == 0 then anew(p, t); return end end
	if #X.walls < 2 or X.blocked < 0.5 or t - X.since < 1.2 or t < X.checkT then return end
	X.checkT = t + 0.3
	if X.link == p or open(X.link, p) then return end
	local free = ways(p, 4)
	if free <= 5 then leave(t, free .. " ways free of 14")
	elseif #X.walls > 2 and t - X.since > 3 and X.blocked > 1.6 then leave(t, "every way is a blow") end
	return X.go ~= nil
end
return X
end

end)()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local L, now, unit, rumble, log, Hit, sound, ray, along, SOLID = E.L, E.now, E.unit, E.rumble, E.log, E.Hit, E.sound, E.ray, E.along, E.SOLID
local minus, groundUnder, waterUnder, flat, CFG, BTN, clamp, scale = E.minus, E.groundUnder, E.waterUnder, E.flat, E.CFG, E.BTN, E.clamp, E.scale
local len, heroOff, Fx, dust, shake, plus, dot, smooth, Perch, place = E.len, E.heroOff, E.Fx, E.dust, E.shake, E.plus, E.dot, E.smooth, E.Perch, E.place
local flightClip, bodyKeep, Wall, heroOn, ring, drift, mix, ease = E.flightClip, E.bodyKeep, E.Wall, E.heroOn, E.ring, E.drift, E.mix, E.ease
local freeWay, slide, call, me, cross, wrap, yawOf, face, PI, spring = E.freeWay, E.slide, E.call, E.me, E.cross, E.wrap, E.yawOf, E.face, E.PI, E.spring
local bodyAxes, keepHanging, stick, heroFly, land = E.bodyAxes, E.keepHanging, E.stick, E.heroFly, E.land

L.dive = function(dir, speed, mark)
	local t = now()
	if not L.hero then
		L.state.go("fast", { t0 = t, burst = t - 1, dir = unit(dir), speed = speed, gear = 1, turn = 0, moodT = t + 9 })
		L.catch, L.at, L.spinT = nil, nil, 0
		L.hero.fell = true
	end
	L.flare = nil
	L.hero.speed0, L.hero.strikeT = L.hero.speed, t
	L.hero.strike, L.hero.mark, L.hero.more, L.hero.due, L.hero.facade, L.hero.goal = unit(dir), mark, nil, nil, nil, nil
end
L.strikeOn = function(cam)
	if L.combo.hammer(cam) then return end
	if E.H() then
		if not L.seize.digs(cam) then rumble(0.12, 0.4); log("check: hammer, no blow with this load from here: it stays in the telekinesis") end
		return
	end
	local t, h = now(), L.hero
	L.wound = nil
	Hit.drop = true
	sound("whoosh", 1.1, L.p)
	rumble(0.15, 0.4)
	if h then
		local q = ray(cam.p, along(cam.p, cam.f, 700), SOLID)
		L.dive(L.steep(q and minus(q, L.p) or cam.f), h.speed, q)
		if L.hero then L.hero.press = { t0 = t } end
		return
	end
	L.state.go("slam", t)
	L.ground, L.water = groundUnder(L.p, 140), waterUnder(L.p)
	local falls = L.v[3] < -8
	L.smash = { hop = falls and 0 or 0.24, up = 4, v0 = falls and -L.v[3] or 0, high = math.min(L.ground, L.water or 99) > 60 }
end
L.steep = function(d)
	local side, a = unit(flat(d), L.f), math.rad(CFG.slam_tilt)
	d = unit(d, { 0, 0, -1 })
	if d[3] <= -math.sin(a) then return d end
	return { side[1] * math.cos(a), side[2] * math.cos(a), -math.sin(a) }
end
local function undone()
	if not BTN.jump.hit then return false end
	if L.combo.busy() then return L.ground > CFG.combo.hammer_back end
	return L.ground > -L.v[3] * 0.35 + 1
end
local function slows()
	local most = L.combo.busy() and clamp(2.5 * (L.ground - 1), 3, 40) or 40
	L.move.turn("flight", scale(L.v, math.min(1, most / math.max(len(L.v), 1))))
end
L.sinkOn = function()
	local s, v = len(L.v), L.v
	if L.hero then heroOff("slam") end
	L.sink = { t0 = now(), v = v, k = math.max(10, s / 10, -v[3] / 6) }
	local up = -1 - L.water
	local at = v[3] < -3 and along(L.p, v, clamp(up / v[3], -0.1, 0)) or { L.p[1], L.p[2], L.p[3] + up }
	local k = clamp(s / 150, 0.2, 1)
	Fx.source("exp_grd_fire_hydrant_jet_mist", at, 1 + 1.6 * k, 0.4)
	dust(at, 2 + 2 * k, 1, 0.8)
	sound("plunge", 0.6 + 0.5 * k, at)
	L.soaked, L.soakT = true, now()
	shake(0.3 + 0.5 * k)
	rumble(0.25, 0.4 + 0.4 * k)
end
L.out = bundled_out({ now = now, log = log, L = L, len = len, minus = minus, plus = plus, along = along, unit = unit, dot = dot, clamp = clamp, smooth = smooth, ray = ray, sound = sound, heroOff = heroOff })
local function carried(cam, dt, casting)
	Perch.hop()
	if L.out.carry() then place(); flightClip(casting); bodyKeep(); return true end
	if L.down then L.landing.tick(cam, dt); bodyKeep(); return true end
	if L.wall then Wall.tick(cam, dt); bodyKeep(); return true end
	if not L.fight and (L.perch or Perch.start(cam)) and Perch.tick(cam, dt) then bodyKeep(); return true end
	if L.pin.o and not L.fight then L.pin.tick(cam, dt); bodyKeep(); return true end
	if L.board.o or L.board.ask(cam, casting) then L.board.tick(cam, dt); bodyKeep(); return true end
	if not L.fight then L.fights.ask(cam, casting) end
	if L.fight then L.fights.tick(cam, dt); bodyKeep(); return true end
end
local function asks(cam, dt, casting, t, ip, ahead)
	local h = L.hero
	local why = not L.arms.wheel and not L.slam and not (h and h.wall) and L.gears.ask(h)
	if why then heroOn(cam, why) end
	h = L.hero
	if h and h.strike and (t - h.strikeT > 10 or undone()) then
		h.strike, h.mark, L.flare, L.noFlare = nil, nil, nil, t + 0.4
		if h.fell then heroOff("brake"); if L.combo.busy() then slows() end end
		h = L.hero
	end
	if h then L.pass.ask(casting) end
	local aims = L.pass.o ~= nil and not L.pass.o.hit or L.seize.homing() or L.haul.homing()
	if h and not aims then L.drive.tick(h, ip, ahead, dt); h = L.hero end
	if BTN.slam.hit and not L.slam and not L.sink and not h and not L.stun and not L.deep.on and (E.H() ~= nil or math.min(L.ground, L.water or 99) < CFG.slam_high) then L.strikeOn(cam) end
	if L.slam and t - L.slam > 0.1 and undone() then
		L.state.go("hover")
		L.brakeT = t
		L.wound = nil
		slows()
		sound("brake", 0.8, L.p)
	end
	h = L.hero
	if L.slam then L.force.wind(t) elseif h and h.strike then L.force.gather(h, t) end

	if L.kick and t >= L.kick and not L.kicked then
		L.kicked = true
		rumble(0.1, 0.15)
	end
	return h, aims
end
local function leads(cam, dt, casting, t, h, aims)
	local part = L.frame.part
	if L.slam then L.floorZ = nil end
	if L.slam or L.hero or L.flare then L.ride = nil end
	if h and L.sprint.lands(h, casting) then return true end
	local eased = h and Wall.floor(h, dt)
	if eased then L.flare, h = nil, L.hero
	elseif h and not L.flare and not L.sprint.near(h, casting) and not h.wall and t > h.burst + 0.15 and h.plunge and h.dir[3] < -0.12 and (h.dir[3] < -0.4 and not h.strike or dot(h.dir, h.strike or h.wish or h.dir) > 0.97 or L.ground < -L.v[3] * 0.35 + 1) then L.flare = L.landing.flareAt(h.dir, h.strike ~= nil)
	elseif L.slam and not L.flare and L.v[3] < -20 then L.flare = L.landing.flareAt({ 0, 0, -1 }, true) end
	if L.flare and not (h or L.slam) then L.flare = nil end
	if L.flare and h and L.combo.out(cam) then L.flare = nil end
	if h then
		if not h.wall then if not aims then part("what is small", L.dodge.look, h, dt) end; part("the wall ahead", Wall.look, dt, casting) end
		if L.wall then Wall.tick(cam, dt); bodyKeep(); return true end
		h = L.hero
		if h then h.tuck = L.flare ~= nil or h.wall ~= nil end
	elseif Wall.nears(casting, dt) or L.wall then Wall.tick(cam, dt); bodyKeep(); return true
	elseif not (casting or L.slam or L.stun or L.sink) and len(L.v) > CFG.fly_speed + 3 and dot(unit(L.v), L.f) > 0.5 then
		Wall.why = nil
		Wall.soon(unit(L.v), len(L.v), 0, dt)
		if L.wall then Wall.tick(cam, dt); bodyKeep(); return true end
	end
	return false, h
end
local function hovers(cam, dt, casting, t, ip, ahead, grip, before)
	local pull
	local want, rate = scale(ip, CFG.fly_speed * (L.eyes.o and CFG.laser.slow or 1)), CFG.fly_accel
	if L.slam then
		local fell = t - L.slam - L.smash.hop
		want, rate = fell < 0 and { 0, 0, L.smash.up } or { 0, 0, -math.max(math.min(math.max(CFG.slam_speed, L.smash.v0) + CFG.slam_gain * fell, CFG.slam_fast), L.smash.v0) }, 14
		if L.smash.held then want = { 0, 0, 0 } end
		if fell > 0.1 and L.smash.high then L.dive({ L.f[1] * 0.06, L.f[2] * 0.06, -1 }, len(L.v)) end
	else
		if t - L.brakeT < 1 then rate = 3 end
		if BTN.jump.down then
			local u = smooth((t - math.max(BTN.jump.since, L.kick + 0.9) - 0.3) / CFG.lift_build)
			want[3] = CFG.rise_speed * (0.4 + 0.6 * smooth((t - L.kick) / 1.3)) + (CFG.rise_fast - CFG.rise_speed) * u
			if u > 0.55 and not L.risen then
				L.risen = true
				ring(along(L.p, { 0, 0, 1 }, 1.5), { 0, 0, 1 }, 1.5, 1, 12, 0.4)
				sound("surge", 0.6, L.p)
				rumble(0.2, 0.4)
			end
		else L.risen = nil end
		local stands, dry = L.lands(), L.dry()
		if BTN.low.down then
			local near = math.max(math.min(L.ground, L.water or 99) - (dry and CFG.settle.high or 0.6), 0)
			local fast = CFG.sink_speed + (CFG.sink_fast - CFG.sink_speed) * smooth((t - BTN.low.since - 0.15) / CFG.lift_build)
			want[3] = -math.min(fast, (stands and 1.8 or dry and 0 or 2.6) + math.sqrt(2 * 9 * near))
		end
		if want[3] == 0 then want[3] = (math.sin((t - L.t0) * 1.75) * CFG.hover_sway + drift(t * 1.1, 3) * 0.1) * clamp(1 - len(flat(L.v)) / 3, 0, 1) end
		if len(ip) < 0.1 then want = along(along(want, cam.r, drift(t * 0.7, 5) * 0.14), flat(cam.f), drift(t * 0.6, 11) * 0.1) end
		local steep = not casting and not L.stun and not BTN.jump.down and not BTN.low.down and t - L.t0 > 0.8 and ahead > 0.35 and smooth((math.abs(cam.f[3]) - (cam.f[3] < 0 and 0.28 or 0.2)) / 0.23) or 0
		if steep > 0 then
			local near = math.max(math.min(L.ground, L.water or 99) - 1, 0)
			if cam.f[3] < 0 then steep = steep * smooth((near - 1) / 4) end
			local way = scale(unit(along(scale(cam.f, ahead), cam.r, dot(ip, cam.r))), CFG.fly_speed * len(ip))
			way[3] = math.max(way[3], -(2.6 + math.sqrt(18 * near)))
			want = mix(want, way, steep)
		end
		L.nose, L.noseUp = (L.nose or 0) + ((cam.f[3] > 0 and steep or 0) - (L.nose or 0)) * ease(14, dt), cam.f[3] > 0
		local ride = (not BTN.low.down or dry and not stands) and not BTN.jump.down and not L.stun and t - L.kick > 0.55 and steep < 0.15 and L.cushion(dt)
		if ride then want[3], rate = ride, math.min(rate, 3.6) else L.ride = nil end
		if (ride or not BTN.low.down) and t - L.t0 > 0.8 and len(flat(L.v)) > 2 then
			local least = L.follow(dt, 0, ride and 0.3 or 0.8) * smooth((len(flat(L.v)) - 2) / 3)
			if least > want[3] and least > 0 then want[3] = math.min(least, 14) end
		else L.floorZ = nil end
		local most = L.roomy(dt)
		if most then want[3] = clamp(want[3], -most, most) end
		if t < L.kick then want = L.press and { 0, 0, 0 } or { want[1], want[2], 0 }; rate = 9 elseif t - L.kick < 0.55 then want[3] = math.max(want[3], 2.3) end
	end
	if L.slam or (rate > 4 and not L.stun) then L.move.lead("flight", mix(L.v, want, ease(rate, dt))); L.thrust = scale(minus(L.v, before), 0.5 / dt)
	else
		if L.stun then
			want = scale(want, grip)
			want[3] = want[3] - 3 * (1 - grip)
			rate = 0.7 + (rate - 0.7) * grip
		elseif len(ip) < 0.1 then rate = math.min(rate, L.ride and CFG.fly_glide * 0.75 or CFG.fly_glide)
		elseif dot(ip, L.v) < -0.5 then rate = rate * 1.3 end
		pull = scale(minus(want, L.v), rate)
		pull[3] = (want[3] - L.v[3]) * (L.stun and rate or BTN.low.down and want[3] > L.v[3] and 9 or math.max(rate, 4))
		L.thrust = mix(L.thrust or { 0, 0, 0 }, pull, ease(18, dt))
		L.move.lead("flight", along(L.v, L.thrust, dt))
	end
	return pull
end
local function goes(dt, t)
	local part = L.frame.part
	local from, slow = L.p, L.stop and t < L.stop and 0.05 or 1
	Hit.wall = nil
	local hit, n = 0, math.max(1, math.ceil(len(L.v) * dt / 1.2))
	local whole = scale(L.v, dt * slow)
	if n > 1 and part("the way", freeWay, L.p, whole) then L.p, n = plus(L.p, whole), 0 end
	for _ = 1, n do
		local p, x = part("the way", slide, L.p, scale(L.v, dt * slow / n))
		L.p, hit = p, math.max(hit, x)
	end
	if L.hero then part("the way", Hit.early, hit) end
	if L.sink and Hit.wall then local o, wn = L.sink, Hit.wall.n; o.v = along(o.v, wn, math.max(0, -dot(o.v, wn))) end
	if L.toss and Hit.wall then
		for _, k in ipairs({ "v", "v0" }) do local o = L.toss[k]; L.toss[k] = along(o, Hit.wall.n, math.max(0, -dot(o, Hit.wall.n))) end
	end
	return hit, from
end
local function waters(dt, t, h, down)
	local part = L.frame.part
	local above = (L.water or -9) >= -0.7
	L.ground = part("the ground", groundUnder, L.p, 140)
	L.limbs.rises(dt)
	L.water = L.deep.tops(waterUnder(L.p))
	L.deep.slows(dt)
	if above and BTN.low.down and CFG.deep.speed <= 0 and L.hero and not L.hero.strike and not L.sink and L.water and L.water < -0.7 and L.ground - L.water > 1.6 and len(L.v) > 14 then
		L.sinkOn()
		down = nil
	end
	if (L.flare or L.hero and L.hero.plunge) and not L.slam and not (L.hero and L.hero.strike) and not L.deep.on and L.v[3] < -4 and L.water and L.water < 0.15 and L.ground - L.water > 1.1 and (L.ground - L.water < 2.3 or L.haul.o and L.haul.o.at == "hold") then
		local s, along_ = len(L.v), flat(L.v)
		L.flare, down = nil, nil
		L.p[3], L.ground, L.water = L.p[3] - math.min(L.water, 0), L.ground - math.min(L.water, 0), math.max(L.water, 0)
		if L.hero then heroOff("slam") end
		BTN.lowVoid, BTN.low.down = BTN.ctrl() or nil, false
		L.move.turn("flight", along(scale(along_, math.min(0.25, 9 / math.max(len(along_), 1))), { 0, 0, 1 }, -5)); L.brakeT, L.floorZ = t, nil
		local at, k = { L.p[1], L.p[2], L.p[3] - 1 - L.water }, smooth(s / 160)
		local o = Fx.source("exp_grd_fire_hydrant_jet_mist", at, 1.2 + 1.6 * k, 0.4 + 0.2 * k)
		if o then Fx.after(0.05, function() dust(at, 2 + 2 * k, 1, 0.7) end) end
		sound("plunge", 0.6 + 0.4 * k, at)
		L.soaked, L.soakT = true, t
		shake(0.25 + 0.4 * k)
		rumble(0.2, 0.3 + 0.4 * k)
		log(string.format("check: into shallow water at %.0f m/s, %.1f m deep", s, L.ground - L.water))
	end
	if down and L.ground > 1.5 then
		if h then h.speed, h.tuck = math.max(len(L.v), 14), false end
		L.flare, down = nil, nil
		L.noFlare = t + 0.4
	end
	return down
end
local function wets(dt, t)
	local wetness = call("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", me()) or 0
	if wetness > 0.35 and not L.soaked then L.soaked = true; sound("splash", clamp(0.5 + len(L.v) / 20, 0.5, 1.1), L.p)
	elseif wetness < 0.02 and L.soaked and t - (L.soakT or -9) > 0.6 and (L.water or 9) > 0.2 then L.soaked = nil; sound("emerge", 0.9, L.p) end
	local dives = BTN.low.down and not (L.seize.o or L.haul.o or L.has)
	if wetness > 0.02 and L.water and L.water < -0.1 and L.water > -3 and not dives and not L.slam and not L.sink and not L.dip.on then
		L.p[3] = L.p[3] - (L.water + 0.1) * ease(8 * smooth((t - L.t0) / 0.3), dt)
		L.move.rise("flight", math.max(L.v[3], 0))
	elseif wetness > 0.9 and L.water and L.water <= -3 and not dives and not L.hero and not L.slam and not L.sink then L.move.rise("flight", math.max(L.v[3], 6)) end
	return wetness, dives
end
local function strikes(cam, dt, casting, t, hit)
	local h
	h = L.hero
	local w = Hit.wall
	if h and h.wall and (h.wall.left <= 0.03 or w and hit > 0 and dot(w.n, h.wall.n) > 0.7 or t - h.wall.t0 > 1.2) then
		Wall.land()
		if L.wall then Wall.tick(cam, dt); bodyKeep(); return true end
		h = L.hero
	end
	if h and t > h.burst + 0.15 and hit > 0 and w then
		local floor = w.n[3] > 0.6
		if floor and not L.deep.on and L.haul.o and L.haul.o.at == "hold" and not h.strike and (h.plunge or hit > math.max(14, 0.2 * h.speed)) then
			shake(0.3)
			heroOff("brake")
			L.move.turn("flight", { 0, 0, 0 })
			place(); flightClip(casting); bodyKeep()
			return true
		end
		if floor and not L.deep.on and L.ground < 1.6 and (h.plunge or hit > math.max(26, 0.3 * h.speed)) then L.landing.touch(hit, h.strike ~= nil); return true end
		if not floor and (hit > math.max(22, 0.5 * h.speed) or (hit > 9 and hit > h.speed * 0.55)) then
			if Wall.flat(w.n) and Wall.wide(w) then Wall.catch(w.n, w.at, hit, 0.06, Wall.why, w.e); Wall.tick(cam, dt); bodyKeep(); return true end
			Hit.crash(w, hit)
		else
			Hit.graze(w, hit, dt)
			h.dir = unit(along(unit(L.drive.own(h, L.v, w.n), h.dir), w.n, 0.03), h.dir)
			h.speed = h.speed + (math.min(len(L.v), h.speed) - h.speed) * ease(14, dt)
		end
		h = L.hero
	elseif not h and w and hit > 3 and not L.slam and w.n[3] < 0.6 then
		if hit > CFG.fly_speed + 3 and not casting and not L.sink and Wall.flat(w.n) and dot(w.n, L.f) < -0.4 and Wall.wide(w) then
			Wall.catch(w.n, w.at, hit, 0.06, "without the fast flight"); Wall.tick(cam, dt); bodyKeep(); return true
		end
		sound("body", clamp(hit / 12, 0.3, 1), w.at)
		dust(w.at, clamp(hit * 0.08, 0.3, 1.6))
		shake(clamp(hit / 30, 0.05, 0.6))
		rumble(0.12, clamp(hit / 20, 0.15, 0.8))
		Hit.react(w.n, hit * 1.25, hit, false)
	end

	if not h and not L.haul.o and not L.slam and not L.sink and not L.deep.on and not L.stun and w and w.n[3] > 0.6 and hit > 2.5 and L.ground < 0.6
		and not BTN.jump.down and t - L.t0 > 0.5 then
		if hit > CFG.settle.hard or L.settled then L.landing.touch(hit); return true end
		L.move.turn("flight", flat(L.v))
		L.ride = nil
		rumble(0.06, 0.15)
	end
	return false, h
end
local function lies(cam, dt, t, h, old)
	local want, stiff, damp, most
	local dir = h.dir
	do
		local q = unit(along(dir, cross(h.w or { 0, 0, 0 }, dir), 0.1), dir)
		local a = math.asin(clamp(q[3], -1, 1))
		if h.wish and len(flat(q)) > 0.05 then
			a = a + 0.6 * (math.asin(clamp(h.wish[3], -1, 1)) - a)
			q = along(scale(unit(flat(q)), math.cos(a)), { 0, 0, 1 }, math.sin(a))
		end
		h.aim = unit(mix(h.aim or q, q, ease(18, dt)), dir)
		dir = h.aim
	end
	local climb = math.asin(clamp(dir[3], -1, 1))
	local wall = h.wall or h.facade
	local way = h.wall and h.wall.skate and flat(h.wall.skate) or wall and { -wall.n[1], -wall.n[2], 0 } or along(flat(dir), unit(flat(cam.f), L.f), math.max(0, 0.45 - len(flat(dir))))
	local rate = clamp(wrap(yawOf(unit(way, L.f)) - old) * 11, wall and -9 or -4.5, wall and 9 or 4.5)
	face(old + rate * dt)
	L.spinT = rate
	h.turn = h.turn + (wrap(L.yaw - old) / dt - h.turn) * ease(7, dt)
	local bank = clamp(-h.turn * math.abs(h.turn) / (math.abs(h.turn) + 0.3) * 0.62, -0.8, 0.8) * math.cos(climb)
	bank = bank + L.dodge.bank() + L.drive.bank(h) * math.cos(climb)
	local top = math.max(CFG.bank_top, 0.01)
	bank = top * math.tanh(bank / top)
	if h.wall or h.tuck or not h.bank or t - (h.bankT or -9) > 0.2 then h.bank = L.a[2] end
	h.bankT = t
	local quick = (math.abs(h.bank) > top and 8 or CFG.bank_rate) * dt
	h.bank = h.bank + clamp((bank - h.bank) * ease(math.abs(h.bank) > top and 12 or 6, dt), -quick, quick)
	want = { L.lie(dir, len(L.v), 1), h.bank, climb }
	want[1] = L.deep.lean(L.haul.lean(L.drive.lean(L.eyes.lies(want[1], cam.f))))
	stiff, damp, most = 190, 1, t - h.burst < 0.6 and 8 or 9.5
	if h.wall then
		local a = Wall.lean(h.wall.n)
		if h.wall.skate then want, stiff, damp, most = { 0, -h.wall.side * a, 0 }, 260, 1, 9.5
		else want, stiff, damp, most = { a, 0, 0 }, 260, 1, clamp(1.5 * math.max(math.abs(L.a[1] - a), 0.8) / math.max(h.wall.time * 0.8, 0.1), 3, 9.5) end
	elseif h.tuck then want, stiff, damp, most = { 0, 0, 0 }, 150, 1, 1.25 * math.max(math.abs(L.a[1]), 1.2) / math.max(L.flare.time * 0.6, 0.12) end
	return want, stiff, damp, most
end
local function leans(cam, dt, casting, t, h, ip, old, pull, gain)
	local want, stiff, damp, most
	local look, heed = flat(cam.f), L.poise.faces(t)
	local grab = L.seize.o or L.haul.o
	local load, slowly = L.haul.looks(ip, cam.f)
	if h then look = flat(h.dir)
	elseif load then look = load
	elseif grab and grab.at == "take" and grab.dir then look = grab.dir
	elseif heed then look = heed
	elseif not casting and not L.slam and t - L.brakeT > (L.about and 0.25 or 0.8) then
		if L.views.first then look = flat(cam.f) elseif len(ip) > 0.3 then look = L.drive.faces(ip, cam) elseif len(flat(L.v)) > 1.5 and dot(unit(flat(L.v)), L.f) > 0.7 and dot(unit(flat(L.v)), unit(look, L.f)) < -0.5 then look = flat(L.v) end
	end
	local gap = wrap(yawOf(unit(look, L.f)) - L.yaw)
	if math.abs(gap) > 2.4 and math.abs(L.spinT or 0) > 0.4 and gap * L.spinT < 0 then gap = gap + (L.spinT > 0 and 2 or -2) * PI end
	if L.about and t - L.about < 1 and math.abs(gap) > 2 and gap * L.aboutS < 0 then gap = gap + 2 * PI * L.aboutS end
	local turn = clamp(gap * (casting and 10 or 6) * (L.stun and 0.25 or 1), casting and -9 or -6.5, casting and 9 or 6.5)
	if slowly then turn = clamp(turn, -slowly, slowly) end
	turn = L.limbs.turn(turn)
	if L.about and t - L.about > 1.3 then L.about = nil end
	if L.about then turn = clamp(turn, -5, 5) end
	L.spinT = (L.spinT or 0) + (turn - (L.spinT or 0)) * ease(24, dt)
	face(L.yaw + L.spinT * dt)
	local d = wrap(L.yaw - old) * (1 - smooth((math.abs(L.a[1]) - 0.5) / 0.5))
	L.at = L.at or { L.a[1], L.a[2], L.a[3] }
	for _, x in ipairs({ L.a, L.av, L.at }) do
		local a, b = x[1], x[2]
		x[1], x[2] = a * math.cos(d) - b * math.sin(d), b * math.cos(d) + a * math.sin(d)
	end
	local s_ = len(flat(L.v))
	local side = { L.f[2], -L.f[1], 0 }
	local push_ = (L.stun or L.toss) and { 0, 0, 0 } or pull and mix(pull, gain, 0.45) or gain
	local lean = dot(L.v, L.f) * CFG.lean_fly + clamp(dot(push_, L.f), -40, 40) * 0.0085
	local bank = dot(L.v, side) * CFG.bank_fly + clamp(dot(push_, side), -40, 40) * 0.0105 + clamp((L.spinT or 0) * s_ * -0.012, -0.25, 0.25)
	local loose = CFG.hover_rock * (1 - 0.5 * smooth((s_ - 1) / 8)) * (casting and 0.6 or 1)
	lean, bank = lean + drift(t * 0.62, 7) * loose, bank + drift(t * 0.51, 13) * loose * 1.15
	if L.ride then lean = lean - 0.5 * clamp(L.ride.v / math.max(s_, 3), -0.4, 0.4) end
	lean = lean + CFG.lean_ease * (1 - smooth(s_ / 6))
	if grab and grab.fly then lean = lean + clamp(dot(grab.fly, L.f) * 0.014, 0, 0.6) end
	if L.arms.on then lean, bank = lean * CFG.arms.lean, bank * CFG.arms.lean end
	local back = 0.28
	if L.flare then lean, bank = 0, 0
	elseif L.slam then lean, bank = L.smash.held and -0.05 or t - L.slam < L.smash.hop and -0.15 or 0.3, 0
	elseif t - L.brakeT < 0.9 and not L.stun and (t - L.brakeT < 0.25 or dot(ip, L.v) < 0.2 * s_) then lean, back = -0.01 - 0.42 * smooth((s_ - 3) / 14), 0.42 end
	want = { clamp(lean, -0.02 - back * smooth((s_ - 4) / 9), CFG.lean_most), clamp(bank, -CFG.bank_most, CFG.bank_most), 0 }
	local k = (L.nose or 0) * smooth((len(L.v) - 1.5) / 3) * smooth(dot(unit(L.v), cam.f) * 2) * smooth(L.v[3] / 2)
	if k > 0.01 then
		local dir = unit(L.v)
		want = mix(want, { L.lie(dir, len(L.v)), 0, 0 }, k)
	end
	stiff, damp, most = 62 + 120 * k, 1, L.slam and 9 or 5 + 4 * k
	if L.sink then want, stiff, most = { 0, 0, 0 }, 120, 6 end
	return want, stiff, damp, most
end
local function swings(dt, t, h, want, stiff, damp, most)
	L.at = L.at or { L.a[1], L.a[2], L.a[3] }
	for i = 1, 3 do L.at[i] = L.at[i] + clamp(want[i] - L.at[i], -most * dt, most * dt) end
	want = L.at
	if L.catch and not L.catch.own then
		local a = L.catch.a * (1 - smooth((t - L.catch.t0) / (L.catch.s * 0.9)))
		if (L.catch.mix or 0) > 0 then a = L.catch.from + (a - L.catch.from) * smooth((t - L.catch.t0) / L.catch.mix) end
		want = { L.at[1] + a, L.at[2], L.at[3] }
		L.a[1], L.av[1] = want[1], 0
	end
	spring(L.a, L.av, want, stiff, damp, dt)
	if h and t - h.burst > 0.8 and not h.tuck then
		local _, _, u = bodyAxes(true)
		local o = h.off or { n = 0, sum = 0, top = 0, rock = 0, t0 = t, side = 0 }
		h.off = o
		local a = math.deg(math.acos(clamp(dot(u, unit(L.v, u)), -1, 1)))
		o.n, o.sum, o.top = o.n + 1, o.sum + a, math.max(o.top, a)
		local side = L.a[2] > 0.07 and 1 or L.a[2] < -0.07 and -1 or o.side
		if side ~= o.side then o.side, o.rock = side, o.rock + 1 end
	end
end
local function airs(s)
	if L.hum then L.hum.level = clamp(0.25 + s / 30, 0.25, 1) end
	if L.wind then L.wind.level = clamp((s - 10) / 80, 0.02, 1.1) end
	if L.roar then
		L.roar.level = clamp((s - 45) / 110, 0.03, 1)
		L.roar.also.level, L.roar.also.at = clamp((s - 60) / 120, 0.03, 0.9), along(L.p, L.v, -40 / math.max(s, 1))
	end
	Fx.breeze(s)
end
local function floods(t, s)
	local k = L.landing.force(s)
	local more, held = L.force.takes()
	L.flare = nil
	if L.slam then L.state.go("hover") end
	L.p[3], L.water = L.p[3] - math.min(L.water, 0), math.max(L.water, 0)
	if L.hero then heroOff("slam") end
	L.move.turn("flight", { 0, 0, -6 }); L.brakeT = t
	local at = { L.p[1], L.p[2], L.p[3] - 1 - L.water }
	local o = Fx.front({ at[1], at[2], at[3] + 1 }, more * (CFG.slam_near + 0.6 * (CFG.slam_far - CFG.slam_near) * k), more * 0.6 * (CFG.slam_least + (CFG.slam_power - CFG.slam_least) * k))
	o.run = Fx.surge.go({ c = { at[1], at[2], at[3] + 0.1 }, reach = more * (CFG.slam_near + 0.7 * (CFG.slam_far - CFG.slam_near) * k), k = math.min(1, k * more), g = Fx.marks.KINDS.wet })
	L.force.struck(o, o.reach, o.power, s, held)
	local o = Fx.source("exp_grd_fire_hydrant_jet_mist", at, 1.6 + 2 * k, 0.5 + 0.3 * k)
	if o then Fx.after(0.05, function() dust(at, 3 + 2 * k, 1, 0.8) end) end
	sound("plunge", 0.8 + 0.4 * k, at)
	if k > 0.4 then sound("quake", 0.4 + 0.4 * k, at) end
	L.soaked, L.soakT = true, t
	shake(0.8)
	rumble(0.3, 0.8)
end
local function fly(cam, dt, casting)
	local t, part = now(), L.frame.part
	keepHanging()
	if not L.on then return end
	if carried(cam, dt, casting) then return end
	local ip = L.force.still() and { 0, 0, 0 } or stick(cam)
	if not L.hero and L.drive.halts(ip, cam) then ip = { 0, 0, 0 } end
	L.ip = ip
	local ahead = dot(ip, unit(flat(cam.f), L.f))
	L.ahead = ahead
	local grip = L.stun and smooth((t - L.stun.t0) / L.stun.s) or 1
	if grip >= 1 then L.stun = nil end
	local h, aims = asks(cam, dt, casting, t, ip, ahead)
	if L.seize.o and L.pin.look() then L.pin.tick(cam, dt); bodyKeep(); return end
	local before, pull, taken = L.v, nil, nil
	taken, h = leads(cam, dt, casting, t, h, aims)
	if taken then return end
	local down = L.flare and L.landing.flareTick(dt)
	if L.slam or L.hero or L.stun then L.nose = 0 end
	if L.flare then L.floorZ = nil
	elseif L.hero and L.hero.wall then Wall.come(cam, dt)
	elseif L.hero then
		if not L.seize.flies(dt) and not L.haul.flies(dt) and not L.pass.tick(dt) and L.hero then heroFly(cam, ip, ahead, dt) end
		if L.hero and L.hero.edge then Wall.past(dt) end
		L.dodge.flies(dt)
	elseif L.haul.sails(dt) then L.thrust, L.nose = { 0, 0, 0 }, 0
	else pull = hovers(cam, dt, casting, t, ip, ahead, grip, before) end
	if L.catch then
		local u = (t - L.catch.t0) / L.catch.s
		if u >= 1 or L.hero or L.slam then L.catch = nil
		else L.move.rise("flight", L.catch.v * (1 - smooth(u))); L.kick = t - 1 end
	end
	if L.toss then L.poise.carry(t) end
	if L.sink then
		if L.hero or L.slam then L.sink = nil else L.move.lead("flight", scale(L.sink.v, math.exp(L.sink.k * (L.sink.t0 - t)))) end
	end
	Wall.eases(dt)
	local gain = scale(minus(L.v, before), 1 / dt)
	L.felt = mix(L.felt or { 0, 0, 0 }, gain, ease(8, dt))
	local hit, from = goes(dt, t)
	if L.out.watch(dt, hit, Hit.wall, L.past() ~= nil) then place(); flightClip(casting); bodyKeep(); return end
	if not L.slam then
		part("who is met", Hit.people, from)
		part("who is met", Hit.around, dt)
		part("who is met", Hit.ahead, ip)
	elseif L.force.still() then part("who is met", Hit.around, dt) end
	down = waters(dt, t, h, down)
	if L.flare and (down or L.ground < 0.12 or (Hit.wall and Hit.wall.n[3] > 0.6 and hit > 2 and L.ground < 0.9)) then L.landing.touch(hit, L.slam ~= nil or L.hero ~= nil and L.hero.strike ~= nil); return end
	local wetness, dives = wets(dt, t)
	taken, h = strikes(cam, dt, casting, t, hit)
	if taken then return end
	if h and h.kicked and t < h.burst + 0.02 then
		place()
		flightClip(casting)
		bodyKeep()
		return
	end
	local old, want, stiff, damp, most = L.yaw, nil, nil, nil, 5
	if h and (t > h.burst - 0.05 or h.surge) then want, stiff, damp, most = lies(cam, dt, t, h, old)
	else want, stiff, damp, most = leans(cam, dt, casting, t, h, ip, old, pull, gain) end
	swings(dt, t, h, want, stiff, damp, most)
	L.turnOver(dt)
	place()
	flightClip(casting)
	bodyKeep()

	local s = len(L.v)
	airs(s)
	if L.slam and t - L.slam > L.smash.hop + 0.04 and L.ground < 0.9 then L.landing.touch(math.max(hit, L.slamV or 0), true); return end
	L.slamV = L.slam and s or nil
	if (L.slam or L.hero and L.hero.strike) and L.water and L.water < 0.5 and L.water < L.ground then floods(t, s) end
	if L.slam and t - L.slam > (L.v[3] > -5 and 3 or 40) then L.state.go("hover") end
	if not L.slam and not L.sink and not L.deep.on and not L.haul.o and not (L.seize.o and L.seize.o.save) and not h and L.ground < 0.3 and L.v[3] <= 0.3 and t - L.t0 > 0.5 and t - L.brakeT > 0.6 and not BTN.jump.down and not L.stun
		and L.settled and BTN.low.down then L.landing.touch(); return end
	if L.sink then
		local age = t - L.sink.t0
		if age > 0.6 or age > 0.42 and math.abs(L.a[1]) + math.abs(L.a[2]) < 0.12 then L.sink = nil; land("in the water") end
	elseif BTN.low.down and s > 14 and CFG.deep.speed <= 0 and wetness > 0.02 and L.water and L.water < -0.7 and not L.slam then L.sinkOn()
	elseif wetness > 0.6 and dives and not L.hero and s < 11 then land("in the water") end
end

E.fly = fly
end
