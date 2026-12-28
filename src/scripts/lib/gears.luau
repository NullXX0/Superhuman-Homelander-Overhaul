-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local now, log, L, BTN, CFG, Cam, Ear, Fx, Anim = E.now, E.log, E.L, E.BTN, E.CFG, E.Cam, E.Ear, E.Fx, E.Anim
local cross, len, unit, scale, along, plus, flat, clamp, smooth, ease = E.cross, E.len, E.unit, E.scale, E.along, E.plus, E.flat, E.clamp, E.smooth, E.ease
local sound, dust, ring, rumble, act, ray, groundUnder = E.sound, E.dust, E.ring, E.rumble, E.act, E.ray, E.groundUnder

local X = { k = 0, said = 0 }
local MACH = 340
local RUSH = { [4] = "rush4", [5] = "rush5", [6] = "rush6" }
local LEAD = { [4] = 0.27, [5] = 0.33, [6] = 0.40 }
local FLY = { [4] = "fly4", [5] = "fly5", [6] = "fly6" }
local HOME = {}
for x in string.gmatch("cruise3 stream2 thrust3 swayl swayr climb2 dive1", "%w+") do HOME[x] = true end
local PUSHED = 1.3
local BEND = { [4] = { "veerl", "veerr" }, [6] = { "skewl", "skewr" } }

local function say(h, what)
	X.said = X.said + 1
	if X.said <= 80 then log(string.format("gear %d: %s, %.0f m/s, %.1f s into the flight", h.gear, what, h.speed, now() - h.t0)) end
end
local function ride(name, vol, back) sound(name, vol, plus(Ear.p, scale(L.hero and L.hero.dir or L.f, -(back or 2))), "me") end

X.aim = function(h) return h.due and h.heads or h.gear end
X.watch = function()
	local b, t, h = BTN.fast, now(), L.hero
	local raw = b.raw == true
	if raw and not X.raw then
		if t - (X.upT or -9) > 0.04 then X.downT, X.new = t, true end
	elseif not raw and X.raw then X.upT = t end
	X.raw = raw
	if X.new and raw and L.sprint.soon(h) then
		if t - X.downT > 0.15 then X.new = nil end
		return
	end
	if X.new and (b.hit or raw and t - X.downT > 0.06 or not raw and X.upT - X.downT > 0.045) then
		X.new = nil
		if h and not h.wall then
			local left = #CFG.hero_gears - X.aim(h)
			if left <= 0 and not h.due and t - h.burst > CFG.gear_next then left = 1 end
			local more = math.min((h.more or 0) + 1, left)
			h.more, h.asked = more > 0 and more or nil, t
			rumble(0.06, more > 0 and 0.2 or 0.12)
		end
	elseif not raw then X.new = nil end
end
X.holds = function(h)
	return (h.gear > 3 or h.more ~= nil or h.due ~= nil) and (X.raw or now() - (X.upT or -9) < 0.4)
end
X.ask = function(h)
	local t = now()
	if not h then return BTN.fast.hit and "press" or nil end
	if not h.more then return nil end
	if L.turns.spins() then h.asked = t; return nil end
	if h.edge and not h.edge.small then h.asked = t; return nil end
	if X.aim(h) >= #CFG.hero_gears and (h.due or t - h.burst <= CFG.gear_next or h.dir[3] <= -0.3) then
		if t - h.asked > 4 then h.more = nil end
		return nil
	end
	return "press"
end
X.step = function(h, why)
	local t, to = now(), X.aim(h) + 1
	local quick = t - (h.stepT or -9) < 0.6
	local open = quick and h.open or nil
	h.stepT = t
	L.drive.push(h, to)
	h.more, h.asked = (h.more or 0) > 1 and h.more - 1 or nil, t
	if h.fresh and not h.surge and t < h.burst then
		if to < 4 then h.gear = to else h.heads, h.due, h.why = to, h.burst + 0.1, why end
		rumble(0.08, 0.4)
		say(h, "asked for before the first push")
		return
	end
	if h.gear > 3 and not h.due and to <= #CFG.hero_gears and h.dir[3] <= -0.3 then
		h.gear = to
		ride("whoosh", 0.8)
		rumble(0.15, 0.5)
		say(h, "while it dives")
		return
	end
	h.kicked, h.ran, h.open = nil, nil, nil
	if to > #CFG.hero_gears then
		h.burst, h.fresh, h.surge, h.over = t, true, true, t
		act("kick3", 0.2)
		say(h, "a sprint")
	elseif to < 4 then
		h.gear, h.burst, h.fresh, h.surge, h.over = to, t, true, true, nil
		if quick then h.open = open
		elseif Anim.two() then act("kick4", 0.16)
		else
			h.open = t + 0.38
			act("kick6", X.homely() and 0.16 or 0.24)
		end
		say(h, why)
	elseif h.due then h.heads, h.why = to, why
	else
		local id = not quick and not L.has and not h.steep and h.vert ~= "dive" and RUSH[math.min(to, 6)] or nil
		h.due, h.heads, h.why = math.max(t + (id and LEAD[math.min(to, 6)] or 0.1), open or 0), to, why
		if open then h.fresh = false end
		if id then act(id, 0.16) end
		ride(to == 4 and "whoosh" or "strain", to == 4 and 0.6 or 1)
		rumble(0.25, 0.1 * (to - 3))
	end
