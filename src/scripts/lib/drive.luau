-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local CFG, log, sound, L, rumble, clamp, now, ease, ray, along, len = E.CFG, E.log, E.sound, E.L, E.rumble, E.clamp, E.now, E.ease, E.ray, E.along, E.len
local Anim, act, heroOff, smooth, dot, unit = E.Anim, E.act, E.heroOff, E.smooth, E.dot, E.unit

local C = CFG.drive
local X = { said = 0 }
local function say(...)
	X.said = X.said + 1
	if X.said <= 60 then log("check: speed, " .. string.format(...)) end
end
local FLIES = { fly4 = "drop3", fly5 = "foldl", veerl = "drop3", veerr = "drop3", fly6 = "cruise3", skewl = "cruise3", skewr = "cruise3" }
local function id_(b) return b and b.c.id or "" end
local STOPS = { brake1 = true, brake2 = true, brake3 = true, brakes = true, brakeh = true }

local function gears(h, t)
	if h.due or h.open or h.over and t - h.over < 2.5 then return end
	local G, g = CFG.hero_gears, h.gear
	while g < #G and h.flow >= 0.985 * G[g + 1] do g = g + 1 end
	while g > 1 and h.flow < 0.86 * G[g] do g = g - 1 end
	if g == h.gear then return end
	local up = g > h.gear
	h.gear = g
	if up and g > 2 then
		sound("whoosh", 0.35 + 0.1 * g, L.p)
		rumble(0.12, 0.15 + 0.08 * g)
		E.Cam.kick = -2 - g
	end