end

X.fly = function(h)
	local t = now()
	if h.due and t > h.due + 0.4 then h.due = nil end
	if h.due and t >= h.due then
		h.gear, h.due, h.open = X.aim(h), nil, nil
		h.burst, h.fresh, h.surge, h.over = t, true, true, nil
		say(h, h.why)
	end
end
X.soft = function(h, angle)
	if h.gear < 4 then return 7, 20 end
	return 5 + 2 * smooth(angle / 0.3), 15
end
X.rise = function(h) return CFG.gear_rise * ((h.open or h.due) and 0.8 or 1) end
X.speed = function(h, angle, dt)
	local t, top = now(), L.drive.top(h)
	if h.over and t - h.over < 2.5 then top = top * CFG.sprint end
	top = L.drive.slope(h, top)
	local k = math.max(smooth((angle - 0.12) / 0.5), smooth((len(h.w) - 0.5) / 1))
	top = top + (math.min(top, CFG.gear_radius * CFG.hero_turn * 0.6) - top) * k
	h.top, h.slow = top, k
	local rate = h.speed < top and X.rise(h) or k > 0.1 and 3 or 1.2
	h.speed = h.speed + math.max((top - h.speed) * ease(rate, dt), -320 * dt)
end

local SURGES, BLASTS, BUFFS, GUSTS = { "surge1", "surge2" }, { "blast1", "blast2" }, { "buf1", "buf2", "buf3", "buf4" }, { "gust1", "gust2", "gust3" }
X.gusts = function(t, h, all)
	if L.loaded or L.eyes.o or t - h.burst < 2.5 or math.min(L.ground, L.water or 99) < 4 then return false end
	h.airT = h.airT or t + 2 + 3 * math.random()
	if t < h.airT then return false end
	h.airT, h.clipT = t + 4 + 6 * math.random(), t
	act(Anim.pick(table.unpack(all)), 0.3)
	return true
end
X.clip = function(t, h)
	local b = Anim.body
	if h.due then return b ~= nil and string.sub(b.c.id, 1, 4) == "rush" end
	if not b or h.vert == "dive" or h.dir[3] < -0.5 then return false end
	h.steep = math.abs(h.turn) > (h.steep and 0.55 or 0.85)
	if h.steep then return false end
	h.vert, h.skim = nil, nil
	local leads = Anim.leads()
	if leads then return true end
	local id = b.c.id
	local kind, side = string.sub(id, 1, 4), string.sub(id, -1)
	if kind == "carv" or kind == "bank" then
		h.lean, h.straightT, h.want, h.clipT, h.nextT = false, nil, "cruise", t, t + 5
		act((kind == "carv" and "out" or "even") .. side, 0.24)
		return true
	end
	h.tilt = math.abs(h.turn) > (h.tilt and 0.13 or 0.24)
	local pushed = t - h.burst < PUSHED
	local pushed = pushed and h.blown ~= h.burst
	local want = h.tilt and BEND[pushed and h.gear < 6 and 4 or 6][h.turn > 0 and 1 or 2] or FLY[pushed and math.min(h.gear, 6) or 6]
	if (id == "drop3" or id == "foldl" or id == "foldr") and t - (h.clipT or -9) < (id == "drop3" and 0.6 or 0.4) then return true end
	if not pushed and not HOME[b.c.to or id] and not HOME[id] and id ~= "fly6" and id ~= "skewl" and id ~= "skewr" then
		local back = Anim.TWO[id] and "drop3" or X.RIGHT[id] and "foldl" or Anim.LEFT[id] and "foldr" or nil
		if back then h.clipT = t; act(back, 0.35); return true end
	end
	if want == "fly4" and (id == "fly4" or b.c.to == "fly4") and Anim.of("blast1").ready and Anim.of("blast2").ready then
		h.blown, h.clipT = h.burst, t
		act(Anim.pick("blast1", "blast2"), 0.14)
		return true
	end
	if want == "fly6" and id == "fly6" and X.gusts(t, h, GUSTS) then return true end
	if want ~= id and t - (h.clipT or -9) > 0.35 then h.clipT = t; act(want, h.tilt and 0.4 or 0.5) end
	return true
end

local RIGHT = {}
for x in string.gmatch("cruise1 thrust1 climb1 carvel gcarry gbendl gbendr gbrk fly5", "%w+") do RIGHT[x] = true end
X.RIGHT = RIGHT
local FREE = { surge1 = 0.55, surge2 = 0.6, blast1 = 0.6, blast2 = 0.65, gust1 = 0.15, gust2 = 0.15, gust3 = 0.15, tipl = 0.45, tipr = 0.45, offl = 0.35, offr = 0.35, nosed = 0.4, noseu = 0.4, levelu = 0.4, leveld = 0.4, buf1 = 0.15, buf2 = 0.15, buf3 = 0.15, buf4 = 0.15, settlel = 0, settler = 0, foldl = 0.4, foldr = 0.4, drop3 = 0.6, look3 = 0 }
X.bends = function(id, l, r)
	local h = L.hero
	if not h or not Anim.of(l).ready or not Anim.of(r).ready then return id end
	local turn = math.abs(h.turn) * math.sqrt(math.max(0, 1 - h.dir[3] * h.dir[3]))
	h.tilt = turn > (h.tilt and 0.15 or 0.3)
	return h.tilt and (h.turn > 0 and l or r) or id
end
X.homely = function() local b = Anim.body; return b ~= nil and HOME[b.c.to or b.c.id] == true and not L.turns.spins() end
X.touches = function(t, h)
	local w = L.water and L.water < L.ground - 0.2 and L.water or 99
	if w > 5 then
		if h.wet and t - (h.wetT or -9) > 1.5 then h.wet = nil end
		return false
	end
	h.wetT = t
	if not h.wet then
		if w > 2.6 then return false end
		h.wet = { on = math.random() < CFG.skim_often }
	end
	if not h.wet.on or L.eyes.o or w > (h.skim and 4 or 2.6) then return false end
	h.wet.t0 = h.wet.t0 or t
	if t - h.wet.t0 > CFG.skim_time then h.wet.on = false end
	return h.wet.on
end
local LEVEL = { cruise3 = true, stream2 = true }
X.links = function(t, h, id, want)
	local link
	if want == "swayl" or want == "swayr" then
		if (LEVEL[id] or id == want and t - (h.swayT or -9) < 0.45) and math.abs(h.turn) > 0.5 and t - (h.tipT or -9) > 1.6 then link, h.tipT = want == "swayl" and "tipl" or "tipr", t end
	elseif want == "dive1" then link = (LEVEL[id] or id == "swayl" or id == "swayr") and "nosed" or nil
	elseif want == "climb2" then link = (LEVEL[id] or id == "swayl" or id == "swayr") and "noseu" or nil
	elseif want == h.base then
		if (id == "swayl" or id == "swayr") and t - (h.tipT or -9) < 6 then link, h.tipT = id == "swayl" and "offl" or "offr", nil
		elseif id == "dive1" then link = "levelu" elseif id == "climb2" then link = "leveld" end
	end
	return link and Anim.of(link).ready and link or nil