end
X.push = function(h, to)
	local G = CFG.hero_gears
	h.flow = math.min(math.max(G[math.min(to, #G)], (h.flow or h.speed) * 1.35), G[#G])
	h.most = math.max(G[math.min(to + 1, #G)], h.flow)
end
X.top = function(h) return h.flow or CFG.hero_gears[h.gear] end
local function slope(h, v)
	local z = h.dir[3]
	if L.deep.on then return 1, 0 end
	if z >= 0 then return 1 - (C.climb_low + (C.climb - C.climb_low) * clamp((v - 42) / 150, 0, 1)) * z, 0 end
	local d = clamp((-z - 0.1) / 0.8, 0, 1)
	return 1 + C.dive * d, C.fall * d
end
local function eased(h) return h.rear ~= nil or h.looseT ~= nil and now() - h.looseT > 0.12 end
X.slope = function(h, v)
	local k, more = slope(h, v)
	local to = v * k + more
	if more > 0 then to = math.min(to, math.max(C.dive_most, v)) end
	if h.strike and h.dir[3] < -0.3 then return math.min(to, CFG.slam_fast) end
	if eased(h) then to = math.min(to, h.speed) end
	local o = h.near
	if o and o.most < to then
		to = to + (o.most - to) * o.k
		if h.speed > to then h.speed = math.max(to, h.speed - 520 * o.dt) end
	end
	return to
end
X.nears = function(h, dt)
	local z = h.dir[3]
	if not eased(h) then
		local times, more = slope(h, X.top(h))
		local on = ease(times > (h.times or 1) and CFG.gear_rise or 1.2, dt)
		h.times, h.plus = (h.times or 1) + (times - (h.times or 1)) * on, (h.plus or 0) + (more - (h.plus or 0)) * on
	end
	local k = clamp((-0.12 - z) / 0.12, 0, 1)
	if k <= 0 or L.deep.on or h.strike then
		local o = h.down
		h.near = nil
		if o and k <= 0 then h.down = nil; if o.v > 60 then say("a dive of %.1f s, step %d, %.0f degrees: at most %.0f m/s%s", now() - o.t, h.gear, o.z, o.v, o.near and ", slower towards the ground" or "") end end
		return
	end
	local _, _, d = ray(L.p, along(L.p, h.dir, 700), 1)
	local sea = L.p[3] > 0 and L.p[3] / -z or nil
	d = math.min(d or 1e9, sea or 1e9)
	local low = L.seize.o and C.low_held or C.low
	local most = math.sqrt(low * low + 2 * C.low_brake * math.max(d - C.low_from, 0))
	if h.near then most = math.min(most, h.near.most + 150 * dt) end
	local o = h.down or { t = now(), v = 0, z = 0 }
	h.down = o
	h.near = { most = most, k = k, dt = dt }
	if h.speed > 0.98 * most then o.near = true end
	if h.speed > o.v then o.v, o.z = h.speed, math.deg(math.asin(clamp(-z, 0, 1))) end
end

X.tick = function(h, ip, ahead, dt)
	local t, G = now(), CFG.hero_gears
	h.flow = h.flow or math.max(G[h.gear], math.min(h.speed, G[#G]))
	if t < h.burst or h.wall or h.strike or h.tuck or L.flare then h.rear, h.looseT, h.backT = nil, nil, nil; return false end
	h.steer = h.steer or len(ip) > 0.3
	local raw, since = L.gears.raw == true, t - (L.gears.downT or -9)
	local pressed = raw or t - (L.gears.upT or -9) < 0.3
	local aside = math.sqrt(math.max(len(ip) ^ 2 - ahead ^ 2, 0))
	if L.dip.asks(h, ahead, aside) then h.looseT, h.backT = nil, nil; gears(h, t); return false end
	local wants = not pressed and t > h.burst + 0.4 and (h.rear and ahead < -0.25 or ahead < -0.45 and -ahead > aside)
	h.backT = wants and (h.backT or t) or nil
	local back = wants and (h.rear or t - h.backT > 0.09) and clamp((-ahead - 0.2) / 0.65, 0.1, 1) or 0
	if back > 0 then
		if not h.rear then
			h.rear = { t = t, v = h.speed, k = 0 }
			if t - (h.rearT or -9) > 0.5 and not L.seize.o and not L.has and not L.hurt then
				h.rearT = t
				if L.turns.spins() then h.rear.wait = true
				elseif Anim.two() then act("brakeh", 0.12, 0.1 / Anim.of("brakeh").s)
				else act(h.speed < 45 and "brakes" or Anim.pick("brake1", "brake2", "brake3"), 0.2) end
				sound("brake", clamp(0.6 + h.speed / 200, 0.6, 1.2), L.p)
			elseif t - (h.rearT or -9) > 0.5 and not L.hurt and not L.turns.spins() then
				local id = L.seize.o and L.seize.o.at == "hold" and not L.seize.o.save and "gbrk" or E.H() and not L.haul.o and not L.seize.o and "hbrk" or nil
				if id and Anim.of(id).ready then h.rearT = t; act(id, 0.2) end
			end
		end
		local o = h.rear
		if o.wait and not L.turns.spins() then o.wait = nil; act("brake1", 0.2) end
		o.k = o.k + (back - o.k) * ease(9, dt)
		o.back = back
		h.speed = math.max(h.speed - (C.brake + C.brake_grow * h.speed) * o.k * dt, 0)
		rumble(0.05, 0.12 + 0.3 * o.k)
		if h.speed < C.stop then
			say("braked from %.0f m/s in %.1f s", o.v, t - o.t)
			L.halt = t
			heroOff("brake")
			return true
		end
	elseif h.rear then
		local o = h.rear
		o.k, o.back = o.k - 4 * dt, 0
		if o.k <= 0 then
			say("braked from %.0f to %.0f m/s, and on", o.v, h.speed)
			h.rear, h.clipT, h.nextT = nil, nil, nil
		end
	end
	local loose = h.steer and not pressed and back == 0 and len(ip) < 0.15
	h.looseT = loose and (h.looseT or t) or nil
	if h.looseT and t - h.looseT > 0.12 then
		h.speed = h.speed - (C.glide * h.speed + 8) * smooth((t - h.looseT - 0.12) / 0.4) * dt
		if h.speed < C.glide_end then
			say("glided out in %.1f s", t - h.looseT)
			heroOff("brake")
			return true
		end
	end
	if back > 0 or h.looseT and t - h.looseT > 0.2 then
		h.flow = clamp(math.min(h.flow, (h.speed - (h.plus or 0)) / (h.times or 1)), G[1] * 0.4, G[#G])
	elseif raw and since > 0.18 and h.most and h.flow < h.most and (L.gears.downT or -9) > h.t0 and not h.facade then h.flow = math.min(h.flow + (C.pour + C.pour_grow * h.flow) * dt, h.most)
	elseif ahead > 0.3 and h.flow < G[1] and not L.deep.on then h.flow = math.min(h.flow + 30 * dt, G[1])
	end
	gears(h, t)
	return false
end
X.halts = function(ip, cam)
	if L.halt and L.gears.raw then L.halt = nil end
	if not L.halt then return false end
	if len(ip) < 0.3 or dot(ip, unit(E.flat(cam.f), L.f)) > -0.2 or now() - L.halt > C.halt then L.halt = nil; return false end
	return true
end
X.pose = function(t, h)
	if h.rear and not L.seize.o and not L.has then
		if E.bodyIs("hbrk") or E.bodyIs("gbrk") then act("brakes", 0.25, 0.4) end
		return true
	end
	local b = Anim.body
	if b and STOPS[b.c.id] then
		h.clipT, h.burst = t, math.min(h.burst, t - 1)
		act("cruise3", 0.4)
		return true
	end
	if h.gear < 4 and FLIES[id_(b)] and not Anim.leads() then h.clipT = t; act(FLIES[id_(b)], 0.5); return true end
	if h.due or h.open or h.edge or h.vert or math.abs(h.turn) > 0.5 or Anim.leads() or not b then return false end
	local id = b.c.id
	if h.gear > 3 and t - h.burst < 1 and (id == "cruise5" or id == "thrust4" or id == "stream1") then h.clipT = t; act("rush4", 0.16); return true end
	return false
end
X.lean = function(want)
	local h = L.hero
	if not h or not h.rear then return want end
	local k = smooth(clamp(h.rear.k * 1.6, 0, 1))
	return want + (-0.22 * smooth(h.speed / 90) - want) * k
end

X.slides = function(h, ip, cam, dt)
	local r = unit(along(cam.r, h.dir, -dot(cam.r, h.dir)), cam.r)
	local x = dot(ip, cam.r)
	x = clamp((math.abs(x) - 0.2) / 0.75, 0, 1) * (x < 0 and -1 or 1)
	local most = clamp(C.slide * h.speed, 14, C.slide_most)
	h.slideMost = most
	local t = now()
	if h.strike or h.wall or h.facade or h.tuck or h.edge and not h.edge.small or L.flare or t < h.burst + 0.15 then x = 0 end
	local want, tight = x * most, false
	if x ~= 0 then
		local way = x < 0 and -1 or 1
		local q, _, d = ray(L.p, along(L.p, r, way * (1.3 + 0.45 * most)), E.SOLID)
		tight = q ~= nil
		if q then want = way * math.min(math.abs(want), math.max((d - 1.3) / 0.45, 0)) end
	end
	if t - (h.slideT or 0) > 0.1 then h.slide = 0 end
	h.slideT = t
	local v = h.slide or 0
	h.slide = v + (want - v) * ease(tight and 12 or math.abs(want) > math.abs(v) and 5.5 or 4, dt)
	if math.abs(h.slide) < 0.05 and want == 0 then h.slide = 0 end
	h.slideWant = want / most
	h.slideV = E.scale(r, h.slide)
	return h.slideV
end
local function slid(h) return h.slideV ~= nil and now() - (h.slideT or 0) < 0.1 end
X.way = function(h, dir)
	local s = h.speed * (h.boost or 1)
	if not slid(h) then return dir or h.dir, s end
	local v = along(E.scale(dir or h.dir, s), h.slideV, 1)
	return unit(v, h.dir), len(v)
end
X.own = function(h, v, n)
	if not slid(h) or h.slide == 0 then return E.minus(v, L.dodge.x) end
	if dot(h.slideV, n) < 0 then h.slide, h.slideV = 0, nil end
	local w = E.scale(h.dir, h.speed)
	return along(w, n, -math.min(dot(w, n), 0))
end
X.bank = function(h) return not slid(h) and 0 or 0.62 * clamp((h.slide or 0) / math.max(h.slideMost or 1, 1), -1, 1) end
X.aside = function(t, h)
	local k = h.slideWant or 0
	if h.sideId and E.CLIPS.strafinl and (E.bodyBusy("strafinl", 0.12) or E.bodyBusy("strafinr", 0.12)) and k * (h.sideId == "strafel" and -1 or 1) > 0.2 then return true end
	if h.vert or math.abs(h.dir[3]) > 0.5 or h.due or h.open or t < h.burst + 0.4 or Anim.leads() then h.sideId = nil; return false end
	local on = math.abs(k) > (h.sideId and 0.2 or 0.4)
	local a, b = Anim.of("strafel"), Anim.of("strafer")
	if not on or not E.CLIPS.strafel or not a.ready or not b.ready then
		if h.sideId then h.sideId = nil; h.clipT = t; act(h.gear > 3 and "fly6" or "cruise3", 0.42) end
		return false
	end
	local id = k < 0 and "strafel" or "strafer"
	if h.sideId ~= id then
		local quick = E.CLIPS.strafinl and Anim.of(k < 0 and "strafinl" or "strafinr")
		h.sideId, h.clipT = id, t
		local c = Anim.body and Anim.body.c
		local out = c and (Anim.TWO[c.to or c.id] or c.id == "rush5")
		sound("whoosh", 0.35, L.p)
		if quick and quick.ready and not out then act(k < 0 and "strafinl" or "strafinr", 0.22) else act(id, 0.4) end
	else act(id, 0.18) end
	return true
end
X.faces = function(ip, cam)
	local f = unit(E.flat(cam.f), L.f)
	local a = math.atan2(ip[1] * f[2] - ip[2] * f[1], dot(ip, f))
	local t = now()
	if t - (X.roundT or 0) > 0.2 then X.round = false end
	X.roundT = t
	X.round = math.abs(a) > (X.round and 2.1 or 2.55)
	return X.round and ip or f
end
L.drive = X
end