end
X.home = function(t, h)
	local b = Anim.body
	local is = b and b.c.id or ""
	local id = is == "sfly" and "thrust4" or b and b.c.to or is
	local z, turn, near = h.dir[3], math.abs(h.turn), math.min(L.ground, L.water or 99)
	if t - h.burst > 0.6 then h.vert = z > (h.vert == "climb" and 0.36 or 0.5) and "climb" or z < (h.vert == "dive" and -0.36 or -0.5) and "dive" or nil end
	turn = turn * math.sqrt(math.max(0, 1 - z * z))
	if turn > (h.hard and 0.6 or 0.95) then h.hardT, h.bendS = t, h.turn > 0 and "l" or "r" end
	h.hard = not h.vert and t - (h.hardT or -9) < 0.25
	h.tilt = turn > (h.tilt and 0.15 or 0.3)
	local side = h.hard and h.bendS or h.turn > 0 and "l" or "r"
	local bends = h.hard or is == "look3" and (h.tilt or h.vert ~= nil)
	if FREE[is] and b and (h.vert == "dive" and id ~= "dive1" or h.vert == "climb" and id ~= "climb2") then bends = true end
	if h.hard and id == "sway" .. side then bends = false end
	if Anim.leads() and not (bends and FREE[is] and t - b.t > FREE[is]) then return end
	if not h.hard and not h.vert and math.abs(z) < 0.3 and t - h.burst > 1.9 and X.touches(t, h) then
		h.skim = h.skim or Anim.pick("skim", "skiml")
		h.lean, h.want, h.clipT = false, "cruise", t
		act(h.skim, 0.5)
		return
	end
	h.skim = nil
	if not h.base or t > (h.nextT or 0) then h.base, h.nextT = h.base == "cruise3" and "stream2" or "cruise3", t + 7 + 4 * math.random() end
	local push = h.gear > 1 and t - h.burst < PUSHED and Anim.TWO[id]
	local want = push and (id == "thrust4" and Anim.pick(table.unpack(SURGES)) or "thrust4") or h.vert == "climb" and "climb2" or h.vert == "dive" and "dive1" or (h.tilt or h.hard) and "sway" .. side or h.base
	h.lean, h.want = false, push and "thrust" or h.vert or "cruise"
	if want == h.base and is == want and not L.loaded and t > h.moodT and near > 14 and math.abs(z) < 0.3 and t - h.burst > 5 then
		h.moodT, h.clipT = t + 24 + 16 * math.random(), t
		act("look3", 0.5)
		return
	end
	if is == want and want == h.base and h.speed > 45 and X.gusts(t, h, BUFFS) then return end
	if is == want and (is == "swayl" or is == "swayr") then
		local link = X.links(t, h, id, want)
		if link then h.clipT, h.swayT = t, nil; act(link, 0.25) end
		return
	end
	if is == want or t - (h.clipT or -9) < 0.35 then return end
	h.clipT = t
	if want == "swayl" or want == "swayr" then h.swayT = t end
	if h.hard and t - (h.turnT or -9) > 1.5 then h.turnT = t; sound("whoosh", 0.7, L.p) end
	local link = not push and X.links(t, h, id, want)
	if link then act(link, 0.22)
	elseif push or HOME[id] then act(want, h.vert and 0.45 or want == h.base and HOME[is] and 0.8 or 0.5)
	elseif Anim.TWO[id] then act("drop3", 0.35)
	elseif RIGHT[id] then act("foldl", 0.3)
	elseif Anim.LEFT[id] then act("foldr", 0.3)
	else act(want, 0.5) end
end

local function at(h, secs) return along(L.p, h.dir, h.speed * secs) end
local function cone(h, k)
	for i = 0, 6 do ring(at(h, 0.03 + 0.015 * i), h.dir, 0.7 + 0.48 * (6 - i), 0.88 + 0.12 * (6 - i), 6 + (6 - i), (0.42 - 0.03 * i) * k) end
	for i = 1, 8 do Fx.after(0.035 * i, function()
		local o = L.hero
		if o and o.speed > 250 then if i % 2 == 0 then ring(at(o, 0.05), o.dir, 1.1 + 0.2 * i, 1.1 + 0.1 * i, 18, (0.2 - 0.02 * i) * k) end end
	end) end
end
local function through(h)
	if L.deep.on then return end
	local t = now()
	local again = t - (X.bangT or -9) < 20
	X.bangT, h.sonic = t, true
	local k = again and 0.55 or 1
	cone(h, k)
	ride("clapair", k)
	X.hush = t + 0.36
	rumble(0.18, k)
	Fx.after(0.36, function()
		if not L.hero then return end
		ride("boom", 1.25 * k, 9)
		rumble(0.45, 0.7 * k)
		Fx.gust(14, 1)
	end)
	L.street.boom(h.speed, k)
	if math.min(L.ground, L.water or 99) < 20 then Fx.front(L.p, 14, 0.6, true) end
	if not again then log(string.format("through the wall of air at %.0f m/s", h.speed)) end
end
local function sweep(h, gear)
	if L.deep.on then return end
	local below, wet = groundUnder(L.p, 26), L.water ~= nil and L.water < L.ground
	if wet then below = L.water end
	if below > 24 then return end
	local near = 1 - below / 26
	local z = L.p[3] - 1 - below
	local c = at(h, 0.08)
	c[3] = z
	if not wet then Fx.air(c, 12 + 5 * gear, 0.7, near, gear > 4 and 3 or 2) end
	Fx.front({ c[1], c[2], z + 1 }, 8 + 2 * gear, 0.6 * near, true)
	Fx.gust(16, 1)
	X.lines(h, gear, near, z, wet, 1.6)
end
X.lines = function(h, gear, k, z, wet, gain)
	if wet then return end
	local f = unit(flat(h.dir), L.f)
	local out = { f[2], -f[1], 0 }
	local t = now()
	if not X.soil or t > X.soilT then X.soil, X.soilT = Fx.marks.ground({ L.p[1], L.p[2], z }, { 0, 0, 1 }), t + 0.3 end
	local g = X.soil
	local function puff(p, size, a) Fx.marks.dust(p, size, a, g) end
	local high = math.max(L.p[3] - 1 - z, 0)
	local size, a = (0.7 + 0.22 * gear) * (0.6 + 0.5 * k) * gain, (0.2 + 0.32 * k) * CFG.gear_air
	for s = -1, 1, 2 do
		local ahead = h.speed * (0.05 + 0.03 * math.random())
		local wide = 1 + 0.32 * high + 0.5 * math.random()
		local p = along(along(L.p, f, ahead), out, s * wide)
		local q = ray({ p[1], p[2], L.p[3] + 1.5 }, { p[1], p[2], z - 5 }, 1)
		p[3] = (q and q[3] or z) + 0.2
		puff(p, size, a)
		Fx.after(0.09, function() puff(along(p, out, s * 1.6 * gain), size * 1.25, a * 0.75) end)
		if gear > 4 and h.speed < 60 then Fx.after(0.2, function() local w = along(p, out, s * 3.8 * gain); w[3] = w[3] + 0.5; puff(w, size * 1.5, a * 0.5) end) end
		if gear > 5 then
			Fx.after(0.04, function() puff({ p[1], p[2], p[3] + 0.5 * math.min(high, 5) }, size * 1.3, a * 0.45) end)
			if h.speed < 40 then Fx.after(0.32, function() local w = along(p, out, s * 6.5 * gain); w[3] = w[3] + 0.8; puff(w, size * 1.7, a * 0.32) end) end
		end
	end
end
X.burst = function(h)
	local gear = h.gear
	h.speed = h.speed + (gear == 4 and 12 or 20)
	Cam.kick = gear == 4 and -9 or -11
	rumble(0.35 + 0.08 * (gear - 3), 1)
	ride("surge", 1.2)
	if gear == 4 then
		for i = 0, 2 do ring(at(h, 0.03 + 0.022 * i), h.dir, 1.9 - 0.45 * i, 1.1 - 0.15 * i, 14 - 2 * i, 0.42 - 0.06 * i) end
		ride("shove", 1.1)
		Fx.after(0.12, function() if L.hero then ride("boom", 0.6, 6) end end)
	elseif gear == 5 then
		ring(at(h, 0.05), h.dir, 1.1, 0.8, 14, 0.45)
		ride("shove", 1)
		Fx.after(0.12, function() if L.hero then ride("boom", 0.8, 6) end end)
	else
		ride("launch", 0.95)
		for i = 0, 2 do
			Fx.after(0.13 * i, function()
				local o = L.hero
				if not o then return end
				for j = 0, 2 do ring(at(o, 0.045 + 0.014 * j), o.dir, 1.2 + 0.7 * i + 0.75 * (2 - j), 1 + 0.15 * i, 11 + 2 * i, (0.42 - 0.07 * i) * (1 - 0.18 * j)) end
				ride("boom", 1.1 - 0.25 * i, 4 + 5 * i)
				rumble(0.12, 1 - 0.2 * i)
			end)
		end
	end
	sweep(h, gear)
end
local function air(t, h, k)
	local gear, much = h.gear, CFG.gear_air
	local side = unit(cross(h.dir, { 0, 0, 1 }), { L.f[2], -L.f[1], 0 })
	if t > (X.airT or 0) and (h.slow or 0) < 0.5 then
		if gear == 4 then
			X.airT = t + 0.45 + 0.8 * math.random()
			for i = 0, 1 do
				for s = -1, 1, 2 do dust(along(at(h, 0.035 + 0.02 * i), side, s * (0.5 + 0.3 * i)), 0.55 + 0.2 * i, 1, 0.24 * much) end
			end
		elseif gear == 5 then
			X.airT = t + 0.22 + 0.4 * math.random()
			ring(at(h, 0.06), h.dir, 1 + 0.3 * math.random(), 0.6, 8, 0.17 * much)
		else
			X.airT = t + 0.12 + 0.2 * math.random()
			local w = unit(along(along(h.dir, side, 0.5 * math.random() - 0.25), { 0, 0, 1 }, 0.5 * math.random() - 0.25))
			ring(at(h, 0.07), w, 1.3 + 0.9 * math.random(), 0.75, 8, 0.19 * much)
		end
	end
	local bend = clamp((math.abs(h.turn) - 0.25) / 0.8, 0, 1) * clamp((h.speed - 120) / 120, 0, 1)
	if bend > 0.05 and t > (X.tipT or 0) then
		X.tipT = t + 0.02
		local z, w = gear > 5 and -0.1 or 0.85, gear > 5 and 0.32 or 0.2
		for s = -1, 1, 2 do
			local p = along(along(L.p, h.dir, z), side, s * w)
			dust(along(p, h.dir, h.speed * 0.016), 0.34, 1, (0.14 + 0.22 * bend) * much)
		end
	end
	local near, wet = math.min(L.ground, L.water or 99), L.water ~= nil and L.water <= L.ground
	local reach = 6 + 4 * gear * 0.6
	if near < reach and not L.deep.on and t > (X.lineT or 0) and math.abs(h.dir[3]) < 0.5 then
		X.lineT = t + 0.04
		X.lines(h, gear, (1 - near / reach) * (0.6 + 0.4 * k), L.p[3] - 1 - near, wet, 1)
	end
end
X.tick = function(dt)
	local t, h = now(), L.hero
	if not (L.on and h and (h.gear > 3 or h.due) and not h.wall and not L.flare and not L.wall and not L.down) then h = nil end
	local s = h and h.speed or 0
	X.k = X.k + ((h and clamp((s - 150) / 300, 0, 1) or 0) - X.k) * ease(h and 4 or 7, dt)
	if X.k < 0.004 then X.k = 0 end
	Cam.hum = X.k * CFG.gear_shake
	if h and h.gear > 3 and X.k > 0.004 and not X.low then X.low, X.late = E.loopStart("charge", 0.9), E.loopStart("rush", 0.8) end
	if X.low and X.k <= 0 then E.loopStop(X.low); E.loopStop(X.late); X.low, X.late = nil, nil end
	local open = X.hush and (t < X.hush and 0.12 or 0.12 + 0.88 * smooth((t - X.hush) / 0.5)) or 1
	if open >= 1 then X.hush = nil end
	if X.low then X.low.level, X.late.level = (0.05 + 0.7 * X.k) * open, clamp(1.5 * X.k - 0.55, 0.03, 1) * open end
	if open < 1 then for _, n in ipairs({ "roar", "wind" }) do if L[n] then L[n].level = (L[n].level or 1) * open end end; if L.roar then L.roar.also.level = (L.roar.also.level or 1) * open end end
	if not h then return end
	if h.due then
		Cam.want = math.max(Cam.want or 0, 0.6)
		return
	end
	if h.gear < 4 or t < h.burst then return end
	if s > MACH and not h.sonic then through(h)
	elseif s < MACH - 25 and h.sonic then
		h.sonic = nil
		for i = 0, 1 do ring(at(h, 0.05 + 0.04 * i), h.dir, 1.8 + 1.2 * i, 1.1, 12, 0.26 - 0.08 * i) end
		ride("shove", 0.7, 6)
	end
	air(t, h, X.k)
	if t > (X.padT or 0) and t > (Cam.felt or 0) then
		X.padT = t + 0.1
		rumble(0.12, 0.05 + 0.13 * X.k + 0.12 * (h.slow or 0))
	end
end
X.off = function()
	E.loopStop(X.low); E.loopStop(X.late)
	X.low, X.late, X.k, X.hush, X.new = nil, nil, 0, nil, nil
	Cam.hum = 0
end
return X
end
