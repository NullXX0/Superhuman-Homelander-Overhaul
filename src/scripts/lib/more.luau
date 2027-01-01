-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt
return {
deep = (function()
return function(E)
local L, CFG, BTN, Fx, Anim = E.L, E.CFG, E.BTN, E.Fx, E.Anim
local act, bodyBusy, bodyIs = E.act, E.bodyBusy, E.bodyIs
local call, now, log, me = E.call, E.now, E.log, E.me
local clamp, smooth, ease, len, scale, along, unit = E.clamp, E.smooth, E.ease, E.len, E.scale, E.along, E.unit
local flat = E.flat
local sound, shake, rumble, dust = E.sound, E.shake, E.rumble, E.dust
local C = CFG.deep
local X = { on = false, k = 0, said = 0 }

local function say(...) X.said = X.said + 1; if X.said <= 40 then log("check: under water, " .. string.format(...)) end end
local function splash(up)
	local s = len(L.v)
	local k = clamp(s / 150, 0.15, 1)
	local at = along(L.p, { 0, 0, 1 }, X.d or 0)
	Fx.puff("exp_grd_fire_hydrant_jet_mist", at, 0.8 + 0.8 * k, 0.6)
	dust(at, 1.2 + 0.8 * k, 1, 0.6)
	if s > 40 then Fx.surge.go({ c = { at[1], at[2], at[3] + 0.1 }, reach = 5 + 14 * k, k = 0.5 * k, g = Fx.marks.KINDS.wet }) end
	sound(up and "splash" or "plunge", 0.5 + 0.6 * k, at)
	shake(0.15 + 0.4 * k)
	rumble(0.2, 0.3 + 0.4 * k)
	L.soaked, L.soakT = true, now()
end
local function has(id) return Anim.of(id).ready end
X.pose = function(t, h)
	if not has("wrush") then return false end
	if not X.on then
		if X.riseT and t - X.riseT < 0.1 then X.riseT = nil; act("wrise", 0.16, nil, true); return true end
		return bodyBusy("wrise", 0.2)
	end
	if X.dived and t - X.dived < 0.3 then X.dived = nil; act("wdive", 0.14, nil, true); return true end
	if bodyBusy("wdive", 0.1) then return true end
	if h.rear or L.eyes.o then return false end
	local w = (h.turn or 0) * math.sqrt(math.max(0, 1 - h.dir[3] ^ 2))
	w = w - 0.9 * (h.slideWant or 0)
	local k = X.side and 0.3 or 0.55
	X.side = w > k and "l" or w < -k and "r" or nil
	local id = X.side == "l" and "wbendl" or X.side == "r" and "wbendr" or "wrush"
	if not bodyIs(id) then
		local dives, s = bodyIs("wdive"), Anim.of(id).s
		local phase = not dives and X.wave and (t - X.wave) / s % 1 or 0
		act(id, dives and 0.2 or (bodyIs("whang") or bodyIs("wbendl") or bodyIs("wbendr")) and 0.5 or 0.4, phase)
		X.wave = t - phase * s
	end
	return true
end
X.hangs = function()
	if not X.on or not has("whang") or now() - L.t0 < 0.8 then return false end
	act("whang", L.hero == nil and bodyIs("wrush") and 0.6 or 0.8)
	return true
end

X.off = function(why)
	if not X.on then return end
	X.on = false
	say("out after %.1f s, %.0f m deep at most, %.0f m/s at most%s", now() - X.t0, X.deepest or 0, X.top or 0, type(why) == "string" and ", " .. why or "")
end
X.tops = function(w)
	if not w or C.speed <= 0 or not L.on then if X.on then X.off("no water here") end return w end
	X.d = -(w + 1)
	local wet = call("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", me()) or 0
	local h, d = L.hero, X.d
	if not X.on then
		if L.slam or L.sink or L.down or L.pin.o or L.dip.on or L.haul.o or h and (h.strike or h.wall) then return w end
		local dives = h ~= nil and L.v[3] < -4 and (BTN.low.down or h.plunge)
		if not (d > 0 and dives or d > 1.6 and wet > 0.5) or L.ground - w < 2.2 or now() < (X.dryT or 0) then return w end
		X.on, X.t0, X.top, X.deepest = true, now(), 0, 0
		X.came = dives and h and h.speed > 60
		if dives then X.dived = X.t0; splash(false) end
		L.flare, L.floorZ, L.ride = nil, nil, nil
		say("in at %.0f m/s, the bed is %.0f m down", len(L.v), L.ground - w)
	elseif d < (L.v[3] > 2 and 0 or -0.35) then
		if L.v[3] > 6 then X.riseT = now(); splash(true) end
		X.off()
		return w
	elseif wet > 0.02 then X.wetT = now()
	elseif now() - math.max(X.wetT or -9, X.t0) > 0.4 then
		X.off("it is dry here")
		X.dryT = now() + 5
		return nil
	end
	X.deepest = math.max(X.deepest, d)
	return nil
end
X.steers = function(h, dt)
	if not X.on then return end
	local most = C.speed
	if h.speed > most then h.speed = h.speed + (most - h.speed) * ease(C.drag, dt) end
	if h.flow and h.flow > most then h.flow = h.flow + (most - h.flow) * ease(C.drag, dt) end
	local age, z = now() - X.t0, h.dir[3]
	if X.came and age < C.catch then
		h.speed = h.speed + (math.min(h.speed, C.enter) - h.speed) * ease(C.stop, dt)
		if h.flow then h.flow = math.min(h.flow, h.speed) end
		z = math.max(z, -math.max(C.depth - (X.d or 0), 0) * 3 / math.max(h.speed, 1))
	end
	if L.ground < 60 then z = math.max(z, -math.max(L.ground - 1.2, 0) * 2.5 / math.max(h.speed, 1)) end
	if z > h.dir[3] then
		local f, c = unit(flat(h.dir), L.f), math.sqrt(math.max(1 - z * z, 0))
		h.dir = { f[1] * c, f[2] * c, z }
		h.plunge = false
	end
	L.move.lead("deep", along(scale(h.dir, h.speed), h.slideV or { 0, 0, 0 }, 1))
	X.top = math.max(X.top or 0, h.speed)
end
X.slows = function(dt)
	if not X.on or L.hero then return end
	local s = len(L.v)
	if s > C.hang then L.move.turn("deep", scale(L.v, (s + (C.hang - s) * ease(3, dt)) / s)) end
end
X.lean = function(a)
	if X.k <= 0.01 or has("wrush") then return a end
	local s = len(L.v)
	return a + C.wave * smooth(X.k) * clamp(s / 25, 0, 1) * math.sin(now() * (3.2 + clamp(s / 60, 0, 1.6)))
end
X.tick = function(dt)
	X.k = clamp(X.k + (X.on and dt / 0.5 or -dt / 0.3), 0, 1)
	if not X.on then return end
	if not L.on then X.off("the flight is over"); return end
	for k, o in pairs({ wind = L.wind, hum = L.hum }) do if o and o.level then o.level = o.level * (k == "wind" and 0.12 or 0.5) end end
	if L.roar and L.roar.level then L.roar.level = 0.03; if L.roar.also then L.roar.also.level = 0.03 end end
end
return X
end
end)(),
clap = (function()
return function(E)
	local CFG, L, Fx, BTN = E.CFG, E.L, E.Fx, E.BTN
	local call, now, len, unit, flat, along, minus, clamp, dot, cross, ray = E.call, E.now, E.len, E.unit, E.flat, E.along, E.minus, E.clamp, E.dot, E.cross, E.ray
	local sound, rumble, shake, dust = E.sound, E.rumble, E.shake, E.dust
	local OPEN, MEET, MEET_H = 0.17, 0.13, 0.30
	local X = { next = 0 }
	local function able() return (L.rights.may("clap")) end
	local function out(p, r)
		call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", p[1], p[2], p[3], r)
		local list = L.eyes.fires
		for i = #list, 1, -1 do if len(minus(list[i].p, p)) < r then table.remove(list, i) end end
	end
	local function trail(from, dir, reach, k, run)
		local side = unit(cross(dir, { 0, 0, 1 }), L.f)
		local d, his = 1.6, L.combo.theirs(along(from, dir, reach / 2), reach / 2 + 14)
		while d < reach do
			local at, r, wide, far = along(from, dir, d), math.max(1.5, d * 0.62), d * 0.5 * (math.random() * 2 - 1), d / reach
			Fx.after(Fx.surge.due(run, d), function()
				if not his then out(at, math.min(r, 14)) end
				local p = along(at, side, wide)
				local q = ray(p, { p[1], p[2], p[3] - 8 }, E.SOLID)
				local w = E.waterUnder({ p[1], p[2], p[3] + 1 })
				if w and w < 6 and w > -1 and (not q or p[3] - w > q[3]) then dust({ p[1], p[2], p[3] - w + 0.2 }, 1.2 + 1.2 * k, 1, 0.7)
				elseif q then dust(along({ q[1], q[2], q[3] + 0.2 }, dir, 0.4), (0.8 + 0.9 * k) * (1 - 0.5 * far), nil, 0.5) end
			end)
			d = d + 1.3 + d * 0.07
		end
	end
	local function met(cam, o)
		local hero = o.hero
		local k = hero and 0.6 or o.k
		local power, reach = CFG.clap_least + (CFG.clap_power - CFG.clap_least) * k, CFG.clap_near + (CFG.clap_far - CFG.clap_near) * k
		local chest = { L.p[1], L.p[2], L.p[3] + 0.35 }
		local dir = L.hero and L.hero.dir or nil
		if not dir then
			local q = ray(along(cam.p, cam.f, math.max(dot(minus(chest, cam.p), cam.f), 0) + 0.5), along(cam.p, cam.f, 90), 1) or along(cam.p, cam.f, 90)
			dir = unit(minus(q, chest), cam.f)
			if dot(dir, cam.f) < 0.6 then dir = cam.f end
		end
		local from = along(chest, dir, hero and 1.5 + len(L.v) * 0.1 or 0.6)
		local q, n = ray(chest, along(chest, dir, reach), 1)
		local far = q and len(minus(q, chest)) or 99
		local run, served = nil, L.combo.serve(dir, cam)
		if q and n[3] > 0.6 and dir[3] < -0.6 then
			local w = E.waterUnder(chest)
			local wet = w and chest[3] - 1 - w > q[3] + 0.1
			if wet then q = { q[1], q[2], chest[3] - 1 - w } end
			run = Fx.surge.clock(math.max(far, 2), true)
			Fx.after(0.6 * run.T, function()
				local o = Fx.front({ q[1], q[2], q[3] + 1 }, reach * 0.6, power * clamp(1.15 - far / reach, 0.3, 1), false, nil, nil, 0.6)
				for e in pairs(served) do o.hit[e] = true end
				o.cool, o.run = true, Fx.surge.go({ clap = true, c = q, reach = reach * 0.6, k = power * 0.7, g = wet and Fx.marks.KINDS.wet or Fx.marks.ground(q, n, E.SOLID) })
				Fx.blow(q, 1 + power, 0.5)
			end)
		else
			local o = Fx.front(from, reach, power, false, dir)
			for e in pairs(served) do o.hit[e] = true end
			local f = flat(dir)
			local g, up = ray(from, { from[1], from[2], from[3] - 9 }, E.SOLID)
			local w = E.waterUnder(from)
			if w and w < 8 and w > -2 and (not g or from[3] - 1 - w > g[3]) then g, up = { from[1], from[2], from[3] - 1 - w }, nil end
			if g and len(f) > 0.5 and dir[3] < 0.35 then
				run = Fx.surge.go({ clap = true, c = g, reach = math.min(reach, far + 1), k = power, dir = unit(f), g = up and Fx.marks.ground(g, up, E.SOLID) or Fx.marks.KINDS.wet })
			else run = Fx.surge.clock(math.min(reach, far + 1), true) end
			o.run, o.cool = run, true
		end
		L.panes.hit(from, dir, 0.8 * reach, 8, true)
		Fx.surge.cone(run, from, dir, power)
		trail(from, dir, math.min(reach, far + 1), power, run)
		local back = 2.5 + 5 * k
		if far < 2 then back = back * 2; dust(along(q, dir, -0.2), 1.2 + power, nil, 0.6) end
		if hero then L.hero.speed = L.hero.speed * 0.9
		elseif not L.footCast then L.move.push("clap", along(L.v, dir, -back)) end
		sound("clapair", 1 + 0.4 * k, along(chest, dir, 0.6))
		Fx.after(0.04, function() sound("shove", 0.6 + 0.6 * power, from) end)
		Fx.after(0.05, function() sound("boom", 0.45 + 0.5 * k, from) end)
		shake(0.4 + 0.6 * k)
		L.bend.pulse(-0.10 - 0.08 * k, 0.05, 0.32)
		rumble(0.16 + 0.14 * k, 0.6 + 0.4 * k)
		L.crowd.event("clap", L.p, 20 + 12 * k)
		E.note(string.format("a clap %s: strength %.2f, %.0f m, what stops it is %.0f m away", L.footCast and "on foot" or hero and "in the fast flight" or "in the air", power, reach, far))
	end
	X.stop = function() L.clap = nil end
	X.tick = function(cam, full)
		local t, b, o = now(), BTN.clap, L.clap
		if b.hit and (not BTN.grab.down or L.combo.keeps() or not full and L.combo.ball()) then X.asked = t; rumble(0.05, 0.15) end
		if o and not (o.goT or o.hit) and BTN.grab.hit and t - o.t0 < 0.15 then X.stop(); X.asked = nil; return end
		if o and o.hit and (not (L.on or L.footCast) or X.asked and t >= X.next) then L.clap, o = nil, nil end
		if not o then
			if not X.asked or t - X.asked > 0.3 then X.asked = nil; return end
			if full and L.combo.keeps() then X.asked = not L.force.open and t or nil; return end
			if full then X.asked = nil; return end
			if t < X.next or not (L.on or L.footCast) or not able() then return end
			X.asked = nil
			o = { t0 = t, k = 0, hero = L.hero ~= nil or nil, open = L.combo.ball() and 0.12 or OPEN }
			o.goT = o.hero and t or nil
			L.clap = o
			sound("whoosh", 0.55, L.p)
			rumble(0.08, 0.2)
		end
		if not (L.on or L.footCast) or not o.hit and (not able() or full) or (L.hero ~= nil) ~= (o.hero ~= nil) then
			if not o.hit then L.clap = nil; return end
		end
		if not o.goT then
			o.k = clamp((t - o.t0 - o.open) / CFG.clap_time, 0, 1)
			if o.k > 0 then Fx.breeze(70 * o.k) end
			if t > (o.feelT or 0) then o.feelT = t + 0.1; rumble(0.1, 0.12 + 0.3 * o.k) end
			if t - o.t0 >= o.open and not b.down then o.goT = t; sound("whoosh", 0.7 + 0.4 * o.k, L.p) end
		elseif not o.hit and t - o.goT >= (o.hero and MEET_H or MEET) then
			o.hit, X.next = t, t + CFG.clap_wait
			met(cam, o)
		elseif o.hit and t - o.goT > (o.hero and 0.8 or 1.05) then L.clap = nil end
	end
	return X
end
end)(),
keys = (function()
return function(E)
local Pad, now, Cam, call, Ear, cross, J, CFG, plus, scale, unit = E.Pad, E.now, E.Cam, E.call, E.Ear, E.cross, E.J, E.CFG, E.plus, E.scale, E.unit
local flat = E.flat

local back = { on = false, said = 0 }
local function ahead(x, y, z, rz)
	local d = back.rz and math.abs(E.wrap(rz - back.rz)) or 0
	back.rz = rz
	if Pad.is("RS") or Pad.key("C") then back.t = now() end
	if not (Cam.id and E.L.on) or now() - (back.t or -9) > 0.3 then back.on = false
	elseif d > 2.4 then
		back.on = not back.on
		back.said = back.said + 1
		if back.said <= 6 then E.log("check: the game " .. (back.on and "looked behind for the right stick, the view is turned back" or "looks ahead again")) end
	end
	if not back.on then return x, y, rz end
	return 2 * E.L.p[1] - x, 2 * E.L.p[2] - y, E.wrap(rz + math.pi)
end
local FINAL = { "CAMERA::GET_FINAL_RENDERED_CAM_ROT", "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "CAMERA::GET_FINAL_RENDERED_CAM_FOV" }
local GAME = { "CAMERA::GET_GAMEPLAY_CAM_ROT", "CAMERA::GET_GAMEPLAY_CAM_COORD", "CAMERA::GET_GAMEPLAY_CAM_FOV" }
local function camera()
	local from = Cam.id and GAME or FINAL
	local rx, ry, rz = call(from[1], "i32->v3", 2)
	local x, y, z = call(from[2], "->v3")
	if not rx or not x then return nil end
	x, y, rz = ahead(x, y, z, rz)
	local f = { -math.sin(rz) * math.cos(rx), math.cos(rz) * math.cos(rx), math.sin(rx) }
	local r = { math.cos(rz), math.sin(rz), 0 }
	Ear.p = Cam.id and Cam.p or { x, y, z }
	local heading=rz
	if Cam.id and Cam.f and Cam.f[1]^2+Cam.f[2]^2>0.0001 then heading=math.atan2(-Cam.f[1],Cam.f[2]) end
	pcall(vise.audio.listener, Ear.p[1], Ear.p[2], Ear.p[3], heading)
	Ear.follow()
	E.Near.sees(Ear.p, Cam.id and Cam.f or f, now())
	return { p = { x, y, z }, f = f, r = r, u = cross(r, f), rot = { rx, ry, rz }, fov = call(from[3], "->f32") or 50 }
end

local function newButton() return { down = false, seen = -9, since = -9, long = 0, hit = false, up = false } end
local BTN = { jump = newButton(), grab = newButton(), fire = newButton(), low = newButton(), slam = newButton(), fast = newButton(), eyes = newButton(), clap = newButton(), rs = newButton(), hand = newButton() }
local function press(b, raw, gap)
	local t = now()
	b.hit = false
	b.up = false
	b.raw = raw
	if raw then
		b.seen = t
		if not b.down then b.down = true; b.hit = true; b.since = t end
	elseif b.down and t - b.seen > gap then
		b.down = false
		b.up = true
		b.long = b.seen - b.since
	end
end
local pad = Pad.is
local footKeys = {Q=0x51,F=0x46,G=0x47}
local function key(k)
 if Pad.key(k) then return true end
 local vk=footKeys[k]
 return vk~=nil and E.L~=nil and not E.L.on and Pad.vk(vk)
end
local function readButtons(air)
	press(BTN.jump, key("SPACE") or air and pad("A") or Pad.game(J("INPUT_JUMP")), 0.16)
	local mine = (BTN.flies or E.L.footCast) and not BTN.gun
	if BTN.gate and not BTN.hands() then BTN.gate = nil end
	local starts = mine and not BTN.gate and not key("TAB")
	BTN.lb = (pad("LB") or key("G")) and not key("TAB")
	press(BTN.hand, (pad("LB") or key("G")) and ((BTN.flies or E.L.footCast) and not BTN.gate or BTN.hand.down) or false, 0.05)
	press(BTN.grab, (pad("LT") or Pad.vk(2)) and (starts or mine and BTN.grab.down), 0.05)
	press(BTN.fire, (pad("RT") or Pad.vk(1)) and (starts or mine and BTN.fire.down), 0.05)
	press(BTN.rs, (pad("RS") or key("C")) and (starts or mine and BTN.rs.down), 0.05)
	if BTN.rs.hit then BTN.rs.what = E.H() and "crush" or "shield" elseif not BTN.rs.down then BTN.rs.what = nil end
	local rt = pad("RT") or Pad.vk(1)
	local g, t = E.H(), now()
	local load = g and not (g.windT and not E.L.force.row and not BTN.rtHad) or E.L.seize.o or E.L.haul.o or E.L.shield.on or E.L.fight
	if rt and (load or BTN.rtHad) then BTN.rtHad = t elseif BTN.rtHad and t - BTN.rtHad > 0.1 then BTN.rtHad = nil end
	press(BTN.clap, rt and not BTN.rtHad and (starts or mine and BTN.clap.down), 0.05)
	if BTN.lowVoid and not BTN.ctrl() then BTN.lowVoid = nil end
	press(BTN.low, not BTN.lowVoid and BTN.ctrl(), 0.05)
	BTN.cross = pad("RB") and (BTN.cross or pad("DPAD_DOWN")) or false
	press(BTN.eyes, ((pad("RB") and not BTN.cross) or key("Q")) and (starts or mine and BTN.eyes.down), 0.05)
	press(BTN.slam, pad("Y") or key("Z"), 0.05)
	press(BTN.fast, pad("LS") or Pad.vk(0xA0), 0.16)
end
BTN.hands = function(free) return not free and (pad("LT") or Pad.vk(2)) or pad("RT") or pad("RB") or pad("LB") or pad("RS") or key("Q") or key("G") or key("C") or Pad.vk(1) end
BTN.no = function() E.rumble(CFG.refuse, CFG.refuse_k) end
BTN.move = function()
	local x = (key("D") and 1 or 0) - (key("A") and 1 or 0)
	local y = (key("W") and 1 or 0) - (key("S") and 1 or 0)
	if x == 0 and y == 0 then return Pad.axis("LX"), Pad.axis("LY") end
	return x, y
end
BTN.push = function() local x, y = BTN.move(); return math.max(math.abs(x), math.abs(y)) end
BTN.looks = function()
	local l = math.abs(Pad.axis("RX")) + math.abs(Pad.axis("RY"))
	if l > 0.1 or Pad.fake then return math.min(l, 1) end
	return math.min(CFG.look_mouse * (E.L.fights.turned("INPUT_LOOK_LR") + E.L.fights.turned("INPUT_LOOK_UD")), 1)
end
BTN.shift = function() return pad("LS") or Pad.vk(0xA0) end
BTN.ctrl = function() return pad("B") or Pad.vk(0xA2) end
local function stick(cam)
	local x, y = BTN.move()
	local l = math.sqrt(x * x + y * y)
	if l > 1 then x, y = x / l, y / l end
	return plus(scale(cam.r, x), scale(unit(flat(cam.f), { 0, 1, 0 }), y))
end

E.camera, E.BTN, E.pad, E.key, E.readButtons, E.stick = camera, BTN, pad, key, readButtons, stick
end
end)(),
save = (function()
return function(E)
local L, CFG, Hit, Tk, Anim, Fx = E.L, E.CFG, E.Hit, E.Tk, E.Anim, E.Fx
local call, now, log, act = E.call, E.now, E.log, E.act
local clamp, smooth, ease, len, along, mix, wrap = E.clamp, E.smooth, E.ease, E.len, E.along, E.mix, E.wrap
local coords, exists, setCoords, setRotation, groundUnder, sound, rumble = E.coords, E.exists, E.setCoords, E.setRotation, E.groundUnder, E.sound, E.rumble
local C = CFG.save
local BTN = E.BTN
local AT, TURN = { 0, 0.60, 0 }, math.pi
local X = { said = 0 }
local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: saved, " .. string.format(...)) end end
local function yes(name, e) return call(name, "h->b", e) == true end

local function ready()
	for _, n in ipairs({ "gsavein", "gsave", "gsaveout", "ksavein", "ksave", "ksaveout", "gsavef", "ksavef" }) do local c = Anim.of(n); if not (c and c.ready) then return false end end
	return true
end
X.can = function(e) return ready() and exists(e) and not yes("ENTITY::IS_ENTITY_DEAD", e) end
X.needs = function(e)
	if C.fall <= 0 or not ready() or not exists(e) or yes("ENTITY::IS_ENTITY_DEAD", e) then return nil end
	if yes("FIRE::IS_ENTITY_ON_FIRE", e) then return "fire" end
	local l = L.fights.loose
	if l and l.e == e and (not l.t0 or now() - l.t0 < C.own) then return nil end
	if yes("ENTITY::IS_ENTITY_IN_WATER", e) then return "water" end
	local p, v = coords(e), E.velocity(e)
	if p and v[3] < -C.fall and groundUnder(p, C.high + 2) > C.high then return "fall" end
	return nil
end
X.takes = function(o)
	local m, t = o.m, now()
	X.n = (X.n or 0) + 1
	o.save = { why = o.save, t0 = t, wet = o.save == "fire" and t + 0.9 or nil }
	Tk.play(m.hung, "ksavein", 0.12)
	local v = o.came or { 0, 0, 0 }
	if not L.hero then
		local down = math.max(0.55 * math.min(v[3], L.v[3]), -14, -math.sqrt(12 * math.max(math.min(L.ground, L.water or 99) - 2.2, 0)))
		L.move.turn("save", { L.v[1] + 0.35 * clamp(v[1], -20, 20), L.v[2] + 0.35 * clamp(v[2], -20, 20), math.min(L.v[3], down) })
	elseif L.v[3] < 0 then L.move.rise("save", math.max(0.55 * L.v[3], -14)) end
	L.bend.pulse(-0.07, 0.06, 0.4)
	sound("body", 0.5, m.p); sound("touch", 0.7, m.p)
	rumble(0.2, 0.45)
	if o.save.why ~= "asked" then L.crowd.event("save", m.p, nil, m.e) end
	say("%s, taken in both arms at %.0f m, %.0f m/s downwards", o.save.why, L.ground, -v[3])
end
X.turns = function(o)
	if not o.save then return end
	o.save, o.start, o.turn, o.holdT, o.shut, o.from = nil, nil, nil, now(), 0.25, o.m.p
	o.neck, o.yaw = nil, wrap(L.yaw + math.pi)
	Tk.play(o.m.hung, "neckin", 0.15)
	if L.powerLine then L.powerLine("person", o.m.e, false) end
	say("by the throat now")
end
X.carries = function(o, t, dt)
	local m, s = o.m, o.save
	local h = m.hung
	if not L.carried then return false end
	if s.wet and (t > s.wet or len(L.v) > 25) then s.wet = nil; call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", m.e, false, false) end
	m.v = L.v
	if (L.hero ~= nil) == (s.fly == true) then s.flyT = nil
	else
		s.flyT = s.flyT or t
		if t - s.flyT > (s.fly and 0.25 or 0.1) then s.fly, s.flyT = not s.fly, nil end
	end
	local want = s.down and "ksaveout" or s.fly and "ksavef" or "ksave"
	local id = h.c and h.c.id
	if s.down or id ~= "ksavein" or t - h.t > h.c.s - 0.12 then if id ~= want then Tk.play(h, want, s.down and 0.1 or (want == "ksavef" or id == "ksavef") and 0.5 or 0.2) end end
	Tk.insists(h, t)
	return true
end
X.lowers = function(o, t, dt)
	local s, m = o.save, o.m
	if not s.lowT then s.lowT = t; BTN.low.hit = false end
	local soles = L.ground - 0.04
	local k = ease(9, dt)
	L.move.turn("save", { L.v[1] * (1 - k), L.v[2] * (1 - k), s.down and 0 or -clamp(4 * soles, 0, 3.2) })
	if not s.down and (soles < 0.06 or t - s.lowT > 1.6 and soles < 0.35 or t - s.lowT > 4) then s.down = t; act("gsaveout", 0.12, nil, true) end
	if not s.down or t - s.down < C.down then return false end
	return true
end
X.stands = function(o)
	local e = o.m.e
	local p = coords(e)
	if not p then return end
	local d = E.ray(p, { p[1], p[2], p[3] - 3 }, E.SOLID, e)
	call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", e, false, false)
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, true, true, false)
	if d then p = { p[1], p[2], d[3] + 1 }; setCoords(e, p) end
	setRotation(e, 0, 0, wrap(L.yaw + math.pi))
	E.setVelocity(e, { 0, 0, 0 })
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", e, false)
	Fx.after(0.4, function() if exists(e) and not Hit.mine[e] then call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, true) end end)
	sound("setdown", 0.35, p)
	say("on their feet after %.1f s, %s", now() - o.save.t0, o.save.why)
	L.crowd.event("free", p, nil, e)
	local A = L.crowd.acts
	local function calm() return exists(e) and not Hit.mine[e] and not L.dread.has(e) and not yes("ENTITY::IS_ENTITY_DEAD", e) and not yes("PED::IS_PED_RAGDOLL", e) end
	if calm() then A.play(e, "breathe", 2.6) end
	if o.save.why ~= "asked" then Fx.after(1.1, function() if calm() then local w = A.words.thanks; Tk.cry(e, w[math.random(#w)]) end end) end
	Fx.after(2.8, function() if calm() then A.play(e, "look", 3) end end)
	Fx.after(6, function() if calm() then A.play(e, "leave", 1) end end)
end
X.glue = function(o, p, r, f, u)
	local m = o.m
	o.start = o.start or { E.dot(E.minus(m.p, p), r), E.dot(E.minus(m.p, p), f), E.dot(E.minus(m.p, p), u) }
	local k = smooth((now() - o.holdT) / (o.shut or 0.2))
	local at = mix(o.start, AT, k)
	if o.save.down then
		if not o.save.legs then
			local he, him = yes("PED::IS_PED_MALE", E.me()), yes("PED::IS_PED_MALE", m.e)
			o.save.legs = he == him and 0 or he and -0.11 or 0.085
		end
		at[3] = at[3] + o.save.legs * smooth((now() - o.save.down - 0.15) / 0.35)
	end
	o.turn = o.turn or wrap((o.yaw or L.yaw) - L.yaw)
	local y = o.turn + wrap(TURN - o.turn) * smooth(math.min((now() - o.holdT) / 0.09, 1))
	local _, _, z = E.angles({ math.cos(y), math.sin(y), 0 }, { -math.sin(y), math.cos(y), 0 }, { 0, 0, 1 })
	m.p = along(along(along(p, r, at[1]), f, at[2]), u, at[3])
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.e, E.carrier.e, -1, at[1], at[2], at[3], 0, 0, z, false, false, false, false, 2)
end
X.pose = function(o, t)
	local s = o.save
	if s.down then return true end
	if t - o.holdT < Anim.of("gsavein").s - 0.1 then act("gsavein", 0.3, nil, false) elseif s.fly then act("gsavef", 0.5) else act("gsave", E.bodyIs("gsavef") and 0.5 or 0.2) end
	return true
end
return X
end
end)(),
gate = (function()
return function(E)
local L, now, slide, scale, spring, groundUnder, keepHanging, place = E.L, E.now, E.slide, E.scale, E.spring, E.groundUnder, E.keepHanging, E.place
local land, S, drop, H, Tk, exists, gravity, loopStop, Hit, parkSlot = E.land, E.S, E.drop, E.H, E.Tk, E.exists, E.gravity, E.loopStop, E.Hit, E.parkSlot
local call, me, BTN, log, waterUnder, key, pad, Pad, J, velocity = E.call, E.me, E.BTN, E.log, E.waterUnder, E.key, E.pad, E.Pad, E.J, E.velocity
local len, CFG = E.len, E.CFG

local away = L.rights.away
L.leaveTick = function(dt)
	L.arms.rest(dt)
	local t = now()
	L.move.lead("gate", { L.v[1], L.v[2], math.max(L.v[3] - 9.8 * dt, -60) })
	L.p = slide(L.p, scale(L.v, dt), true)
	spring(L.a, L.av, { 0, 0, 0 }, 260, 1, dt)
	L.turnOver(dt)
	L.ground = groundUnder(L.p, 3)
	keepHanging()
	if not L.on then return end
	place()
	local tilt = math.abs(L.a[1]) + math.abs(L.a[2]) + math.abs(L.a[3])
	if L.ground < 0.05 or t - L.leave > 0.6 or t - L.leave > 0.3 and tilt < 0.03 and not L.whirl then land("powers off") end
end
S.letGo = function()
	pcall(drop)
	if H() then
		for _, m in ipairs(H().list) do pcall(Tk.rails, m); pcall(Tk.bulk.tame, m); if exists(m.e) then gravity(m.e, true) end end
		loopStop(H().hum)
		Tk.grasp(nil)
	end
	Hit.mine = {}
	pcall(Tk.free)
	L.loaded = false
end
S.lost = function(m)
	pcall(Tk.rails, m)
	if m.slot then parkSlot(m.slot) elseif exists(m.e) then gravity(m.e, true) end
end
local function stopAll(why) L.own.stop(why, why == "powers off") end
S.may = function(at)
	if L.on then return true end
	local why = away()
	return (not why or why == "knocked down") and call("PED::IS_PED_CLIMBING", "h->b", me()) ~= true
end
S.anew = function() S.leapSeen, S.leapT, S.leapTwo, S.leapFall, S.leapRun, S.tapT = now(), -9, false, false, false, nil end
local function toggle()
	S.on = not S.on
	BTN.grab.spent = true
	S.flip = now()
	L.rights.lock(not S.on)
	if S.on then for _, n in ipairs({ "grab", "fire", "eyes", "clap", "rs", "hand" }) do local b = BTN[n]; b.down, b.hit, b.up = false, false, false end end
	BTN.gate = S.on or nil
	if S.on then
		S.fxT = nil
		if L.leave then L.state.go("hover") end
		if L.on then L.hum, L.wind, L.roar = nil, nil, nil; L.hums() end
	else S.anew(); stopAll("powers off") end
	log("powers " .. (S.on and "on" or "off"))
end

S.falls = function(at)
	return groundUnder(at, 12) > 1.6 and (waterUnder(at) or 99) > 1.6
end
S.wakes = function(at, t)
	if call("PED::IS_PED_RAGDOLL", "h->b", me()) == true then S.limpT = t end
	if not (key("SPACE") or pad("A") or Pad.game(J("INPUT_JUMP"))) then
		if S.leapT and t - S.leapSeen > 0.05 then S.tapT, S.tapLong, S.leapT = S.leapT, S.leapSeen - S.leapT, nil end
		return false
	end
	local fresh = not S.leapT
	S.leapSeen, S.leapT = t, S.leapT or t
	if not fresh and not S.leapTwo and not S.leapFall and not S.leapRun then return false end
	local why = away()
	local limp = t - (S.limpT or -9) < 1.5
	if fresh then S.chute = (call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me()) or -1) > 0 and velocity(me())[3] > -14 end
	local able = (not why or why == "knocked down") and call("PED::IS_PED_CLIMBING", "h->b", me()) ~= true
	if fresh then
		S.leapTwo = S.tapT ~= nil and t - S.tapT < 0.6 and S.tapLong < 0.35
		S.leapNo = nil
		S.leapFall, S.leapRun = true, pad("A") and pad("LS")
	end
	local swims = L.swims()
	able = able and (swims or not L.climbs())
	local push = BTN.push()
	S.leapTwo = able and S.leapTwo and (not swims or push < 0.35)
	local pace = velocity(me())
	local runs = push >= 0.35 and len({ pace[1], pace[2], 0 }) > 2.5
	S.leapRun = able and S.leapRun and not swims and pad("LS") and push > 0.35
	if S.leapFall and not S.leapNo and t - S.leapT > 0.4 and groundUnder(at, 6) > 2.5 and not (able and (why ~= nil or S.chute or L.faith.air(at))) then
		S.leapNo = true
		log("powers: held in the air, but no: " .. tostring(why or "the game says they do not fall") .. ", parachute " .. tostring(call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me())))
	end
	S.leapFall = able and S.leapFall and (why ~= nil or S.chute or L.faith.air(at)) and groundUnder(at, 6) > 2.5
	if S.leapTwo and not swims and not runs and not limp and call("PED::IS_PED_JUMPING", "h->b", me()) ~= true and call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me()) ~= true then
		if t - S.leapT > 0.8 and not S.leapNo then S.leapNo = true; log("powers: twice, but the game made no jump of it") end
		return false
	end
	local hold = swims and call("PED::IS_PED_SWIMMING_UNDER_WATER", "h->b", me()) == true and CFG.wake_deep or runs and CFG.wake_run or CFG.wake_two
	if not ((S.leapTwo or S.leapRun) and t - S.leapT >= hold or S.leapFall and t - S.leapT >= (S.chute and CFG.wake_chute or CFG.wake)) then return false end
	if S.leapFall and L.faith.turns() then S.late = true; return false end
	log("powers: the jump button " .. (S.leapTwo and (limp and "twice, out of a limp body" or runs and "twice on the run" or "twice") or S.leapRun and "with L3" or "held on the way down"))
	BTN.jump.down, S.leapT, S.tapT = false, nil, nil
	if BTN.shift() then local b = BTN.fast; b.down, b.hit, b.seen, b.since = true, false, t, -9 end
	return true
end
S.quit = function(why)
	S.on, S.flip, S.went = false, now() - 3, why
	S.anew()
	L.rights.lock(true)
	log("powers off: " .. why)
end

E.away, E.stopAll, E.toggle = away, stopAll, toggle
end
end)(),
solid = (function()
return function(E)
local Hit, now, velocity, dot, minus, L, along, CFG, setVelocity = E.Hit, E.now, E.velocity, E.dot, E.minus, E.L, E.along, E.CFG, E.setVelocity
local call, len, Near, exists, calls, coords, clamp, unit, scale = E.call, E.len, E.Near, E.exists, E.calls, E.coords, E.clamp, E.unit, E.scale
local flat, sound, dust, shake, rumble, log, ray = E.flat, E.sound, E.dust, E.shake, E.rumble, E.log, E.ray

local X = { list = {}, listT = 0, askT = 0, ways = {}, wayT = 0, late = 0, looks = 0, empty = 0, told = 0 }
local LONG = 0.45

Hit.met = {}
Hit.meet = function(e, k) Hit.met[e] = { k = k, till = now() + 1.2, time = 0, t = now() } end
local function speedOf(e)
	for _, o in ipairs(Hit.hold) do if o.e == e then return o.v end end
	return velocity(e)
end
Hit.lean = function(e, n)
	local o, t = Hit.met[e], now()
	if not o then return false end
	if t > o.till or o.time > LONG then Hit.met[e] = nil; return false end
	o.time = t - o.t < 0.1 and o.time + (t - o.t) or 0
	o.t = t
	local his = speedOf(e)
	local rel = -dot(minus(L.v, his), n)
	if rel > 0 then
		L.move.turn("solid", along(L.v, n, rel))
		if o.k.kind == "car" and o.k.mass < CFG.pierce_mass and not Hit.saint(e) then setVelocity(e, along(his, n, -math.min(0.4 * rel, 20))) end
	end
	return true
end

local function inside(e, p) local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", e, p[1], p[2], p[3]); return x and { x, y, z } or nil end
local function outside(e, p) local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, p[1], p[2], p[3]); return x and { x, y, z } or nil end
local function around(t)
	if t < X.listT then return end
	X.listT = t + 0.12
	X.list = {}
	local s = len(L.v)
	for _, e in ipairs(Near.list(along(L.p, L.v, 0.1), 12 + 0.3 * s, 2)) do
		local k = exists(e) and Hit.sort(e)
		if k and k.kind == "car" and k.lo and not k.air and k.r < 5 then X.list[#X.list + 1] = { e = e, k = k } end
		if #X.list >= 12 then break end
	end
end
Hit.box = function(a, dir, far)
	local t = now()
	if len(L.v) < 15 then return nil end
	around(t)
	local best
	for _, c in ipairs(X.list) do
		if c.turn ~= calls.turn then c.turn, c.p = calls.turn, exists(c.e) and coords(c.e) or nil end
		local w = c.p and not Hit.mine[c.e] and (Hit.seen[c.e] or 0) < t and minus(c.p, a)
		if w and len(along(w, dir, -clamp(dot(w, dir), 0, far))) < c.k.r + 0.3 then
			local p, q = inside(c.e, a), inside(c.e, along(a, dir, far))
			if p and q then
				local lo, hi = c.k.lo, c.k.hi
				local from, to, axis, sign, least, out, side = 0, 1, nil, 0, 99, nil, 0
				for i = 1, 3 do
					local l = i == 3 and lo[3] + 0.05 or lo[i] - 0.12
					local h = i == 3 and lo[3] + 0.78 * (hi[3] - lo[3]) + 0.1 or hi[i] + 0.12
					local v = q[i] - p[i]
					if p[i] - l < least then least, out, side = p[i] - l, i, -1 end
					if h - p[i] < least then least, out, side = h - p[i], i, 1 end
					if math.abs(v) < 1e-5 then
						if p[i] < l or p[i] > h then to = -1 end
					else
						local u1, u2 = (l - p[i]) / v, (h - p[i]) / v
						local g = -1
						if u1 > u2 then u1, u2, g = u2, u1, 1 end
						if u1 > from then from, axis, sign = u1, i, g end
						to = math.min(to, u2)
					end
				end
				if least > 0 then axis, sign, from = out, side, 0 end
				if from <= to and axis and (not best or from * far < best.l) then best = { l = from * far, e = c.e, axis = axis, sign = sign } end
			end
		end
	end
	if not best then return nil end
	local d = { 0, 0, 0 }
	d[best.axis] = best.sign
	local o, x = outside(best.e, { 0, 0, 0 }), outside(best.e, d)
	if not o or not x then return nil end
	return along(a, dir, best.l), unit(minus(x, o), scale(dir, -1)), best.l, best.e
end

Hit.shove = function(e, at, n, s)
	local k = Hit.sort(e)
	if not k or k.kind ~= "car" or k.mass > CFG.pierce_mass or s < 12 or Hit.saint(e) then return nil end
	if Hit.met[e] and now() < Hit.met[e].till then return 0.97 end
	local c = coords(e) or at
	local v = math.min(1.2 * s / math.max(L.time.k, 0.12), CFG.ram_most)
	local side = flat(minus(c, L.p))
	side = unit(along(side, n, -dot(side, n)), { -n[2], n[1], 0 })
	local out = along(along(scale(n, -v), side, 0.35 * v), { 0, 0, 1 }, math.min(0.15 * v, 9))
	local w = scale(E.cross(minus(at, c), scale(n, -v)), 0.5 / math.max(k.r * k.r, 0.25))
	if len(w) > 9 then w = scale(unit(w), 9) end
	Hit.wreck(e, at, 0.7 * s)
	Hit.give(e, k, out, w)
	Hit.hold[#Hit.hold + 1] = { e = e, v = out, w = w, t = now() + 0.1 }
	Hit.meet(e, k)
	Hit.pass(e, k, out, 1)
	local power = clamp(s / 90, 0.2, 1)
	sound("wreck", 0.7 + 0.4 * power, at)
	dust(at, 1 + 1.2 * power)
	shake(0.4 + 0.6 * power)
	rumble(0.25, 0.5 + 0.5 * power)
	log(string.format("check: the run into a car of %.0f kg at %.0f m/s, it flies off with %.0f", k.mass, s, v))
	return 1 - clamp(k.mass / 9000, 0.08, 0.5)
end

Hit.early = function(hit)
	local t, s = now(), len(L.v)
	if s < 45 then X.last, X.ways = nil, {}; return end
	if t > X.askT then
		X.askT = t + 0.08
		for _, u in ipairs({ 0.25, 0.8 }) do local p = along(L.p, L.v, u); call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", p[1], p[2], p[3]) end
		if L.ground < 120 then
			local p = along(L.p, L.v, 0.12)
			X.looks = X.looks + 1
			if call("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", p[1], p[2], p[3]) == false then X.empty = X.empty + 1 end
		end
	end
	if hit > 0 or L.past() then X.last = nil end
	if t > X.wayT then
		X.wayT = t + 0.1
		if X.last and #X.ways < 12 and len(minus(L.p, X.last)) < 0.25 * s then X.ways[#X.ways + 1] = { a = X.last, b = L.p, t = t } end
		X.last = L.p
		local o = X.ways[1]
		if o and t - o.t > 0.5 then
			table.remove(X.ways, 1)
			local q = ray(o.a, o.b, 1)
			if q then
				X.late = X.late + 1
				if X.told < 20 then X.told = X.told + 1; log(string.format("check: BAD, flown through a wall at %.0f %.0f %.0f with %.0f m/s: it was not there in time", q[1], q[2], q[3], s)) end
			end
		end
	end
end
Hit.solidOff = function()
	if X.looks > 20 then log(string.format("check: walls ahead, %d looks, not there yet %d times, flown through %d", X.looks, X.empty, X.late)) end
	Hit.met, X.list, X.ways, X.last, X.looks, X.empty, X.late = {}, {}, {}, nil, 0, 0, 0
end
end
end)(),
air = (function()
return function(E)
local call, now, J, L, CFG = E.call, E.now, E.J, E.L, E.CFG
local clamp, smooth, dot = E.clamp, E.smooth, E.dot
local X = { on = {}, things = {}, tails = {} }
local HAZE, VAPOUR = "ent_amb_heathaze", "veh_plane_wingtip"
local THREADS = {
	{ bone = "SKEL_L_Hand", size = 1, from = 28, full = 130 }, { bone = "SKEL_R_Hand", size = 1, from = 28, full = 130 },
	{ bone = "SKEL_L_UpperArm", size = 0.6, from = 70, full = 220 }, { bone = "SKEL_R_UpperArm", size = 0.6, from = 70, full = 220 },
}
local UNDER = { low = { 0, 0, -1.1, 1.4 }, left = { -0.45, 0, -0.55, 0.8 }, right = { 0.45, 0, -0.55, 0.8 } }
local MOST = 8

local function start(kind, e, size, x, y, z, pitch)
	if not E.ready() then return nil end
	local h = call("GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY", "u32,h,v3,v3,f32,b,b,b,b,i32->i32", J(kind), e, x, y, z, pitch or 0, 0, 0, size, false, false, false, false, 0)
	return h and h > 0 and h or nil
end
local function set(o, x, y, z, pitch) call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", o.h, x, y, z, pitch or 0, 0, 0) end
local function strength(o, k) if math.abs(k - (o.k or -1)) > 0.02 then o.k = k; call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA", "i32,f32->", o.h, k) end end
local function size(o, s) if math.abs(s - (o.s or -1)) > 0.05 then o.s = s; call("GRAPHICS::SET_PARTICLE_FX_LOOPED_SCALE", "i32,f32->", o.h, s) end end
local function stop(list, key, hard)
	local o = list[key]
	if not o then return end
	list[key] = nil
	pcall(call, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", o.h, false)
	if hard then pcall(call, "GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", o.h, false) end
end

local function under(hero)
	local v = (hero or L.deep.on) and 99 or E.len(L.v)
	local k = clamp(1.15 - v / 22, 0, 1) * CFG.air_bend
	if k < 0.1 then for key in pairs(UNDER) do stop(X.on, key) end return end
	for key, w in pairs(UNDER) do
		local o = X.on[key]
		if not o then
			local h = start(HAZE, E.me(), w[4], w[1], w[2], w[3])
			if not h then return end
			o = { h = h }; X.on[key] = o
		end
		strength(o, k)
	end
end
local function threads(dt)
	local hero = L.hero
	local v = hero and not L.deep.on and not L.down and not hero.wall and hero.speed or 0
	local d = hero and hero.dir
	if L.fight then
		v = E.len(L.v)
		d = v > 1 and { L.v[1] / v, L.v[2] / v, L.v[3] / v } or nil
	end
	if d and X.dir and dt > 0 then
		local bend = math.acos(clamp(dot(d, X.dir), -1, 1)) / dt
		X.bend = (X.bend or 0) + (clamp(bend / 1.6, 0, 1) - (X.bend or 0)) * clamp(dt * 5, 0, 1)
	end
	X.dir = d and { d[1], d[2], d[3] } or nil
	for i, w in ipairs(THREADS) do
		local k = smooth(clamp((v - w.from) / (w.full - w.from), 0, 1))
		k = v > w.from and clamp(0.35 + 0.65 * k + 0.4 * (X.bend or 0) + 0.45 * L.near.cloud, 0, 1) * CFG.air_threads * (1 - 0.7 * smooth(clamp((-d[3] - 0.2) / 0.5, 0, 1))) or 0
		if k < 0.05 then stop(X.on, i)
		else
			local b = E.bone(w.bone)
			local x, y, z
			if b then x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", E.me(), b[1], b[2], b[3]) end
			if x and x * x + y * y + z * z < 4 then
				local s, o = w.size * (1.6 + 0.9 * k + 0.8 * L.near.cloud), X.on[i]
				if not o then
					local h = start(VAPOUR, E.me(), s, x, y, z)
					if not h then return end
					o = { h = h, s = s }; X.on[i] = o
					call("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", h, J("speed"), 1, false)
				end
				set(o, x, y, z, 0)
				strength(o, clamp(k, 0, 1) * (w.size < 1 and 0.3 or 0.45)); size(o, s)
			end
		end
	end
end
local function litter()
	local hero, t = L.hero, now()
	if not hero or L.deep.on or L.down or hero.wall or hero.speed < 16 or L.ground > 7 or L.ground < 0 or L.water and L.water <= L.ground or t < (X.litterT or 0) or CFG.air_litter <= 0 then return end
	local k = (1 - L.ground / 7) * clamp(hero.speed / 70, 0.4, 1)
	X.litterT = t + 0.1 / math.max(k * CFG.air_litter, 0.25)
	local d, side, lead = hero.dir, (math.random() - 0.5) * 5, clamp(hero.speed * 0.35, 5, 30)
	local x, y = L.p[1] + d[1] * lead - d[2] * side, L.p[2] + d[2] * lead + d[1] * side
	local z = E.Fx.floor(x, y, L.p[3] - 1 - L.ground)
	if not z then return end
	local p = { x, y, z + 0.4 }
	local g = E.Fx.marks.ground({ p[1], p[2], p[3] - 0.4 }, { 0, 0, 1 })
	if not g or not g.litter then return end
	X.blade = not X.blade
	if g.burns and X.blade then E.Fx.source("ent_amb_wind_grass", p, 1.2, 0.5) else E.Fx.source("ent_amb_wind_leaves", p, 1, 0.5) end
end
X.tail = function(e, v)
	local k = smooth(clamp((v - 9) / 22, 0, 1)) * CFG.air_threads
	local o = X.tails[e]
	if k < 0.05 then stop(X.tails, e); return end
	if not o then
		local h = start(VAPOUR, e, 2.4, 0, 0, 0.1)
		if not h then return end
		o = { h = h, s = 2.4 }; X.tails[e] = o
		call("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", h, J("speed"), 1, false)
	end
	o.t = now()
	strength(o, 0.9 * k)
end
local BOW = { { 0, 1.25, 0.1, 2 }, { -0.7, 1, 0.1, 1.7 }, { 0.7, 1, 0.1, 1.7 }, { 0, 1.1, 0.85, 1.6 }, { 0, 1.05, -0.6, 1.6 }, { -0.4, 1.2, 0.5, 1.8 }, { 0.4, 1.2, 0.5, 1.8 } }
X.bow = function(k)
	k = k * CFG.air_bend
	for i, w in ipairs(BOW) do
		local key = "bow" .. i
		local o = X.on[key]
		if k < 0.08 then stop(X.on, key)
		else
			if not o then
				local h = start(HAZE, E.me(), w[4], w[1], w[2], w[3])
				if not h then return end
				o = { h = h }; X.on[key] = o
			end
			strength(o, math.min(k, 1)); size(o, w[4] * (0.8 + 0.4 * k))
		end
	end
end
X.tick = function(dt)
	for e, o in pairs(X.tails) do if now() - o.t > 0.15 then stop(X.tails, e) end end
	if not L.on then if next(X.on) or next(X.things) then X.off() end return end
	under(L.hero)
	threads(dt)
	litter()
end
X.held = function(list)
	local here, n = {}, 0
	for _, m in ipairs(list) do
		if CFG.air_bend <= 0 then break end
		local r = clamp(m.r, 0.4, 3.5)
		for i = 1, r > 0.9 and 2 or 1 do
			n = n + 1
			if n > MOST then break end
			local key = m.e .. i
			here[key] = true
			if not X.things[key] then
				local h = start(HAZE, m.e, clamp(1.1 * r, 0.6, 2.5), 0, r > 0.9 and (i == 1 and 0.55 or -0.55) * r or 0, 0)
				if h and not X.told then X.told = true; E.log(string.format("air: the first haze round a thing in the grip, %.1f m", r)) end
				if h then X.things[key] = { h = h }; strength(X.things[key], math.min(CFG.air_bend, 1)) end
			end
		end
	end
	for key in pairs(X.things) do if not here[key] then stop(X.things, key) end end
end
X.off = function()
	for k in pairs(X.on) do stop(X.on, k, true) end
	for key in pairs(X.things) do stop(X.things, key, true) end
	for e in pairs(X.tails) do stop(X.tails, e, true) end
	X.dir, X.bend = nil, nil
end
return X
end
end)(),
journal = (function()
return function(E)
local log, Anim, L, bodyAge, now, CFG, call, me, boneTag, unit = E.log, E.Anim, E.L, E.bodyAge, E.now, E.CFG, E.call, E.me, E.boneTag, E.unit
local minus, len, clamp, dot, calm, bodyAxes, wrap, flat, BTN = E.minus, E.len, E.clamp, E.dot, E.calm, E.bodyAxes, E.wrap, E.flat, E.BTN

local Watch = { n = 0, bones = nil, worst = 0, frames = 0 }
local PARTS = { "SKEL_Head", "SKEL_R_Hand", "SKEL_L_Hand", "SKEL_R_Foot", "SKEL_L_Foot", "SKEL_L_UpperArm", "SKEL_R_UpperArm", "SKEL_Pelvis" }
Watch.report = function(why)
	Watch.told = (Watch.told or 0) + 1
	if Watch.frames > 0 and (Watch.n > 0 or Watch.told <= 40) then
		log(string.format("check: %s, %d frames, %.0f a second, the mod takes %.1f ms of each (at most %.1f), %d blinks, the biggest move in one frame %.0f cm (%s)", why, Watch.frames, Watch.frames / math.max(Watch.time or 0, 0.01), 1000 * (Watch.cost or 0) / Watch.frames, 1000 * (Watch.top or 0), Watch.n, Watch.worst * 100, Watch.at or "-"))
	end
	Watch.n, Watch.worst, Watch.frames, Watch.time, Watch.cost, Watch.top, Watch.at, Watch.bones = 0, 0, 0, 0, 0, 0, nil, nil
end
Watch.hips = function(z)
	local b = Anim.body
	if not b or not b.c.low or b.told or not L.hip0 or not L.down or bodyAge() < b.c.lowT or now() - b.t0 < 0.2 then return end
	b.told = true
	if bodyAge() > b.c.lowT + 0.08 and not b.c.loop then return end
	local is, off = z - (L.p[3] - 1) - L.hip0, L.toes()
	Watch.deep = (Watch.deep or 0) + 1
	if Watch.deep <= 40 then log(string.format("check: %s, the hip is %.0f cm lower than standing, made for %.0f; the feet %.1f cm over the ground", b.c.id, -100 * is, -100 * b.c.low, 100 * ((off or 0) - (L.h0 or 0.03)))) end
	if not Anim.plain and b.c.low < -0.25 and not b.c.loop then
		Anim.flat = is > 0.35 * b.c.low and (Anim.flat or 0) + 1 or 0
		if Anim.flat >= 3 then Anim.plain = true; log("check: the game leaves out the way of the hip, the carrier does it from here on") end
	end
end
Watch.tick = function(dt)
	if not CFG.self_check then return end
	local busy = L.on or now() - L.ended < 0.6
	if now() - (Watch.seenT or 0) > 0.1 then Watch.bones = nil end
	Watch.seenT = now()
	if not busy then if Watch.frames > 0 then Watch.report("flight over") end return end
	local b = {}
	for i, n in ipairs(PARTS) do
		local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", me(), boneTag(n), 0, 0, 0)
		if not x then return end
		b[i] = { x, y, z }
	end
	local hips, facing = b[8], unit(minus(b[7], b[6]))
	Watch.hips(hips[3])
	local clip = Anim.body and Anim.body.c.id or "the game"
	local was = Watch.bones
	Watch.frames, Watch.time = Watch.frames + 1, (Watch.time or 0) + dt
	Watch.cost, Watch.top = (Watch.cost or 0) + (Watch.own or 0), math.max(Watch.top or 0, Watch.own or 0)
	if was and dt < 0.05 then
		local far, part, hand = 0, 1, 0
		for i = 1, 5 do
			local d = len(minus(minus(b[i], hips), was.r[i]))
			if d > far then far, part = d, i end
			if i == 2 or i == 3 then hand = math.max(hand, d) end
		end
		L.handStep = hand
		local up = L.on and now() - L.t0 or 9
		if up < 0.6 then
			local o = Watch.up and Watch.up.t0 == L.t0 and Watch.up or { far = 0, jerk = 0, t0 = L.t0 }
			Watch.up = o
			if far / dt > o.far then o.far, o.part, o.at = far / dt, PARTS[part], up end
			if o.v then o.jerk = math.max(o.jerk, len(minus(L.v, o.v))) end
			o.v = { L.v[1], L.v[2], L.v[3] }
		elseif Watch.up then
			local o = Watch.up
			Watch.up, Watch.ups = nil, (Watch.ups or 0) + 1
			if Watch.ups <= 30 and o.part then log(string.format("check: taken off, the fastest was %s with %.1f m/s, %.2f s after, the speed never changed by more than %.1f m/s in one picture", o.part, o.far, o.at, o.jerk)) end
		end
		local turned = math.acos(clamp(dot(facing, was.facing), -1, 1))
		local blink = far > math.max(0.3, 26 * dt) or turned > 1.0
		local where = (blink or far > Watch.worst) and string.format("%s, %s > %s, %.2f s in", PARTS[part], Watch.clip, clip, Anim.body and bodyAge() or -1)
		if far > Watch.worst then Watch.worst, Watch.at = far, where end
		if blink then
			Watch.n = Watch.n + 1
			Watch.all = (Watch.all or 0) + 1
			Watch.box("blink", where)
			if Watch.all <= 60 then log(string.format("check: blink, %.0f cm, turned %.0f deg in %.0f ms: %s", far * 100, math.deg(turned), dt * 1000, where)) end
		end
	end
	local r = {}
	for i = 1, 5 do r[i] = minus(b[i], hips) end
	Watch.bones, Watch.clip = { r = r, facing = facing }, clip
	if not Watch.faced and L.carried and calm() and bodyAge() > 0.9 then
		Watch.faced = true
		local right, _, up = bodyAxes()
		local s, h = dot(minus(b[7], b[6]), right), dot(minus(b[1], hips), up)
		log(string.format("check: the body %s (right shoulder %.2f m to the right, head %.2f m over the hips)", s > 0.15 and h > 0.2 and "faces the way it flies" or "IS TURNED THE WRONG WAY", s, h))
	end
end

local Box = { ring = {}, n = 0, last = {}, left = 24, turns = {}, clips = {} }
Box.say = function(kind, what)
	local t = now()
	if t - (Box.last[kind] or -99) < 12 or Box.left <= 0 or Box.due then return end
	Box.last[kind], Box.left = t, Box.left - 1
	Box.due, Box.kind = t + 0.5, kind .. ": " .. what
end
Box.tick = function(dt)
	if not CFG.self_check then return end
	local t = now()
	if Box.due and t >= Box.due then
		Box.due, Box.out = nil, { "box: " .. Box.kind }
		for i = Box.n + 1, Box.n + 60 do
			local s = Box.ring[(i - 1) % 60 + 1]
			if s and i % 2 == 0 and t - s.t < 3.2 then Box.out[#Box.out + 1] = string.format("box %5.2f %s", s.t - t, s.s) end
		end
	end
	for _ = 1, 8 do if Box.out and #Box.out > 0 then log(table.remove(Box.out, 1)) end end
	if not L.on then Box.was = nil; return end
	local id = Anim.body and Anim.body.c.id or "-"
	local state = L.hero and (L.hero.plunge and "plunge" or L.hero.tuck and "tuck" or "hero" .. L.hero.gear) or L.down and (L.down.out and "leaving" or "landing") or L.wall and "wall " .. L.wall.kind
		or L.slam and "slam" or "hover"
	if L.eyes.o then state = state .. "+eyes" end
	local w = Box.was
	local rate = w and not (L.hero and L.hero.kicked and t - L.hero.t0 < 0.1) and math.abs(wrap(L.yaw - w.yaw)) / math.max(dt, 0.005) or 0
	local tilt = math.sqrt(L.av[1] ^ 2 + L.av[2] ^ 2)
	local ip = L.ip or { 0, 0, 0 }
	if t - (Box.at or 0) >= 0.05 then
	Box.at, Box.n = t, Box.n + 1
	Box.ring[(Box.n - 1) % 60 + 1] = { t = t, s = string.format("%-13s %-9s %4.2fs over %5.1f v %5.1f up %6.1f lean %4.0f bank %4.0f yaw/s %4.0f stick %4.1f %4.1f %s%s%s%s%s%s feet %4.1f", state, id, bodyAge(), math.min(L.ground, 999),
		len(flat(L.v)), L.v[3], math.deg(L.a[1]), math.deg(L.a[2]), math.deg(w and wrap(L.yaw - w.yaw) or 0) / math.max(dt, 0.005), dot(ip, L.f), dot(ip, { L.f[2], -L.f[1], 0 }),
		BTN.jump.down and "A" or ".", BTN.low.down and "B" or ".", BTN.fast.down and "L" or ".", BTN.grab.down and "T" or ".", BTN.fire.down and "R" or ".", BTN.slam.down and "Y" or ".", (L.off or 0) * 100) }
	end
	local dir = L.v[3] > 1.5 and 1 or L.v[3] < -1.5 and -1 or 0
	if L.slam or L.stun or L.hurt or BTN.jump.down or BTN.low.down or L.ground > 15 then Box.turns, Box.dir = {}, 0
	elseif dir ~= 0 and dir ~= Box.dir then
		Box.dir = dir
		Box.turns[#Box.turns + 1] = t
		while #Box.turns > 0 and t - Box.turns[1] > 2.5 do table.remove(Box.turns, 1) end
		if #Box.turns >= 4 then Box.say("height", "goes up and down near the ground"); Box.turns = {} end
	end
	if not L.hurt and not L.stun and not L.down and tilt > 9.5 then Box.say("tilt", string.format("the body tilts with %.0f deg/s", math.deg(tilt))) end
	if rate > 12.5 then Box.say("turn", string.format("the body turns with %.0f deg/s", math.deg(rate))) end
	if L.down and not L.down.run and math.abs(L.off or 0) > 0.05 then
		Box.offT = Box.offT or t
		if t - Box.offT > 0.25 then Box.say("feet", string.format("the feet are %.0f cm off the ground", L.off * 100)) end
	else Box.offT = nil end
	if w and w.id ~= id then
		Box.clips[#Box.clips + 1] = t
		while #Box.clips > 0 and t - Box.clips[1] > 2 do table.remove(Box.clips, 1) end
		if #Box.clips >= 7 then Box.say("clips", "the moves flicker"); Box.clips = {} end
	end
	Box.was = { yaw = L.yaw, id = id }
end

E.Watch, E.Box = Watch, Box
end
end)(),
rights = (function()
return function(E)
local L, BTN, CFG, call, J, now, len, minus = E.L, E.BTN, E.CFG, E.call, E.J, E.now, E.len, E.minus
local State = L.state
local X = {}
local function set(words) local r = {}; for w in string.gmatch(words, "%w+") do r[w] = true end return r end

local MAY = {
	eyes = { at = set("hover fast wall"), but = set("stun hurt strike clap") },
	clap = { at = set("hover fast"), but = set("stun hurt ram flare strike towall") },
	fight = { at = set("hover"), but = set("stun hurt clap catch limp") },
	seize = { at = set("hover fast"), but = set("stun hurt clap catch limp strike towall") },
	shield = { at = set("hover"), but = set("stun hurt clap") },
	pose = { at = set("hover perch"), but = {} },
}
X.may = function(what)
	local r = MAY[what]
	local foot=L.footCast and (what=="eyes" or what=="clap" or what=="shield")
	if not foot and not r.at[State.at] then return false, State.at end
	local but, h, hurt = r.but, L.hero, L.hurt
	if hurt and string.sub(hurt, 1, 3) == "ram" then hurt = "ram" elseif hurt then hurt = "hurt" end
	local why = but.stun and L.stun and "stun" or hurt and but[hurt] and hurt or but.catch and L.catch and "catch" or but.limp and L.limpT and "limp"
		or but.flare and L.flare and "flare" or but.clap and L.clap and not (what == "shield" and L.clap.hit) and "clap" or h and (but.strike and h.strike and "strike" or but.towall and h.wall and "towall") or nil
	return not why, why
end

X.camera = function() return not L.on and "game" or L.arms.view and "weapon" or CFG.flight_camera and "flight" or "game" end

local function list(names) local r = {}; for w in string.gmatch(names, "[%w_]+") do r[#r + 1] = J("INPUT_" .. w) end return r end
local TAKEN = {
	air = list("PARACHUTE_DEPLOY PARACHUTE_DETACH DIVE DUCK ENTER COVER LOOK_BEHIND"),
	throws = list("QUICK_THROW_AIM"),
	wheel = list("SELECT_WEAPON SELECT_ITEM_WHEEL SELECT_NEXT_WHEEL OPEN_WHEEL_MENU SELECT_NEXT_WEAPON SELECT_PREV_WEAPON NEXT_WEAPON PREV_WEAPON TOGGLE_HOLSTER"),
	legs = list("MOVE_LR MOVE_UD SPRINT"),
	blows = list("MELEE_ATTACK MELEE_ATTACK_LIGHT MELEE_ATTACK_HEAVY MELEE_ATTACK_ALTERNATE MELEE_BLOCK MELEE_GRAPPLE"),
	shots = list("AIM ATTACK ATTACK2"),
	reload = list("RELOAD"),
	lock = { 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B },
}
local BEHIND = J("INPUT_LOOK_BEHIND")
local function take(which) for _, h in ipairs(TAKEN[which]) do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end end
X.buttons = function()
	take("air")
	take("throws")
	if BTN.lb then X.lbT = now() end
	if now() - (X.lbT or -9) < 0.5 then take("wheel") end
	if not (L.down and L.landing.steps(L.down)) then take("legs") end
	if BTN.gun then
		if BTN.low.raw and not L.arms.view then take("reload") end
		if not L.arms.strikes() then take("blows") end
	else
		take("shots")
		take("blows")
		take("reload")
		take("lock")
	end
end
X.foot = function()
	if BTN.hand.raw then take("wheel") end
	if L.seize.o and L.seize.o.foot then
		call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,J("INPUT_ENTER"),true)
		take("wheel")
	end
	take("shots");take("blows");take("throws")
	if BTN.eyes.down then call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,J("INPUT_COVER"),true) end
	if BTN.rs.down then
  X.ahead()
  call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,J("INPUT_CAMERA_ZOOM"),true)
  call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,J("INPUT_DUCK"),true)
 end
end
X.runs = function()
	for _, n in ipairs({ "air", "throws", "legs", "shots", "blows", "reload" }) do take(n) end
end
X.ahead = function() call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, BEHIND, true) end
X.shut = function() take("wheel"); take("throws") end
X.rest = function()
	for _, n in ipairs({ "blows", "reload" }) do take(n) end
end

X.lock = function(allowed) call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", E.me(), 724, not allowed) end
X.keep = function()
	local t, own = now(), not BTN.gun
	if own ~= X.own then X.own, X.lockT = own, nil end
	if t - (X.lockT or -9) <= 1 then return end
	X.lockT = t
	X.lock(not own)
	if own and call("CAMERA::IS_GAMEPLAY_HINT_ACTIVE", "->b") == true then call("CAMERA::STOP_CODE_GAMEPLAY_HINT", "b->", true) end
end

local function rides() return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", E.me(), false, false, true) == true end
X.taken = function(t)
	local me, Move, box = E.me(), E.Move, E.carrier.e
	if not (L.on and L.carried) or L.board.native() then X.oddT = nil; return nil end
	local held = call("ENTITY::IS_ENTITY_ATTACHED", "h->b", me) == true
	local theirs = held and call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", me, box) == false
	local scene = theirs and X.away()
	if not scene and (L.down and L.down.out or L.out.go or t - L.t0 < 0.3) then X.oddT = nil; return nil end
	local c, was = E.coords(me), Move.e == box and Move.last
	if not c or not was and not scene then return nil end
	was = was or c
	local far = math.min(len(minus(c, was)), len(minus(c, L.p)))
	local grab = L.seize.o or L.haul and L.haul.o or L.board and L.board.o
	local pace = math.max(len(L.v), grab and grab.fly and len(grab.fly) or 0)
	local car = rides()
	local why = car and "in a vehicle" or call("PLAYER::IS_PLAYER_TELEPORT_ACTIVE", "->b") == true and "the game moves them"
		or far > 5 + 0.2 * pace and "they were put somewhere else"
		or theirs and "a scene has the body" or nil
	if not why then X.oddT = nil; return nil end
	X.oddT = X.oddT or t
	if not car and not scene and t - X.oddT < 0.1 and (held or far < 5 + 0.2 * pace) then return nil end
	X.oddT = nil
	E.log(string.format("the body is taken: %s, %.1f m off, %s", why, far, held and "hung on something else" or "free"))
	L.move.lead("rights", { 0, 0, 0 }); L.p = { c[1], c[2], c[3] + L.BELOW }
	if held and not theirs then call("ENTITY::DETACH_ENTITY", "h,b,b->", me, true, true) end
	if E.exists(box) then E.setCoords(box, { c[1], c[2], c[3] - 40 }); Move.last = nil end
	L.carried = false
	if not car then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", me, true, true, false) end
	return why
end
X.away = function()
	local me = E.me()
	if call("ENTITY::IS_ENTITY_DEAD", "h->b", me) == true then return "dead" end
	if call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return "cutscene" end
	if call("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true then return "faded out" end
	if not L.on then
		local led = call("PLAYER::IS_PLAYER_CONTROL_ON", "i32->b", call("PLAYER::PLAYER_ID","->i32") or 0)
		if led == true then X.led = true elseif led == false and X.led then return "the game leads" end
		if call("PED::IS_PED_RAGDOLL", "h->b", me) == true then return "knocked down" end
	end
	if rides() then return "in a vehicle" end
	return nil
end
X.fresh = function() X.oddT, X.lockT = nil, nil end
return X
end
end)(),
hand = (function()
return function(E)
local Tk, CFG, L, clamp, takeEntity, H, S, sound, rumble, Anim, act = E.Tk, E.CFG, E.L, E.clamp, E.takeEntity, E.H, E.S, E.sound, E.rumble, E.Anim, E.act
local now, BTN, drop, shoot, bodyIs = E.now, E.BTN, E.drop, E.shoot, E.bodyIs

Tk.far = function() return CFG.hand.reach + (L.on and clamp(L.ground, 0, 40) + clamp(0.5 * E.len(L.v), 0, 110) or 0) end
Tk.reach = function(cam, at)
	for i, o in ipairs(Tk.grip.take(cam, at, Tk.far())) do takeEntity(o.e, o.kind, at, i, o.d) end
	Tk.lost, Tk.more = 0, 0
	if not H() then if not S.miss then sound("whoosh", 0.45); rumble(0.07, 0.18) end else S.miss = nil; H().heavy = math.max(H().heavy, clamp(0.07 * (#H().list - 2), 0, 0.6)) end
end
Tk.refill = function(at)
	while Tk.lost > 0 do
		Tk.lost = Tk.lost - 1
		local o = Tk.more < 8 and Tk.grip.next(at, H() and H().list or {})
		if not o then break end
		Tk.more = Tk.more + 1
		takeEntity(o.e, o.kind, at, H() and 3 or 1, 0)
	end
	Tk.lost = 0
end
Tk.there = function()
	local n = 0
	for _, m in ipairs(H().list) do if m.phase ~= "pull" then n = n + 1 end end
	return n >= math.max(1, 0.7 * #H().list)
end
Tk.swing = function()
	local two = H().heavy > 0.35
	local id = two and "hurl" or Anim.pick("throw1", "throw2", "throw3", "throw4")
	if L.hero then act(two and "hhurl" or Anim.of("hthrow2").ready and Anim.pick("hthrow", "hthrow2") or "hthrow", 0.1, nil, true) end
	return id, L.hero and (two and 0.42 or 0.3) or two and 0.44 or 0.34
end
Tk.wind = function(force, cam)
	local t = now()
	if not (force or Tk.there()) then return end
	local id, wait = Tk.swing()
	table.sort(H().list, function(u, v) return u.r < v.r end)
	H().windT, H().many = t, #H().list
	for i, m in ipairs(H().list) do m.phase, m.out = "wind", t + wait + (i - 1) * math.min(0.05, 0.42 / math.max(H().many - 1, 1)) end
	S.throw = { id = id, t = t }
end
local function telekinesis(cam, at, dt)
	local b, t = BTN.grab, now()
	if H() then L.crush.tick(H(), dt) elseif L.crush.g then L.crush.off() end
	if L.seize.o then
		if b.hit then b.spent = true end
		L.seize.tick(cam, dt)
		local o = L.seize.o
		if H() and o and b.down then
			local v = L.v
			if o.at == "take" and o.fly then L.move.lead("hand", o.fly) end
			Tk.hold(cam, at, dt)
			L.move.lead("hand", v)
		elseif H() and o then drop() end
		return
	end
	if L.haul.o then if b.hit then b.spent = true end L.haul.tick(cam, dt); return end
	if b.hit then b.spent = false end
	if not L.footCast and L.seize.asks(cam) then return end
	if (Tk.lost or 0) > 0 then if b.down and not (H() and H().go) then Tk.refill(at); if not H() and b.down then S.miss = { t = t, next = t + 0.25 } end else Tk.lost = 0 end end
	if H() then
		local g = H().goal
		if not g then
			Tk.grip.look(cam, at)
			g = Tk.grip.aim(cam, at)
			if g.e ~= S.aimed then S.aimed = g.e; if g.e then rumble(0.05, 0.12) end end
		end
		if L.force.volley(cam, at, b.down) then
			if H() then Tk.hold(cam, at, dt) end
			return
		end
		if BTN.fire.hit and b.down and not H().go then
			H().go = t
			rumble(0.06, 0.25)
			if Tk.there() then H().goal = g end
		elseif not b.down and not H().go then
			local m = H().list[1]
			if m then Tk.grip.say("let", "the button let go of %d, first a %s, after %.1f s, %s, %.0f m from them, at %.0f m/s", #H().list, m.kind, t - H().t0, m.phase, E.len(E.minus(m.p, at)), E.len(L.v)) end
			drop()
			return
		end
		if not BTN.flies and not L.footCast and not H().windT then drop(); return end
		if H().go and not H().windT then
			Tk.wind(t - H().go > 0.9, cam)
			if H() and H().windT and not H().goal then H().goal = g end
		end
		if H().windT then
			for i = #H().list, 1, -1 do
				local m = H().list[i]
				if t >= m.out then
					if not H().sent then H().goal = Tk.grip.aim(cam, at) end
					shoot(cam, at, m)
					if not H() then return end
				end
			end
		end
		Tk.hold(cam, at, dt)
		return
	end
	if not BTN.flies and not L.footCast and not S.miss then return end
	Tk.grip.open = S.miss and 1 + math.min(1.5, 1.5 * (t - S.miss.t)) or 1
	Tk.grip.watch(cam, at, Tk.far())
	if L.clap or L.eyes.o then S.miss = nil end
	if L.clap or L.combo.busy() then return end
	if S.miss then
		if BTN.fire.hit then rumble(0.05, 0.15) end
		if not b.down then S.miss.over = S.miss.over or t
		elseif t > S.miss.next and not S.miss.over then S.miss.next = t + 0.2; Tk.reach(cam, at) end
		if S.miss and S.miss.over and t - S.miss.t > 0.75 then S.miss = nil end
		if H() then return end
	end
	if b.down and not b.spent and t - b.since > 0.05 and not L.slam then
		b.spent = true
		S.throw, S.miss = nil, nil
		Tk.reach(cam, at)
		if not H() then
			S.miss = { t = t, next = t + 0.25 }
			if L.hero and L.gears.homely() then act("hmiss", 0.15) end
		end
		if H() and BTN.fire.down and BTN.fire.since > b.since - 0.1 and not L.force.ask() then H().go = t end
	end
end
local function castTick(cam)
	local t, id, blend, phase = now(), nil, 0.3, nil
	local free = L.footCast or L.rights.may("pose")
	if S.throw and (L.clap or not free) then S.throw.over = true end
	if not free then id = nil
	elseif L.combo.pose() then id, blend, phase = L.combo.pose()
	elseif L.clap then
		local o = L.clap
		if o.goT then id, blend = "clap", o.open < 0.2 and 0.1 or 0.05
		elseif t - o.t0 < 0.6 then id, blend = "clapin", 0.14
		else id, blend = "clapl", 0.2 end
	elseif L.force.pose(cam) then id, blend, phase = L.force.pose(cam)
	elseif S.throw and not S.throw.over and t - S.throw.t < Anim.of("f" .. S.throw.id).s - (H() and 0.15 or 0.25) then
		id, blend = S.throw.id, t - (L.t0 or -9) < 0.1 and 0.16 or 0.08
	elseif L.haul.o then id = nil
	elseif H() then
		local two = H().heavy > 0.35
		if not H().first then H().first, H().rest, H().restT = two and "heavy1" or Anim.pick("grab1", "grab2"), "hold1", t + 5 end
		if t - H().t0 < Anim.of("f" .. H().first).s - 0.1 then id, blend = H().first, 0.16
		elseif L.crush.pose() then id, blend, phase = L.crush.pose()
		elseif two then id = "heavy"
		else
			local up, was = cam.f[3], Anim.cast
			if t > H().restT then H().restT, H().rest = t + 5 + 4 * math.random(), Anim.pick("hold1", "hold2", "hold3") end
			id = up > (was == "holdu" and 0.3 or 0.42) and "holdu" or up < (was == "holdd" and -0.3 or -0.42) and "holdd" or H().rest
			if id == H().rest and was ~= id then blend = 0.5 end
		end
	elseif L.shield.pose() then id, blend = L.shield.pose()
	elseif L.letT and t - L.letT < 0.6 and not S.miss and not L.eyes.o then id, blend = "let", 0.12
	elseif S.miss then
		local age = t - S.miss.t
		local whole = Anim.of("fmiss").s - 0.08
		id, blend = age < whole and "miss" or "seek", age < 0.2 and 0.16 or 0.3
	elseif L.eyes.o and not L.footCast then
		id, blend = L.eyes.level(cam.f, Anim.cast), string.sub(Anim.cast or "", 1, 4) == "look" and 0.22 or 0.35
	end
	local mark = S.throw and id == S.throw.id and S.throw.t or nil
	Anim.again = mark ~= nil and Anim.mark ~= nil and mark ~= Anim.mark and id == Anim.cast
	Anim.mark = mark
	Anim.cast, Anim.castBlend, Anim.castPhase = id, blend, phase
end
Anim.gesture = function(id)
	id = Anim.real(id)
	if Anim.again and bodyIs(id) then act(id, 0.12, nil, true) else act(id, Anim.castBlend, Anim.castPhase or Anim.sync(id)) end
	Anim.again = false
end

E.telekinesis, E.castTick = telekinesis, castTick
end
end)(),
clinch = (function()
return function(E)
local call, now, log, L, Tk, CLIPS, Anim = E.call, E.now, E.log, E.L, E.Tk, E.CLIPS, E.Anim
local exists, coords, setCoords, ray, gravity, SOLID, me = E.exists, E.coords, E.setCoords, E.ray, E.gravity, E.SOLID, E.me
local along, minus, plus, unit, scale, mix, len, wrap, clamp, smooth = E.along, E.minus, E.plus, E.unit, E.scale, E.mix, E.len, E.wrap, E.clamp, E.smooth
local X = { said = 0, n = 0, sum = 0, many = 0, most = 0 }
local AT = { 0.03, 0.83, 0.04 }
local TAKE = 0.09

local function blow(id, answer, hit, hold, out, limb, to, o)
	o.clip, o.answer, o.hit, o.hold, o.out, o.limb, o.to = id, answer, hit, hold, out, limb, to
	o.x, o.on, o.thick, o.lean, o.k, o.up, o.stop = true, 1, 0.15, 0, o.k or 1, o.up or 0.1, hold - hit
	o.at, o.man = AT, AT
	return o
end
local GRIP = {
	blow("xjab", "kjab", 0.233, 0.333, 0.367, "SKEL_R_Hand", "SKEL_Head", {}),
	blow("xrib", "krib", 0.267, 0.4, 0.433, "SKEL_R_Hand", "SKEL_Spine3", {}),
	blow("xhook", "khook", 0.3, 0.433, 0.467, "SKEL_R_Hand", "SKEL_Head", {}),
	blow("xknee", "kknee", 0.333, 0.467, 0.5, "SKEL_R_Calf", "SKEL_Spine1", {}),
	blow("xelbow", "kelbow", 0.367, 0.467, 0.5, "SKEL_R_Forearm", "SKEL_Neck0", {}),
}
local QUICK = {
	blow("xqr", "kqr", 0.167, 0.267, 0.3, "SKEL_R_Hand", "SKEL_Head", { fast = true, side = -1 }),
	blow("xqh", "kqh", 0.167, 0.267, 0.3, "SKEL_L_Hand", "SKEL_Head", { fast = true, side = 1 }),
	blow("xqb", "kqb", 0.167, 0.267, 0.3, "SKEL_R_Hand", "SKEL_Spine0", { fast = true, side = 0 }),
	blow("xql", "kql", 0.167, 0.267, 0.3, "SKEL_L_Hand", "SKEL_Spine3", { fast = true, side = 1 }),
	blow("xqo", "kqo", 0.167, 0.267, 0.3, "SKEL_R_Hand", "SKEL_Head", { fast = true, side = -1 }),
	blow("xqk", "kqk", 0.167, 0.267, 0.3, "SKEL_R_Calf", "SKEL_Spine1", { fast = true, side = 0 }),
}
local LONG = blow("xlong", "klong", 0.4, 0.533, 0.6, "SKEL_R_Hand", "SKEL_Head", { sends = true, wind = 0.29, way = { 0, 1 }, up = 0.16, k = 1.25 })
local KICK = blow("xkick", "kkick", 0.433, 0.533, 0.6, "SKEL_R_Foot", "SKEL_Spine3", { sends = true, wind = 0.27, way = { -0.55, 0.85 }, up = 0.2, k = 1.5 })
local UPPER = blow("xupper", "kupper", 0.367, 0.467, 0.55, "SKEL_R_Hand", "SKEL_Head", { sends = true, wind = 0.26, way = { 0, 0.25 }, up = 1.1, k = 1 })
local HAMMER = blow("xhammer", "khammer", 0.4, 0.533, 0.6, "SKEL_R_Hand", "SKEL_Head", { sends = true, wind = 0.29, way = { 0, 0.5 }, up = -0.85, k = 1.15 })
local SENDS = { { LONG, KICK, UPPER, HAMMER }, { KICK, LONG, HAMMER, UPPER }, { UPPER, KICK, LONG, HAMMER } }
X.LONG = LONG

local function say(...) X.said = X.said + 1; if X.said <= 40 then log("check: blows in pairs, " .. string.format(...)) end end
local function yes(name, e) return call(name, "h->b", e) == true end
local function ready()
	local a, b = Anim.of("xheld"), Anim.of("xlong")
	return a and a.ready and b and b.ready and CLIPS.kheld.ready and CLIPS.kheld_f.ready and CLIPS.klong.ready and CLIPS.klong_f.ready
end
local function there(b)
	local c, a, w = Anim.of(b.clip), CLIPS[b.answer], CLIPS[b.answer .. "_f"]
	return c and c.ready and a and a.ready and w and w.ready and b or nil
end
X.picks = function(o, row, haste, high)
	if o.stuck or not ready() or not L.carried or yes("ENTITY::IS_ENTITY_DEAD", o.e) then return nil end
	X.n = X.n + 1
	local b
	if row then
		if haste >= 1.5 then
			for _ = 1, #QUICK do o.qn = (o.qn or 0) + 1; b = QUICK[(o.qn - 1) % #QUICK + 1]; if there(b) then break end end
		else o.qn, o.xn = nil, (o.xn or X.n) + 1; b = GRIP[o.xn % #GRIP + 1] end
	else
		local set = SENDS[(o.set or X.n) % #SENDS + 1]
		o.set, o.qn = o.set or X.n, nil
		o.xs = (o.xs or -1) + 1
		b = set[o.xs % #set + 1]
		if b == HAMMER and high < 30 then o.xs = o.xs + 1; b = set[o.xs % #set + 1] end
	end
	return there(b)
end
X.rate = function(b, haste)
	if b.sends then return clamp(1.4 * haste, 1.4, 1.6) end
	return b.fast and clamp(0.85 * haste, 1, 1.4) or clamp(1.3 * haste, 1, 1.8)
end
X.meets = function(o, b, t)
	if X.o and (X.o.b or b.still) then return { L.p[1], L.p[2], L.p[3] } end
	if X.o then
		local q, l = along(X.o.from, X.o.v, b.hitT - X.o.t0), b.line
		return { q[1] - l[1] * AT[2] - l[2] * AT[1], q[2] - l[2] * AT[2] + l[1] * AT[1], q[3] - AT[3] }
	end
	local d, l = math.max(0, b.hitT - t), b.line
	local q = plus(o.p, scale(o.v, d))
	return { q[1] - l[1] * AT[2] - l[2] * AT[1], q[2] - l[2] * AT[2] + l[1] * AT[1], q[3] - AT[3] - ((b.on or o.close) and 0 or 4.9 * d * d) }
end
X.waits = function(v, t)
	local o = X.o
	if o and not o.b then o.v = { v[1], v[2], v[3] }; o.from = along(o.m.p, v, o.t0 - t) end
end
X.way = function(b, line) return along(scale(line, b.way[2]), { line[2], -line[1], 0 }, b.way[1]) end

X.takes = function(o, t, hitT)
	if X.o then return true end
	if not L.carried or not exists(o.e) or yes("ENTITY::IS_ENTITY_DEAD", o.e) then return false end
	local p = coords(o.e) or o.p
	local m = { e = o.e, p = p, v = { 0, 0, 0 }, r = 0.8, human = true, seed = 6 * math.random() }
	if not Tk.hang(m) then return false end
	local h = m.hung
	if h.s then h.s.used, h.s = false, nil end
	if h.pinned then call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, false); h.pinned = nil end
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", m.e, false)
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", m.e, true)
	Tk.play(h, "kheld", 0.08)
	X.o = { m = m, t0 = t, take = clamp((hitT or t + TAKE) - t, 0.02, TAKE), from = p, v = { o.v[1], o.v[2], o.v[3] }, turn = wrap(h.yaw - L.yaw) }
	return true
end
X.answers = function(b, t, rate)
	local o = X.o
	if not o then return end
	Tk.play(o.m.hung, b.answer, 0.03)
	o.b, o.hitT, o.backT = b, t, not b.sends and t + CLIPS[b.answer].s - 0.05 or nil
	if b.sends then o.letT = t + b.stop / rate end
end
X.tick = function(t)
	local o = X.o
	if not o then return false end
	if not exists(o.m.e) then X.o = nil; return false end
	if yes("ENTITY::IS_ENTITY_DEAD", o.m.e) then X.off(); return true end
	if o.b and not o.seen and t > o.hitT + 0.02 then
		o.seen = true
		local function bone(e, n) local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0); return x and { x, y, z } end
		local a, c = bone(me(), o.b.limb), bone(o.m.e, o.b.to)
		if a and c then
			local d = len(minus(a, c))
			X.sum, X.many, X.most = X.sum + d, X.many + 1, math.max(X.most, d)
			local at = call("ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", me(), Anim.of(o.b.clip).dict, Anim.of(o.b.clip).clip)
			say("%s lands, %s is %.2f m from %s; held %.2f s before it; %.3f s after it the clip is at %.3f of %.3f", o.b.clip, o.b.limb, d, o.b.to, o.hitT - o.t0, t - o.hitT, (tonumber(at) or -1) * Anim.of(o.b.clip).s, o.b.hit)
		end
	end
	if o.backT and t > o.backT then o.backT = nil; Tk.play(o.m.hung, "kheld", 0.32) end
	if o.letT and t >= o.letT then X.off(); return true end
	return false
end
X.hit = function() if X.o then X.o.seen = nil end end
X.glue = function(p, r, f, u)
	local o = X.o
	if not o or not o.m.hung or not exists(o.m.e) then return end
	local function of(v) return { E.dot(v, r), E.dot(v, f), E.dot(v, u) } end
	local k = smooth((now() - o.t0) / o.take)
	local at = k < 1 and mix(of(minus(along(o.from, o.v, now() - o.t0), p)), AT, k) or AT
	local y = o.turn + wrap(math.pi - o.turn) * k
	local x, y_, z = E.angles({ math.cos(y), math.sin(y), 0 }, { -math.sin(y), math.cos(y), 0 }, { 0, 0, 1 })
	o.m.p = along(along(along(p, r, at[1]), f, at[2]), u, at[3])
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", o.m.e, E.carrier.e, -1, at[1], at[2], at[3], x, y_, z, false, false, false, false, 2)
end
X.off = function()
	local o = X.o
	if not o then return end
	X.o = nil
	local m = o.m
	if not exists(m.e) then m.hung = nil; return end
	if yes("ENTITY::IS_ENTITY_ATTACHED", m.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", m.e, true, true) end
	local at = coords(m.e)
	if not at or len(minus(at, m.p)) > 2 then setCoords(m.e, m.p) end
	local q, n = ray(L.p, along(m.p, unit(minus(m.p, L.p)), 0.4), SOLID, m.e)
	if q then setCoords(m.e, along(q, n, 0.45)) end
	Tk.unhang(m)
	gravity(m.e, true)
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", m.e, false)
end
X.TAKE, X.FROM = TAKE, 0.08
return X
end
end)(),
faith = (function()
return function(E)
local L, CFG, Anim, S = E.L, E.CFG, E.Anim, E.S
local call, now, log, me, velocity = E.call, E.now, E.log, E.me, E.velocity
local groundUnder, waterUnder, act, bodyAge, bodyKeep, bodyStop = E.groundUnder, E.waterUnder, E.act, E.bodyAge, E.bodyKeep, E.bodyStop
local J, setVelocity, sound = E.J, E.setVelocity, E.sound
local C = CFG.faith
local FALLS = 0x200
local X = { said = 0, airT = nil, last = "" }

local function say(...) X.said = X.said + 1; if X.said <= 40 then log("check: leap of faith, " .. string.format(...)) end end
local function limp(ped, yes)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", ped, yes)
	if yes then call("PED::CLEAR_RAGDOLL_BLOCKING_FLAGS", "h,u32->", ped, FALLS) else call("PED::SET_RAGDOLL_BLOCKING_FLAGS", "h,i32->", ped, FALLS) end
end
local function health() return call("ENTITY::GET_ENTITY_HEALTH", "h->i32", me()) or 0 end
local function drops(at)
	local ground, water = groundUnder(at, 150), waterUnder(at)
	if water and water > -0.5 and water < ground then return water, ground - water > 1.6 end
	return ground, false
end
local function left(v, d) return (math.sqrt(v * v + 19.6 * math.max(d, 0)) - v) / 9.8 end
local function theirs()
	return (call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me()) or -1) > 0
		or call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", me(), J("GADGET_PARACHUTE"), 0, false) == true or L.busy()
end

X.off = function(why)
	local o, other = X.o, why == "somebody else is played now"
	if other then X.after = nil end
	if not o then return end
	X.o = nil
	if E.exists(o.ped) then limp(o.ped, true) end
	if me() == o.ped then
		if why ~= "the flight" then bodyStop(0.12) end
	end
	say("%.0f m down, %.1f s, %.0f m/s at the end, the end: %s; the clip was pushed out %d times", o.z - L.p[3], now() - o.t0, o.v or 0, tostring(why), (Anim.outs or 0) - o.outs)
	X.after = why ~= "the flight" and not other and me() == o.ped and { t = now(), hp = o.hp } or nil
end
local function begins(at, t, v)
	local limps = call("PED::IS_PED_RAGDOLL", "h->b", me()) == true
	local d, sea = drops(at)
	if d < C.least then return end
	local go = velocity(me())
	if not limps and drops({ at[1] + 0.6 * go[1], at[2] + 0.6 * go[2], at[3] }) < C.least then return end
	if limps and (t - X.airT < C.limp or d < C.limp_high) then return end
	if theirs() or not Anim.of("foff").ready or not Anim.of("fswan").ready then return end
	if limps then
		local was = velocity(me())
		call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
		setVelocity(me(), was)
	end
	limp(me(), false)
	X.o = { ped = me(), t0 = t, z = at[3], hp = health(), outs = Anim.outs or 0, turnT = t + 1.4 + math.random(), sea = sea }
	local time = left(v, d)
	local turn = time > 2.3 and X.last ~= "foff2" and math.random() < C.tricks and Anim.of("foff2").ready and Anim.of("foff2b").ready
	X.last = turn and "foff2" or "foff"
	act(limps and "fswan" or X.last, limps and 0 or 0.18, 0, true)
	say("from %.0f m, %s, %.1f s to go%s", d, sea and "the sea" or "the ground", time, limps and ", out of a limp fall" or "")
end
local function spins(id) return id == "foff2" and bodyAge() > 0.2 or id == "foff2b" and bodyAge() < 0.42 end
X.air = function(at)
	if call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me()) == true then return true end
	return X.o ~= nil and -velocity(me())[3] > 2 and groundUnder(at, 3) > 0.6
end
X.tick = function(at, t, walking)
	if C.least <= 0 then return end
	local w = X.after
	if w and call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me()) ~= true then w.stood = true end
	if w and t - w.t > 1.6 then
		local up = walking and not w.stood and groundUnder(at, 3) < 0.6 and not E.away() and not L.busy() and call("PED::IS_PED_JUMPING", "h->b", me()) ~= true
		say("then health %d to %d%s", w.hp, health(), up and ", still falling as far as the game knows: its task is cleared" or "")
		if up and call("PED::IS_PED_RAGDOLL", "h->b", me()) ~= true then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false) end
		X.after = nil
	end
	local o = X.o
	local air = walking and X.air(at)
	if not walking then
		local v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me(), false)
		local m = v and E.exists(v) and call("ENTITY::GET_ENTITY_MODEL", "h->u64", v)
		if m and (call("VEHICLE::IS_THIS_MODEL_A_HELI", "u64->b", m) == true or call("VEHICLE::IS_THIS_MODEL_A_PLANE", "u64->b", m) == true) then X.wingT = t end
	end
	if air then X.airSeen = t elseif X.no and walking and t - (X.airSeen or -9) < 0.4 then return end
	if not air then
		X.airT, X.no = nil, nil
		if o then X.off(walking and "down" or "in a vehicle") end
		return
	end
	X.airT = X.airT or t
	if X.no then return end
	local v = -velocity(me())[3]
	if not o then
		if t - X.airT < 0.12 or v < 2.5 or t < (X.lookT or 0) then return end
		X.lookT = t + 0.05
		local why = E.away()
		if why and why ~= "knocked down" then return end
		if X.airT - (X.wingT or -9) < 1.5 then X.no = true; say("not this time: out of a machine that flies, the parachute is the game's, state %s", tostring(call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me()))); return end
		begins(at, t, v)
		return
	end
	o.v = v
	local why = E.away()
	if why and why ~= "knocked down" then X.no = true; X.off(why); return end
	if theirs() then X.no = true; X.off("a parachute or a ladder"); return end
	limp(o.ped, false)
	local d, sea = drops(at)
	local time = left(math.max(v, 0), d)
	if not sea and time < C.ground then X.no = true; X.off("the ground"); return end
	if sea and d < 0.2 then X.no = true; X.off("the sea"); return end
	local b, had = Anim.body, Anim.outs or 0
	if b then b.seen = math.min(b.seen, b.t0 + 0.12) end
	bodyKeep()
	if (Anim.outs or 0) > had then
		if t - (o.outT or -9) > 0.45 then o.quick = 0 end
		o.outT, o.quick = t, (o.quick or 0) + 1
	end
	if (o.quick or 0) >= 2 or t - o.t0 > 0.5 and not Anim.body then
		X.no = true
		X.off(string.format("the game keeps the body, %d times in a row%s", o.quick or 0, call("PED::IS_PED_RAGDOLL", "h->b", me()) == true and ", limp" or ""))
		return
	end
	local id, age = Anim.body and Anim.body.c.id or "", bodyAge()
	if S.leapT and S.leapT > 0 or S.late then
		if id == "foff2" and age > Anim.body.c.s - 0.012 then act("foff2b", 0, 0, true)
		elseif not o.calm and id ~= "fdive" and not spins(id) then
			o.calm = true
			act(X.back(id, age) and "fsky" or "fswan", 0.18, 0, true)
		end
		return
	end
	o.calm = nil
	if id == "fdive" then return end
	local face = id == "foff" or id == "foff2b" or id == "fswan" or id == "fface"
	if id == "foff2" and age > Anim.body.c.s - 0.012 then act("foff2b", 0, 0, true); return end
	if sea and time < 0.75 and face and (id ~= "foff2b" or age > 0.4) and (id ~= "fface" or age > 0.35) then act("fdive", 0.14, 0, true); return end
	if (id == "foff" or id == "foff2b" or id == "fface") and age > Anim.body.c.s - 0.2 then act("fswan", 0.25); o.turnT = t + 1 + 1.5 * math.random()
	elseif id == "fswan" and t > o.turnT and time > 3.4 then
		if X.last == "fback" then o.turnT, X.last = t + 2.5, ""
		else X.last = "fback"; act("fback", 0.16); sound("whoosh", 0.25, at) end
	elseif id == "fback" and age > Anim.body.c.s - 0.2 then act("fsky", 0.25)
	elseif id == "fsky" and (age > 1.9 or time < 1.9) then act("fface", 0.18) end
end
X.turns = function()
	local o, b = X.o, Anim.body
	if not o or not b then return false end
	local t = now()
	if not o.askT or t - o.askSeen > 0.3 then o.askT = t end
	o.askSeen = t
	local id = b.c.id
	if t - o.askT > (spins(id) and 0.9 or 0.25) then return false end
	return not (id == "fdive" or (id == "fswan" or id == "fsky") and t - b.t0 >= (b.mixed or 0))
end
X.back = function(id, age) return id == "fsky" or id == "fback" and age > 0.45 or id == "fface" and age < 0.35 end
local OWN = { sfly1 = { math.rad(-5.1), math.rad(-11.5) }, sfly2 = { math.rad(12.1), math.rad(9) } }
X.takes = function()
	X.airT, X.no, X.after = nil, nil, nil
	local id = X.o and Anim.body and Anim.body.c.id
	if not id then return nil end
	local lies = (id == "fswan" or id == "fsky") and now() - Anim.body.t0 >= (Anim.body.mixed or 0)
	if id == "fdive" then X.off("the flight"); return nil, 0, true end
	local back = X.back(id, bodyAge())
	X.off("the flight")
	local move = back and "sfly2" or "sfly1"
	if not Anim.of(move).ready then return nil, 0, true end
	return move, OWN[move][call("PED::IS_PED_MALE", "h->b", me()) == true and 1 or 2], true, lies
end
return X
end
end)(),
lens = (function()
return function(E)
local now, Cam, call, L, clamp, log, smooth, len, ease, scale, minus = E.now, E.Cam, E.call, E.L, E.clamp, E.log, E.smooth, E.len, E.ease, E.scale, E.minus
local dot, mix, plus, along, CFG, Hit, unit = E.dot, E.mix, E.plus, E.along, E.CFG, E.Hit, E.unit

local function camOut(cam)
	local t = now()
	if not Cam.out then
		Cam.out = t
		call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 200, true, false, 0)
	end
	call("CAMERA::SET_CAM_COORD", "i32,v3,b->", Cam.id, cam.p[1], cam.p[2], cam.p[3], false)
	call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", Cam.id, cam.rot[1], cam.rot[2], cam.rot[3], 2, false)
	call("CAMERA::SET_CAM_FOV", "i32,f32->", Cam.id, cam.fov)
	return t - Cam.out > 0.3
end
local function camOff()
	if Cam.id then
		if not Cam.out then call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0) end
		Cam.out = nil
		call("CAMERA::DESTROY_CAM", "i32,b->", Cam.id, false)
	end
	Cam.id, Cam.w, Cam.rel, Cam.was, Cam.gap, Cam.fast, Cam.p, Cam.jolt = nil, 0, nil, nil, nil, 0, nil, 0
	Cam.f = nil
	Cam.dip, Cam.dipv, Cam.kick, Cam.close, Cam.want, Cam.slip, Cam.aim, Cam.aimed = 0, 0, 0, 0, 0, nil, 0, nil
	Cam.ride, Cam.off, Cam.across, Cam.scene = nil, nil, 0, 0
	if L.haul then L.haul.tilt, L.haul.low_, L.haul.back_ = nil, nil, nil end
	L.views.off()
	Cam.eyes = nil
	if L.fights then L.fights.unseen() end
	if L.sprint then L.sprint.unseen() end
	Cam.big, Cam.pace, Cam.opens = 0, 0, 0
end
local function seenBy(pitch, yaw)
	local f, r = { -math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch) }, { math.cos(yaw), math.sin(yaw), 0 }
	return { rot = { pitch, 0, yaw }, f = f, r = r, u = E.cross(r, f) }
end
local function flightCam(cam, dt)
	local want = L.rights.camera() == "flight" and (Cam.id ~= nil or now() > (Cam.againT or 0))
	Cam.w = clamp(Cam.w + (want and dt / 0.4 or -dt / (L.arms.view and 0.15 or 0.5)), 0, 1)
	if Cam.w <= 0 then if Cam.id and camOut(cam) then camOff() end return cam end
	if Cam.out then Cam.out, Cam.new = nil, true end
	if not Cam.id then
		local id = call("CAMERA::CREATE_CAMERA", "u32,b->i32", 0x19286A9, false)
		if not id or id == 0 or id == -1 then
			Cam.no = (Cam.no or 0) + 1
			Cam.w, Cam.againT = 0, now() + (Cam.no < 4 and 5 or 60)
			if Cam.no < 5 then log("no flight camera: " .. tostring(id) .. ", try " .. Cam.no) end
			return cam
		end
		Cam.no = 0
		Cam.id, Cam.new, Cam.fast, Cam.open = id, true, 0, nil
	end
	local k, t = smooth(Cam.w), now()
	local s = L.on and len(L.v) or 0
	Cam.pace = (Cam.pace or 0) + (clamp((s - 14) / 125, 0, 1.45) - (Cam.pace or 0)) * ease(5, dt)
	Cam.fast = Cam.fast + (Cam.pace - Cam.fast) * ease(L.hero and 4 or 3, dt)
		if L.on then
		Cam.slip = scale(Cam.slip or { 0, 0, 0 }, math.exp(-6 * dt))
		local hub = minus(L.p, Cam.slip)
		local o = minus(cam.p, Cam.was or hub)
		local q = { clamp(dot(o, cam.f), -5.5, -1.2), clamp(dot(o, cam.r), -1.5, 1.5), clamp(dot(o, cam.u), -1, 2) }
		Cam.rel = Cam.rel and mix(Cam.rel, q, ease(9, dt)) or q
		Cam.was = plus(L.p, L.shift or { 0, 0, 0 })
		Cam.gap = minus(along(along(along(hub, cam.f, Cam.rel[1]), cam.r, Cam.rel[2]), cam.u, Cam.rel[3]), cam.p)
	else
		Cam.rel, Cam.was, Cam.slip = nil, nil, nil
		Cam.gap = scale(Cam.gap or { 0, 0, 0 }, math.exp(-7 * dt))
	end
	local view = L.views.tick(dt)
	if Cam.rel then Cam.off = { -view.back - Cam.rel[1], view.side - Cam.rel[2], view.up - Cam.rel[3] }
	else Cam.off = scale(Cam.off or { 0, 0, 0 }, math.exp(-7 * dt)) end
	Cam.close = (Cam.close or 0) + ((Cam.want or 0) - (Cam.close or 0)) * ease((Cam.want or 0) > 0 and 3 or 4, dt)
	Cam.want = 0
	Cam.across = (Cam.across or 0) + ((Cam.scene or 0) - (Cam.across or 0)) * ease(2.6, dt)
	Cam.scene = 0
	Cam.aim = (Cam.aim or 0) + ((Cam.aimed and L.on and 1 or 0) - (Cam.aim or 0)) * ease(Cam.aimed and 9 or 5, dt)
	Cam.aimed = nil
	Cam.big = (Cam.big or 0) + (L.haul.far() - (Cam.big or 0)) * ease(3, dt)
	if Cam.new and L.from and now() - L.t0 < 0.1 then Cam.ride = minus(cam.p, L.from) end
	L.from = nil
	if k >= 1 or not L.on then Cam.ride = nil end
	local stands = Cam.ride and mix(plus(L.p, Cam.ride), cam.p, k) or cam.p
	local p = along(along(along(along(stands, Cam.gap, k), cam.f, (Cam.off[1] + 0.7 * Cam.close - Cam.big - 0.35 * Cam.aim) * k), cam.u, (Cam.off[3] - 0.12 * Cam.close) * k), cam.r, (Cam.off[2] + 0.45 * Cam.across) * k)
	if Cam.eye and Cam.aim > 0.001 then
		local d = minus(plus(L.p, Cam.eye), p)
		local far = clamp(dot(d, cam.f) / 2.6, 1, 2)
		local x, y = clamp(dot(d, cam.r) + (CFG.laser.eye_side + 0.3 * Cam.across) * far, 0, 1.6), clamp(dot(d, cam.u) + CFG.laser.eye_low * far, 0, 1.6)
		Cam.sx = Cam.aim < 0.05 and x or (Cam.sx or x) + (x - (Cam.sx or x)) * ease(7, dt)
		Cam.sy = Cam.aim < 0.05 and y or (Cam.sy or y) + (y - (Cam.sy or y)) * ease(7, dt)
		p = along(along(p, cam.r, Cam.sx * Cam.aim * k), cam.u, Cam.sy * Cam.aim * k)
	end
	if L.on and L.run and (L.sprint.w or 0) >= 1 then Cam.open = 1
	elseif L.on then
		local from = { L.p[1], L.p[2], L.p[3] + 0.6 }
		local d = minus(p, from)
		local far = len(d)
		if far > 0.5 then
			local q, _, e, thing = Hit.ray(from, along(p, d, 0.25 / far))
			local open = q and e < far + 0.25 and math.max(0.3, e - 0.25) / far or 1
			if thing and open < 1 then open = math.max(open, math.min(1.3 / far, 1)) end
			Cam.open = Cam.open or 1
			Cam.open = open < Cam.open and not thing and open or Cam.open + (open - Cam.open) * ease(open < Cam.open and 7 or 5, dt)
			p = along(from, d, Cam.open)
		end
	else Cam.open = nil end
	Cam.jolt = (Cam.jolt or 0) * math.exp(-6 * dt)
	Cam.dip = clamp((Cam.dip or 0) + (Cam.dipv or 0) * dt, -0.5, 0.3)
	Cam.dipv = (Cam.dipv or 0) - (Cam.dip * 190 + (Cam.dipv or 0) * 13) * dt
	Cam.opens = (Cam.opens or 0) + (math.min(Cam.kick or 0, 0) - (Cam.opens or 0)) * ease(5, dt)
	Cam.kick = (Cam.kick or 0) * math.exp(-5 * dt)
	local kick = math.max(Cam.kick, 0) + Cam.opens
	p[3] = p[3] + Cam.dip * k
	local way = unit(L.v, L.f)
	Cam.lag = mix(Cam.lag or { 0, 0, 0 }, L.on and scale(way, -view.lag * dot(L.felt or { 0, 0, 0 }, way)) or { 0, 0, 0 }, ease(5, dt))
	if len(Cam.lag) > 0.35 then Cam.lag = scale(unit(Cam.lag), 0.35) end
	p = along(p, Cam.lag, k)
	local above = p
	p = L.haul.eye(p, cam, dt)
	local tremble = Cam.jolt * 0.018 + view.shake * (L.views.air + 0.6 * L.views.low) * 0.0035 * (1 - 0.5 * math.min(Cam.hum or 0, 1))
	local hum = (Cam.hum or 0) * k
	p = along(along(p, cam.r, 0.022 * hum * math.sin(t * 47)), cam.u, 0.03 * hum * math.sin(t * 61 + 1))
	local fov = cam.fov + (view.wide - kick - 4 * Cam.close - CFG.cam_zoom * Cam.aim) * k
	local seen, up = cam, L.haul.turns(above, p, cam, dt)
	if up then seen = seenBy(up, cam.rot[3]) end
	if L.fight or L.pin.o or (L.fights.w or 0) > 0 then
		local place, turn, wide = L.fights.view(cam, p, seen.rot, fov, dt)
		if place then
			p, fov, seen = place, wide, seenBy(turn[1], turn[3])
			seen.rot = turn
		end
		L.fights.eye = seen
	end
	if L.run or (L.sprint.w or 0) > 0 then
		local place, turn, wide = L.sprint.view(cam, p, seen.rot, fov, dt)
		if place then
			p, fov, seen = place, wide, seenBy(turn[1], turn[3])
			seen.rot = turn
		end
		L.sprint.eye = seen
	end
	if L.views.first then
		local pitch, yaw = seen.rot[1], seen.rot[3]
		if not L.run and (L.sprint.w or 0) <= 0 then pitch, yaw = L.views.foe(cam.rot, dt) end
		seen = seenBy(pitch, yaw)
		if L.fights.eye then L.fights.eye = seen end
		local at = L.views.place(seen)
		if at then
			if Cam.new and L.on and now() - L.t0 < 0.5 then Cam.eyes = true elseif k >= 1 or not L.on then Cam.eyes = nil end
			local k = Cam.eyes and 1 or k
			p = mix(cam.p, plus(at, { 0, 0, 0.4 * Cam.dip }), k)
			fov = cam.fov + (L.views.wide() + view.wide - 0.6 * kick - CFG.cam_zoom * Cam.aim - cam.fov) * k
		end
	end
	local rot = seen.rot
	call("CAMERA::SET_CAM_COORD", "i32,v3,b->", Cam.id, p[1], p[2], p[3], false)
	call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", Cam.id, rot[1] + tremble * math.sin(t * 71), rot[2] + tremble * 0.6 * math.sin(t * 59 + 1) + 0.0045 * hum * math.sin(t * 43), rot[3] + tremble * math.sin(t * 83 + 2), 2, false)
	call("CAMERA::SET_CAM_FOV", "i32,f32->", Cam.id, fov)
	Cam.p, Cam.f = p, seen.f
	if Cam.new then
		Cam.new = nil
		call("CAMERA::SET_CAM_ACTIVE", "i32,b->", Cam.id, true)
		call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
	end
	return { p = p, f = seen.f, r = seen.r, u = seen.u, rot = seen.rot, fov = fov }
end

E.camOff, E.flightCam = camOff, flightCam
end
end)(),
anim = (function()
return function(E)
local Anim, CLIPS, call, me, now, log, Pad, L, clamp, along, scale = E.Anim, E.CLIPS, E.call, E.me, E.now, E.log, E.Pad, E.L, E.clamp, E.along, E.scale
local note = E.note

Anim.real = function(id)
	if CLIPS[id] then return id end
	return string.sub(id, 1, -2) .. "1"
end
Anim.of = function(id)
	id = Anim.real(id)
	local e, f = Anim.eyed and CLIPS[id .. "_e" .. (Anim.woman and "_f" or "")], Anim.woman and CLIPS[id .. "_f"]
	local c = e and e.ready and e or f and (f.ready or not CLIPS[id].ready) and f or CLIPS[id]
	return Anim.body and Anim.body.c.id == id and Anim.mix.same(Anim.body, c) or c
end
Anim.who = function()
	local man = call("PED::IS_PED_MALE", "h->b", me())
	if man == nil or Anim.met and Anim.woman == (man == false) then return end
	for _, c in pairs(CLIPS) do c.ready, c.tries = false, 0 end
	if Anim.met then Anim.hold = now() + 1 end
	Anim.woman, Anim.met, Anim.all, Anim.t, Anim.t0, Anim.told = man == false, true, nil, -9, nil, nil
	log("the powers move like a " .. (Anim.woman and "woman" or "man") .. ", model " .. tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", me())))
end
Anim.pick = function(...)
	local all = { ... }
	local n, key = #all, all[1]
	local i = math.random(1, n)
	if i == Anim.last[key] then i = i % n + 1 end
	Anim.last[key] = i
	return all[i]
end

Anim.ASK, Anim.SPARE = 40, 12
Anim.took = 0
local function long(b, o) return buffer.readu32(b, o) + buffer.readu32(b, o + 4) * 4294967296 end
local peek = nil
Anim.room = function()
	local function at(a, size)
		local t = Pad.real()
		local b = vise.memory.read(a, size)
		Anim.took = math.max(Anim.took, Pad.real() - t)
		return b
	end
	peek = peek or { step = 0, free = 0 }
	local ok, n = pcall(function()
		local o = peek
		o.step = o.step + 1
		if o.step == 1 then
			local base = tonumber(call("VISE::_GAME_IMAGE_BASE", "->u64"))
			o.p = base and base > 0 and at(base + 0x7BC7FC0, 8)
			if not o.p then return false end
			return nil
		elseif o.step == 2 then
			local b = at(long(o.p, 0), 0x28)
			if not b or buffer.readu32(b, 0x18) ~= 400 then return false end
			o.list = long(b, 0x20)
			return nil
		end
		local b = at(o.list + (o.step - 3) * 2400, 2400)
		if not b then return false end
		for k = 0, 99 do if buffer.readu32(b, k * 24) == 0xFFFFFFFF and buffer.readu32(b, k * 24 + 4) == 0xFFFFFFFF then o.free = o.free + 1 end end
		if o.step < 6 then return nil end
		return o.free
	end)
	if ok and n == nil then return nil end
	peek = nil
	return ok and n or false
end
Anim.round = function()
	if not Anim.row then Anim.row, Anim.rowI = {}, 0; for _, c in pairs(CLIPS) do Anim.row[#Anim.row + 1] = c end end
	Anim.rowI = Anim.rowI % #Anim.row + 1
	local c = Anim.row[Anim.rowI]
	if c.ready and call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", c.dict) ~= true then c.ready, Anim.all = false, nil end
end
local function loadClips()
	local t = now()
	Anim.round()
	if t - Anim.t < (Anim.all and 5 or Anim.told and 1 or 0.1) then return end
	if not Anim.all and Anim.free == nil and t >= (Anim.freeT or 0) then
		local n = Anim.room()
		if n == nil then return end
		Anim.free = n
	end
	if not L.on then Anim.who() end
	Anim.t, Anim.t0 = t, Anim.t0 or t
	if Anim.all then return end
	if not Anim.known then
		local ok, list = pcall(vise.anim.list_custom)
		for _, a in ipairs(ok and type(list) == "table" and list or {}) do
			if type(a.name) == "string" and string.sub(a.name, 1, 4) == "cpw_" then Anim.known = (Anim.known or 0) + 1 end
		end
		if Anim.known then log("vise-vfs knows " .. Anim.known .. " clips") end
	end
	local room = Anim.free or nil
	if not Anim.all and not Anim.roomT then Anim.roomT, Anim.twins = t, room ~= nil; log(room and room .. " of 400 places for files are free" or "the places for files cannot be read: the clips for the burning eyes stay away") end
	local n, all, left = 0, 0, room and math.min(Anim.ASK, room - Anim.SPARE) or Anim.twins and 0 or Anim.ASK
	if t < (Anim.hold or -9) then left = 0 end
	local looks, used = 40, 0
	for turn = 1, Anim.twins and 2 or 1 do
		for _, c in pairs(CLIPS) do if c.eyed == (turn == 2) and (c.woman == Anim.woman or c.people) then
			all = all + 1
			local seen = c.ready
			if not seen and looks > 0 and ((c.tries or 0) < 100 or t % 10 < 1) then looks, seen = looks - 1, true; c.ready = call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", c.dict) == true end
			if c.ready then n, c.tries = n + 1, 0
			elseif seen and left > 0 and (c.tries or 0) < 100 and (
				Anim.known or call("STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", c.dict) == true) then used = used + ((c.tries or 0) == 0 and 1 or 0); left, c.tries = left - 1, (c.tries or 0) + 1; call("STREAMING::REQUEST_ANIM_DICT", "u32->", c.dict) end
		end end
	end
	if Anim.free then Anim.free = Anim.free - used end
	if Anim.free == false or Anim.free and Anim.free <= Anim.SPARE then Anim.free, Anim.freeT = nil, t + 0.3 end
	Anim.ready = n
	if n == all and Anim.full ~= Anim.woman then Anim.full = Anim.woman; log("all " .. n .. (Anim.woman and " clips of the woman" or " clips of the man") .. " are loaded, " .. tostring(room) .. " places are free") end
	if n < all and not Anim.told and t - Anim.t0 > 20 then
		Anim.told = true
		log("only " .. n .. " of " .. all .. " clips, " .. tostring(room) .. " places for files are free: is plugins/vise-vfs.asi there, and was the game started after mods/stream/addon was filled?")
	end
	Anim.all = n == all
	if Anim.all then Anim.free = nil end
end

Anim.step = function(gain)
	local b = Anim.body
	local go = b and b.c.go
	if not go then return { 0, 0, 0 } end
	local n = #go / 2
	local k = clamp((now() - b.t) * 30, 0, n - 1.001)
	local i = math.floor(k)
	k, i = k - i, i * 2
	local x, y = go[i + 1] + (go[i + 3] - go[i + 1]) * k, go[i + 2] + (go[i + 4] - go[i + 2]) * k
	local dx, dy = x - (b.x or go[1]), y - (b.y or go[2])
	b.x, b.y = x, y
	return along(scale({ L.f[2], -L.f[1], 0 }, dx), L.f, dy * (gain or 1))
end
Anim.hip = function()
	local b = Anim.body
	local w = b and b.c.hip
	if not w then return 0 end
	local k = clamp((now() - b.t) * 5, 0, #w - 1.001)
	if b.c.loop then k = 0 end
	local i = math.floor(k)
	return (w[i + 1] + ((w[i + 2] or w[i + 1]) - w[i + 1]) * (k - i))
end
local function rawPlay(c, blend, phase, who, upper)
	local b = buffer.create(0x98)
	buffer.writeu32(b, 0x08, c.dict)
	buffer.writeu32(b, 0x0C, c.clip)
	buffer.writef32(b, 0x10, phase or 0)
	local rate = who and 1 or Anim.rate or 1
	buffer.writef32(b, 0x14, rate)
	buffer.writef32(b, 0x18, 1)
	buffer.writef32(b, 0x20, blend / rate)
	buffer.writef32(b, 0x24, 0.3 / math.max(rate, 0.5))
	buffer.writei32(b, 0x28, -1)
	-- Use the secondary task and the strict upper-body mask on foot.
 local armsOnly=upper and who==me() and L.footCast and not L.on
 local flags=armsOnly and 0x200030 or upper and 48 or 0
 buffer.writeu32(b, 0x38, (c.loop and 1 or 2) + flags)
 -- 0x48 bit 0 disables leg IK. Never set it on an on-foot arm layer.
 buffer.writeu32(b, 0x48, (armsOnly or c.on and not Anim.plain) and 0 or 1)
	buffer.writef32(b, 0x50, -1)
	call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,sbuf->", who or me(), b)
end
local function act(id, blend, phase, again, due)
	if L.arms and L.arms.keeps() then return end
	local now_ = Anim.body
	if now_ and now_.c.id == id and not again then return end
	local c = Anim.of(id)
	if not c.ready then return end
	if due and c.meet then
		c, blend, phase = Anim.mix.meet(now_, c, blend, due)
		phase = phase / c.s
	else c, blend = Anim.mix.pick(now_, c, blend, phase) end
	rawPlay(c, blend, phase)
	local from = Anim.mix.begun(now_)
	Anim.body = { c = c, t = now() - (phase or 0) * c.s, t0 = now(), seen = now() + 0.35, from = from, mixed = blend }
	if c.go and phase and phase > 0 then Anim.step(0) end
end
local function bodyAge() return Anim.body and now() - Anim.body.t or 99 end
local function bodyIs(id) return Anim.body ~= nil and Anim.body.c.id == id end
local function bodyBusy(id, early) return bodyIs(id) and bodyAge() < Anim.body.c.s - (early or 0) end
Anim.leads = function(early)
	local b = Anim.body
	return b ~= nil and b.c.to ~= nil and bodyAge() < b.c.s - (early or 0.25)
end
local function bodyStop(blend)
	if not Anim.body then return end
	pcall(vise.anim.stop, me(), Anim.body.c.dict, Anim.body.c.clip, blend)
	Anim.body = nil
	Anim.home = now() + blend + 0.03
end
local function bodyKeep()
	local a = Anim.body
	if not a or now() < a.seen then return end
	a.seen = now() + 0.25
	if call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", me(), a.c.dict, a.c.clip, 3) == true then
		if not a.c.fine then a.c.fine = true; note("clip " .. a.c.name .. " plays") end
		return
	end
	note("clip " .. a.c.id .. " was pushed out")
	Anim.outs = (Anim.outs or 0) + 1
	local age = bodyAge()
	act(a.c.id, 0.15, a.c.loop and age / a.c.s % 1 or clamp(age / a.c.s, 0, 0.99), true)
end
Anim.sync = function(id)
	local b = Anim.body
	if b and b.c.id ~= id and (string.sub(b.c.id, 2) == string.sub(id, 2) or string.sub(b.c.id, 1, 5) == string.sub(id, 1, 5) and string.sub(id, 2, 5) == "look") then return b.c.loop and bodyAge() / b.c.s % 1 or clamp(bodyAge() / b.c.s, 0, 0.98) end
	return nil
end

E.loadClips, E.rawPlay, E.act, E.bodyAge, E.bodyIs, E.bodyBusy, E.bodyStop = loadClips, rawPlay, act, bodyAge, bodyIs, bodyBusy, bodyStop
E.bodyKeep = bodyKeep
end
end)(),
trail = (function()
return function(E)
local L, CFG = E.L, E.CFG
local now, smooth, len, unit, scale, along, minus, mix, dot, cross = E.now, E.smooth, E.len, E.unit, E.scale, E.along, E.minus, E.mix, E.dot, E.cross
local C = CFG.run
local X = { tick = 1, nextT = 0 }
local BONES = {
	neck = "SKEL_Neck0", ls = "SKEL_L_UpperArm", rs = "SKEL_R_UpperArm", le = "SKEL_L_Forearm", re = "SKEL_R_Forearm", lh = "SKEL_L_Hand", rh = "SKEL_R_Hand", sp = "SKEL_Spine3", pe = "SKEL_Pelvis",
	lt = "SKEL_L_Thigh", rt = "SKEL_R_Thigh", lk = "SKEL_L_Calf", rk = "SKEL_R_Calf", lf = "SKEL_L_Foot", rf = "SKEL_R_Foot",
}
local CHAINS = { { "lh", "le", "ls" }, { "rh", "re", "rs" }, { "ls", "sp", "pe" }, { "rs", "sp", "pe" }, { "pe", "lt", "lk" }, { "pe", "rt", "rk" }, { "lk", "lf" }, { "rk", "rf" }, { "re", "rt" }, { "le", "lt" }, { "ls", "neck", "rs" } }
local SOURCES = { "lh", "rh", "le", "re", "ls", "rs", "lt", "rt", "lk", "rk", "lf", "rf", "sp" }
local HAZE = { { "sp", 0.75 }, { "pe", 0.7 }, { "lk", 0.45 }, { "rk", 0.45 } }
local THREADS = { "ls", "rs", "sp", "lh", "rh", "lk", "rk", "lt", "rt", "le", "re", "pe" }
local LIGHTS = { { "sp", 0.62 }, { "pe", 0.55 }, { "lk", 0.34 }, { "rk", 0.34 } }
local BENDS, LIFE = { { 1.1, 0.12 }, { 0.42, 0.085 }, { 0.17, 0.045 } }, 0.7
local YELLOW, WHITE, BLUE = { { 255, 140, 34 }, { 255, 236, 176 } }, { { 236, 216, 222 }, { 255, 255, 255 } }, { { 40, 110, 255 }, { 208, 230, 255 } }

local function rnd(i, k)
	local x = math.sin(i * 127.1 + k * 311.7) * 43758.5453
	return (x - math.floor(x)) * 2 - 1
end
X.colour = function(v)
	local k = smooth((v - C.yellow) / (C.blue - C.yellow))
	local a, b, u = YELLOW, WHITE, k * 2
	if k >= 0.5 then a, b, u = WHITE, BLUE, k * 2 - 1 end
	return mix(a[1], b[1], u), mix(a[2], b[2], u)
end
local function line(pts, wide, strong, glow, core, every)
	for which = every == 0 and 2 or 1, 2 do
		local c, by, i = which == 1 and glow or core, which == 1 and (every or 2) or 1, 1
		while i < #pts do
			local a, b = pts[i], pts[math.min(i + by, #pts)]
			local f, m = (a[5] + b[5]) / 2 * strong, (a[4] + b[4]) / 2
			local w = (which == 1 and 0.17 or 0.017) * wide * (0.45 + 0.55 * f) * m
			local e = which == 1 and 0.25 or 0
			local x, y = (b[1] - a[1]) * e, (b[2] - a[2]) * e
			L.eyes.strip(which == 1 and "veil" or "bar", a[1] - x, a[2] - y, b[1] + x, b[2] + y, math.max(w, 0.0022), (which == 1 and 0.42 or 1) * f, c[2], c[3], c[1])
			i = i + by
		end
	end
end
local function jag(n, seed, amp)
	local d, step, i = {}, n, 0
	for k = 0, n do d[k] = 0 end
	while step > 1 do
		local h = step / 2
		for a = 0, n - 1, step do i = i + 1; d[a + h] = (d[a] + d[a + step]) / 2 + amp * rnd(seed + i, step) end
		amp, step = amp * 0.58, h
	end
	return d
end
local function bolt(cam, a, b, seed, amp, wide, strong, glow, core, n, last, fork, lift)
	local d = minus(b, a)
	local l = len(d)
	if l < 0.01 or strong < 0.02 then return end
	local s = unit(cross(d, cam.f), cam.r)
	local u = unit(cross(s, d), cam.u)
	local x, y, P, pts = jag(n, seed, amp * l), jag(n, seed + 77, amp * l), {}, {}
	for i = 0, n do
		local t = i / n
		local p = along(along(along(a, d, t), s, x[i] + lift * math.sin(math.pi * t)), u, y[i])
		local px, py, z, m = L.eyes.at(cam, p)
		if not px or z < 0.3 then break end
		P[i + 1], pts[i + 1] = p, { px, py, z, m, 1 + (last - 1) * t }
	end
	if #pts < 2 then return end
	line(pts, wide, strong, glow, core)
	for k = 0, fork - 1 do
		local i = math.min(2 + math.floor((rnd(seed + k, 3) + 1) / 2 * (n - 2)), #P)
		local e = along(along(scale(d, 0.32), s, l * 0.3 * rnd(seed + k, 4)), u, l * 0.3 * rnd(seed + k, 5))
		bolt(cam, P[i], along(P[i], e, 1), seed + 13 * k + 5, amp * 1.1, wide * 0.6, strong * 0.75, glow, core, 4, 0, 0, 0)
	end
end
local function spot(cam, p, w, h, a, c)
	local x, y, z, m = L.eyes.at(cam, p)
	if x and z > 0.3 then L.eyes.spot("soft", x, y, w * m, h * m, a, c[2], c[3], c[1]) end
end
local memo, kept = {}, 0
local function corner(i, k)
	local m = memo[k]
	if not m then m = {}; memo[k] = m end
	local r = m[i]
	if not r then r = rnd(i, k); m[i] = r; kept = kept + 1 end
	return r
end
local function bend(s, k)
	local r = 0
	for _, b in ipairs(BENDS) do
		local i = math.floor(s / b[1])
		local u = s / b[1] - i
		r = r + b[2] * (corner(i, k + b[1]) * (1 - u) + corner(i + 1, k + b[1]) * u)
	end
	return r
end
local function trail(cam, o, B, body, r, F, glow, core)
	local function bright(age, v) return smooth((v - 16) / 24) * (1 - smooth(age / LIFE)) * C.bolt end
	local q, old, was = o.at(1.7)
	if q then
		local back, k = minus(q, o.p), bright(old, was)
		for _, h in ipairs(LIGHTS) do
			local x, y, _, m = L.eyes.at(cam, along(B[h[1]], back, 0.06))
			local x1, y1, z1, m1 = L.eyes.at(cam, along(B[h[1]], back, 1))
			if x and x1 and z1 > 0.3 then L.eyes.strip("veil", x, y, x1, y1, h[2] * (m + m1) / 2, (0.15 + 0.08 * F) * k, glow[2], glow[3], glow[1]) end
		end
	end
	if kept > 6000 then memo, kept = {}, 0 end
	local row, l_ = {}, 0
	while l_ < 14 and #row < 18 do
		local p, age, v = o.at(l_)
		if not p then break end
		row[#row + 1] = { p = p, l = l_, s = o.way - l_, g = smooth(l_ / 0.5), far = math.max(1 - l_ / 0.6, 0), k = (0.55 + 0.45 * smooth(l_ / 0.3)) * bright(age, v) * (1 - smooth(l_ / 14)) }
		l_ = l_ + 0.13 + 0.1 * l_
	end
	for j = 1, math.min(math.floor(C.dense * (7 + 3 * F) + 0.5), #THREADS) do
		local b = B[THREADS[j]]
		local d = minus(b, o.p)
		local side, high, ahead = dot(d, r), dot(d, o.n), dot(d, o.dir)
		local off, flick = dot(minus(b, body), r), 0.6 + 0.4 * math.abs(rnd(math.floor(X.tick / 2), j + 40))
		local pts = {}
		for i, w in ipairs(row) do
			local a, h = side + off * 0.22 * w.l + bend(w.s, j * 7) * w.g, high * (1 - 0.02 * w.l) + bend(w.s, j * 7 + 3) * w.g
			local x, y, z, m = L.eyes.at(cam, along(along(along(w.p, r, a), o.n, h), o.dir, ahead * w.far))
			if not x or z < 0.3 then break end
			pts[i] = { x, y, z, m, w.k * smooth((z - 0.3) / 0.9) }
		end
		if #pts > 2 then line(pts, j < 4 and 1 or 0.7, (j < 4 and 0.95 or 0.7) * flick, glow, core, j < 4 and 1 or 0) end
	end
end
X.draw = function(cam, dt, o)
	local v, t = o.v, now()
	local K = smooth((v - 16) / 24) * C.bolt
	if (K < 0.02 and not o.at(0.5)) or not L.eyes.lens then return end
	L.eyes.lens(cam, dt)
	L.eyes.count = 0
	if t >= X.nextT then X.tick, X.nextT = X.tick % 9973 + 1, t + 0.04 + 0.03 * math.random() end
	local hip, B = L.bone("SKEL_Pelvis"), {}
	if not hip then return end
	local at = along(L.shift and along(o.p, L.shift, 1) or o.p, o.n, -0.05)
	for k, name in pairs(BONES) do
		local b = L.bone(name)
		if not b or len(minus(b, hip)) > 1.6 then return end
		B[k] = along(at, minus(b, hip), 1)
	end
	local F, body = smooth((v - 40) / 60), mix(B.pe, B.neck, 0.5)
	local glow, core = X.colour(v)
	local function high(p) return dot(minus(p, o.p), o.n) end
	local low, foot = -0.98, high(B.lf) < high(B.rf) and B.lf or B.rf
	local r = unit(cross(o.dir, o.n), cam.r)
	trail(cam, o, B, body, r, F, glow, core)
	if K < 0.02 then return end
	spot(cam, body, 2, 2.6, (0.16 + 0.12 * F) * K, glow)
	for _, h in ipairs(HAZE) do spot(cam, along(B[h[1]], o.dir, -0.35), h[2], h[2] * 1.2, 0.2 * K, glow) end
	for age = 1, 0, -1 do
		local s0, f = (X.tick - age) * 101, K * (age == 0 and 1 or 0.32)
		for n = 0, 1 + math.floor(1.6 * F) - age do
			local c = CHAINS[1 + math.floor((rnd(s0 + n, 1) + 1) / 2 * (#CHAINS - 0.01))]
			for i = 1, #c - 1 do bolt(cam, B[c[i]], B[c[i + 1]], s0 + 9 * n + i, 0.16, 0.6, f, glow, core, 4, 1, 0, 0.05 * rnd(s0 + n, 1 + i)) end
		end
		local first = math.floor((rnd(X.tick - age, 21) + 1) * 50)
		for n = 1, math.floor(C.dense * (4 + 2.5 * F) + 0.5) - 3 * age do
			local a = B[SOURCES[(first + n * 5) % #SOURCES + 1]]
			local out = minus(a, body)
			out = unit(along(out, o.dir, -dot(out, o.dir)), r)
			local d = along(along(along(scale(out, 0.75 + 0.3 * rnd(s0 + n, 7)), r, 0.45 * rnd(s0 + n, 8)), o.dir, -0.75), o.n, 0.4 * rnd(s0 + n, 9))
			local b = along(a, d, 0.28 + 0.3 * F + 0.5 * math.max(rnd(s0 + n, 6), 0) ^ 2)
			if not o.air and high(b) < low then b = along(b, o.n, low - high(b)) end
			bolt(cam, a, b, s0 + 31 * n, 0.15, 0.85, f, glow, core, 8, 0.15, n % 2 == 0 and age == 0 and 1 or 0, 0)
		end
		if not o.air then
			for n = 0, math.floor(2.5 * F) do
				local w, far = rnd(s0 + n, 12) * math.pi, 0.35 + 0.35 * F
				local b = along(along(along(foot, r, math.cos(w) * far), o.dir, math.sin(w) * far * 0.7), o.n, low - high(foot))
				bolt(cam, foot, b, s0 + 57 * n + 3, 0.16, 0.8, f, glow, core, 8, 0.4, 1 - age, 0)
			end
		end
	end
	local hit = math.exp(-14 * math.max(t - (o.step or 0), 0))
	if not o.air then
		local g = along(foot, o.n, low - high(foot))
		spot(cam, g, 1.1 + 0.7 * F, 0.36, (0.3 + 0.4 * hit) * K, glow)
		spot(cam, g, 0.55, 0.18, (0.25 + 0.6 * hit) * K, core)
	end
	local g = along(o.p, o.dir, -0.6)
	E.call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", g[1], g[2], g[3] - 0.2, math.floor(glow[1]), math.floor(glow[2]), math.floor(glow[3]), 6 + 3 * F, (5 + 4 * F) * K * (0.6 + 0.25 * math.random() + 0.3 * hit))
end
return X
end
end)(),
halt = (function()
return function(E)
local CFG, Wall, L, BTN, along, ray, SOLID, len, now, scale, dot = E.CFG, E.Wall, E.L, E.BTN, E.along, E.ray, E.SOLID, E.len, E.now, E.scale, E.dot
local Anim, heroOff, act, clamp, unit, heroOn, slide, Hit, groundUnder = E.Anim, E.heroOff, E.act, E.clamp, E.unit, E.heroOn, E.slide, E.Hit, E.groundUnder
local cross, sound, dust, rumble, shake, smooth, face, wrap, yawOf = E.cross, E.sound, E.dust, E.rumble, E.shake, E.smooth, E.face, E.wrap, E.yawOf
local ease, spring, log, minus, Fx, PI, mix = E.ease, E.spring, E.log, E.minus, E.Fx, E.PI, E.mix

local C = CFG.wall
local PALM = { THERE = 0.40, { 0, 0.72 }, { 0.18, 0.56 }, { 0.38, 0.80 }, OUT = 0.32, LEFT = 1.1 }
Wall.wants = function() return (L.ahead or 0) > 0.3 or BTN.fast.down or BTN.jump.down end
Wall.halts = function(o, v)
	local D = CFG.drive
	local function F(x) return x / D.brake_grow - D.brake / D.brake_grow ^ 2 * math.log(D.brake + D.brake_grow * x) end
	local k = math.max(o.k, o.back or 0, 0.1)
	return math.max(F(v) - F(D.stop), 0) / k + math.min(v, D.stop) / CFG.fly_glide
end
Wall.fate = function(v, into, left, wants, rear, straight)
	if rear and not wants and Wall.halts(rear, v) < left then return "stops" end
	if into <= C.slant and not straight then return 2 * left / v < C.along and "skate" or nil end
	if wants then return "feet" end
	if v < C.palm then return 2 * (left + 0.28 / into) / v < C.ease and "palm" or nil end
	return "flip"
end
Wall.free = function(casting) return not (casting or L.has or L.slam or L.stun or L.sink or L.toss or L.deep.on or BTN.gun or L.arms.view) end
Wall.tall = function(n, q)
	local a = along(q, n, 1)
	a[3] = a[3] + 0.45
	return ray(a, along(a, n, -2.2), SOLID) ~= nil
end
Wall.nears = function(casting, dt)
	local s = len(L.v)
	if s < 7 or not Wall.free(casting) or L.catch or BTN.jump.down or BTN.low.down or now() < Wall.skip then return end
	local dir = scale(L.v, 1 / s)
	if dot(dir, L.f) < 0.5 then return end
	local q, n, d, behind = Wall.see(L.p, dir, s * 0.5 * C.ease + 2)
	if not q or behind then return end
	local into = -dot(dir, n)
	local way = d - 0.72 / into
	if into < 0.6 or math.abs(dot(L.ip, n)) > 0.3 or way > s / CFG.fly_glide or 2 * way / s > C.ease or 2 * way / s < 0.16 or not Wall.wide({ n = n, at = q }) or not Wall.tall(n, q) or not Anim.of("wallpalm").ready then return end
	Wall.palm(n, q, dir, way, s, dt)
end
Wall.palm = function(n, q, dir, way, s, dt)
	local t, h = now(), L.hero
	local time = 2 * way / (s + PALM.LEFT)
	if h then
		if h.rear then L.halt = t end
		L.ip = { 0, 0, 0 }
		heroOff("brake")
	end
	L.about, L.flare, L.ride, L.dir, L.floorZ = nil, nil, nil, nil, nil
	L.state.go("wall", { kind = "palm", t0 = t - (dt or 0), gone = 0, n = n, at = q, from = L.p, dir = dir, way = way, v = s, time = time, s = Wall.other(), power = 0 })
	L.move.lead("halt", scale(dir, s)); L.at, L.nose, L.thrust = nil, 0, nil
	Wall.say("palm, %.0f m before it, at %.0f m/s, in %.2f s", way, s, time)
end
Wall.hover = function(v)
	local t = now()
	L.state.go("hover")
	L.brakeT, L.t0, L.stillT, L.kick, L.kicked = t, t - 1, t, t - 1, true
	L.move.lead("halt", v); L.at, L.thrust = nil, nil
	Wall.skip = t + 0.5
	L.hums()
end
Wall.palms = function(cam, dt)
	local t, o = now(), L.wall
	local age = t - o.t0 - o.time
	if age > -PALM.THERE and not o.shown then
		o.shown = true
		act(Wall.clip("wallpalm"), clamp(-0.5 * age, 0.08, 0.16), clamp((PALM.THERE + age) / Anim.of("wallpalm").s, 0, 1), true)
	end
	local n, ip = o.n, L.ip
	if len(ip) < 0.3 then o.free = true end
	if BTN.fast.hit then o.go = true end
	if BTN.jump.hit or BTN.low.hit or len(ip) > 0.45 and (o.free or not L.halt) and dot(unit(ip), n) > (age < 0 and 0.35 or -0.5) then o.leaves = true end
	if age < 0 then
		local u = 1 + age / o.time
		local way, was = o.time * (o.v * u - 0.5 * (o.v - PALM.LEFT) * u * u), L.p
		if o.leaves and o.v * (1 - u) < 25 then Wall.say("palm: they wanted to go before it was there"); Wall.hover(scale(o.dir, o.v + (PALM.LEFT - o.v) * u)); if o.go then heroOn(cam) end return end
		L.p, o.gone = slide(L.p, scale(o.dir, way - o.gone), true), way
		L.move.lead("halt", scale(o.dir, o.v + (PALM.LEFT - o.v) * u))
		Hit.people(was)
		L.ground = groundUnder(L.p, 140)
		if L.ground < 0.1 then L.p = { L.p[1], L.p[2], L.p[3] + 0.1 - L.ground } end
	else
		if not o.felt then
			o.felt, o.stood = true, L.p
			local hand = along(along(o.at, cross({ 0, 0, 1 }, n), o.s == "" and -0.2 or 0.2), { 0, 0, 1 }, 0.4)
			local k = clamp(o.v / 60, 0.2, 1)
			sound("step", 0.5 + 0.4 * k, hand)
			dust(along(hand, n, 0.1), 0.4 + 0.7 * k)
			rumble(0.1, 0.25 + 0.4 * k)
			shake(0.1 + 0.2 * k)
		end
		local a = math.min(age, PALM[3][1])
		local i = a < PALM[2][1] and 1 or 2
		local p, q = PALM[i], PALM[i + 1]
		local u = (a - p[1]) / (q[1] - p[1])
		local x, v = p[2] + (q[2] - p[2]) * smooth(u), 6 * u * (1 - u) * (q[2] - p[2]) / (q[1] - p[1])
		if i == 1 then x, v = x - PALM.LEFT * q[1] * u * (1 - u) ^ 2, v - PALM.LEFT * (1 - u) * (1 - 3 * u) end
		L.move.lead("halt", scale(n, v)); L.p = along(o.stood, n, x - PALM[1][2])
	end
	face(L.yaw + clamp(wrap(yawOf(unit({ -n[1], -n[2], 0 }, L.f)) - L.yaw) * ease(12, dt), -7 * dt, 7 * dt))
	L.spinT = 0
	local late = smooth((age + 0.22) / 0.2)
	local want = { -0.26 * smooth(len(L.v) / 25) * (1 - late) + 0.1 * late * (1 - smooth((age - 0.05) / 0.25)), 0, 0 }
	L.at = L.at or { L.a[1], L.a[2], L.a[3] }
	for i = 1, 3 do L.at[i] = L.at[i] + clamp(want[i] - L.at[i], -8 * dt, 8 * dt) end
	spring(L.a, L.av, L.at, 320, 1, dt)
	if age > ((o.go or o.leaves) and 0.12 or PALM.OUT) then
		log(string.format("check: wall, palm: the wall was %.2f m from the middle of the body at the touch, %.2f m now", dot(minus(o.stood, o.at), n), dot(minus(L.p, o.at), n)))
		Wall.hover(o.go and { 0, 0, 0 } or scale(n, 1.4))
		if o.go then heroOn(cam) end
	end
end
Wall.flips = function(cam, dt)
	local t, o = now(), L.wall
	local age = t - o.t0
	if BTN.fast.hit then o.go = true end
	local on = smooth((age - 0.16) / 0.07) * math.exp(-2.6 * math.max(age - 0.23, 0))
	L.move.lead("halt", along(scale(o.n, C.flip * (0.75 + 0.45 * math.min(o.power, 1)) * on), { 0, 0, 1 }, 3 * on))
	L.p = slide(L.p, scale(L.v, dt), true)
	if not o.left then
		o.left = true
		Fx.puff("ent_dst_concrete", along(o.at, o.n, 0.1), 0.8, 0.9)
		dust(along(o.at, o.n, 0.3), 1.8)
		sound("takeoff", 0.45, L.p)
		rumble(0.2, 0.4)
		shake(0.35)
	end
	local lean = Wall.lean(o.n)
	L.a = { lean + (-2 * PI - lean) * smooth((age - 0.18) / 0.68), L.a[2] * math.exp(-9 * dt), L.a[3] * math.exp(-9 * dt) }
	L.av = { 0, 0, 0 }
	if age > 0.87 then
		L.a[1] = 0
		log(string.format("check: wall, flip: %.1f m from it after the turn, came with %.0f m/s", dot(minus(L.p, o.at), o.n), o.v))
		Wall.hover(L.v)
		if o.go then heroOn(cam) end
	end
end
Wall.skates = function(cam, dt)
	local t, o = now(), L.wall
	local age, wants, was = t - o.t0, Wall.wants(), L.p
	o.to = unit({ o.to[1], o.to[2], o.to[3] * math.exp(-5 * dt) })
	o.to = unit(along(o.to, o.n, -dot(o.to, o.n)), o.to)
	o.pace = o.pace * math.exp(-(wants and 0.2 or C.rub) * dt)
	local go = along(L.p, o.to, o.began and o.pace * dt or 0)
	o.began = true
	local q, n, _, e = ray(along(go, o.n, 0.3), along(go, o.n, -2.4), SOLID)
	if q and Wall.flat(n) and dot(n, o.n) > 0.6 and not (e and Hit.sort(Hit.whole(e))) then
		o.n, o.at, o.lost = unit(mix(o.n, n, ease(14, dt)), n), q, 0
		local off = dot(minus(go, q), o.n)
		o.first = o.first or off
		o.worst = math.max(o.worst or 0, math.abs(1 - off))
		go = along(go, o.n, (1 - off) * ease(18, dt))
	else o.lost = (o.lost or 0) + dt end
	L.move.lead("halt", scale(o.to, o.pace)); L.p = go
	Hit.people(was)
	face(L.yaw + clamp(wrap(yawOf(unit({ o.to[1], o.to[2], 0 }, L.f)) - L.yaw) * ease(16, dt), -9 * dt, 9 * dt))
	L.spinT = 0
	local want = { 0, o.side * math.acos(clamp(o.n[3], -1, 1)), 0 }
	L.at = L.at or { L.a[1], L.a[2], L.a[3] }
	for i = 1, 3 do L.at[i] = L.at[i] + clamp(want[i] - L.at[i], -9.3 * dt, 9.3 * dt) end
	spring(L.a, L.av, L.at, 620, 1, dt)
	if t > o.dustT and o.lost == 0 then
		o.dustT = t + 0.045
		local foot = along(along(o.at, o.n, 0.02), o.to, -0.3)
		dust(along(foot, o.n, 0.1), 0.5 + 0.012 * o.pace)
		Fx.smear(foot, o.n, o.to, 0.28, clamp(o.pace * 0.09, 0.8, 5), 20, 0.35)
		rumble(0.08, 0.2 + 0.004 * o.pace)
		shake(0.1)
	end
	if t > (o.grindT or 0) then o.grindT = t + 0.4; sound("rubble", clamp(0.3 + o.pace / 200, 0.3, 0.7), o.at) end
	if BTN.fast.hit or BTN.jump.hit then o.go = true end
	local ends = o.lost > 0.05 and "its edge" or ray(L.p, along(L.p, o.to, math.max(1.6, o.pace * 0.32)), SOLID) and "something ahead"
		or age > 0.25 and o.go and "the button" or (BTN.low.hit or o.quit) and "B" or age > 0.3 and len(L.ip) > 0.45 and dot(L.ip, o.n) > 0.45 and "the stick"
		or (age > (wants and C.skate or 1.3) or o.pace < 13) and "enough" or nil
	if not ends then return end
	log(string.format("check: wall, along it %.1f s, %.0f to %.0f m/s, the end: %s, the middle %.2f m from it at the touch, at most %.2f m off its metre", age, o.v, o.pace, ends, o.first or 0, o.worst or 0))
	local corner = ends == "something ahead"
	local on = ends == "the button" or wants and ends ~= "B"
	act((on and "wallkick" or "walloff") .. (o.side > 0 and "2" or ""), 0.14)
	if o.lost == 0 then Fx.puff("ent_dst_concrete", along(o.at, o.n, 0.1), 0.6, 0.9); dust(along(o.at, o.n, 0.3), 1.4) end
	if not on and (corner or o.pace < 45) then
		Wall.hover(along(along(scale(o.to, o.pace * (corner and 0.25 or 0.9)), o.n, corner and 7 or 3.4), { 0, 0, 1 }, corner and 4 or 0.6))
		return
	end
	local off = unit(along(along(corner and scale(o.to, 0.4) or o.to, o.n, corner and 0.7 or ends == "its edge" and 0.02 or 0.35), { 0, 0, 1 }, corner and 0.6 or 0.06))
	local speed = corner and math.min(o.pace, 70) or math.max(o.pace, 40)
	L.state.go("fast", { t0 = t, burst = on and t or t - 2, fresh = on, surge = on, dir = off, speed = speed, flow = not on and speed or nil, gear = 1, turn = 0, moodT = t + 9, clipT = t, nextT = t + 5 })
	L.hero.steer = true
	L.at, L.bursts = nil, (L.bursts or 0) + 1
	if not corner then Wall.skip = t + 0.45 end
	L.hums()
	sound("takeoff", 0.5, L.p)
end
end
end)(),
voice = (function()
return function(E)
local now, log, CFG, len, minus, clamp, call = E.now, E.log, E.CFG, E.len, E.minus, E.clamp, E.call
local V, TAKES = {}, E.takes
local Ear = { p = { 0, 0, 0 }, dir = vise.mod and "@/assets/soft/" or "control_powers/soft/" }
V.Ear = Ear
Ear.hears = function(s) Ear.heard = now() + s end

local ROLE = {
	weight = { crowd = 0.12, under = 1, "landhard", "quake", "launch", "boom", "wreck", "wall", "burst", "hammer" },
	answer = { crowd = 0.4, under = 0.85, "ignite", "cool", "grab", "strain", "groan", "arrive", "letgo", "setdown", "throw", "fling", "serve", "surge", "brake", "clapair", "shove", "rest",
		"body", "crunch", "splash", "plunge", "emerge" },
	small = { crowd = 0.75, under = 0.6, "caught", "step", "touch", "takeoff", "whoosh", "rubble", "pass", "leaves", "onsoft", "onsand", "onwet", "onwood" },
}
local roles = {}
for _, r in pairs(ROLE) do for _, n in ipairs(r) do roles[n] = r end end
local LOUD = { launch = 260, boom = 260, quake = 260, landhard = 200, wreck = 200, hammer = 200, clapair = 160, wall = 150, burst = 140, surge = 120, plunge = 120 }
local LOOPS = { hover = 1, wind = 1, roar = 1, hold = 1, charge = 1, beam = 1, burn = 1, steam = 1, glow = 1, skid = 1, rush = 2, trail = 2, tunnel = 2, spray = 2 }
local AIR = { hover = true, wind = true, roar = true, rush = true, trail = true, tunnel = true, spray = true }
local LENGTH, SEAM = 6, 0.6
local MOST, FULL = 26, 20

local packs, lastPlay, loops, one = {}, {}, {}, {}
local hushT, hushK, room, env = -9, 0, 1, 1
V.loops = loops

local function draw(name, n)
	local pack = packs[name]
	if not pack then pack = {}; packs[name] = pack end
	if #pack == 0 then
		for i = 1, n do pack[i] = i end
		for i = n, 2, -1 do local k = math.random(1, i); pack[i], pack[k] = pack[k], pack[i] end
		if n > 1 and pack[n] == pack.last then pack[1], pack[n] = pack[n], pack[1] end
	end
	pack.last = table.remove(pack)
	return pack.last
end
local function count()
	local n = #one
	for _, o in ipairs(loops) do n = n + (o.id and 1 or 0) + (o.old and 1 or 0) end
	return n
end
local function clear()
	for i = #one, 1, -1 do
		local ok, on = pcall(vise.audio.playing, one[i].id)
		if not ok or not on then table.remove(one, i) end
	end
end
V.took = 0
local function clocked(f, ...)
	local t = now()
	local ok, id = pcall(f, ...)
	V.took = math.max(V.took, now() - t)
	return ok, id
end
local function speed() local v = V.L and V.L.on and V.L.v; return v and len(v) or 0 end
local ON = { sand = "onsand", gravel = "onsand", grass = "onsoft", earth = "onsoft", mud = "onwet", wet = "onwet", wood = "onwood" }
local started, queue, sound = 0, {}, nil
local selfFx = {ignite=true, takeoff=true, brake=true, surge=true, launch=true, strain=true}
local gain = {ignite=1.82,cool=1.6,takeoff=1.95,launch=1.65,brake=1.88,surge=1.78,landhard=1.6,
	body=1.52,burst=1.48,crunch=1.65,groan=1.75,wreck=1.52,strain=1.64,shove=1.4,hammer=1.33,
	beam=1.52,burn=1.42,glow=1.4,wind=1.35,roar=1.32,hover=1.32,charge=1.36,hold=1.38}
local function mixGain(name,raw)
	return clamp(raw*(gain[name] or 1.18),0,3.95)
end
sound = function(name, vol, at, with, wait)
	if CFG.volume <= 0 or V.quiet then return end
	local t, n, role = now(), TAKES[name], roles[name] or ROLE.answer
	vol = vol or 1
	if not n or t - (lastPlay[name] or -9) < 0.045 then return end
	if #one > 12 then clear() end
	if count() >= (role == ROLE.small and FULL or MOST) then
		if role ~= ROLE.weight then return end
		for i, o in ipairs(one) do if o.small then pcall(vise.audio.stop, o.id); table.remove(one, i); break end end
	end
	local L, fast = V.L, speed() > 30
	if selfFx[name] or (name=="cool" and L and at==L.p) then
		at,with=Ear.p,"me"
	elseif not with and L and at == L.p and fast then with = "me" end
	if started >= 2 and wait ~= false and #queue < 8 then
		lastPlay[name] = t
		queue[#queue + 1] = { name = name, vol = vol, at = at, with = with, off = with == "me" and at and minus(at, Ear.p) or nil }
		return nil
	end
	started = started + 1
	lastPlay[name] = t
	at = at or Ear.p
	local far = LOUD[name] or 90
	role.n = (role.n or 0) * math.exp(-(t - (role.t or t)) / 0.3)
	role.t = t
	local k = 1 / (1 + role.crowd * role.n)
	role.n = role.n + vol
	if t - hushT < 0.35 then k = k * (1 - (1 - role.under) * hushK) end
	local near = clamp(1.2 - len(minus(at, Ear.p)) / 60, 0, 1)
	if role == ROLE.weight and vol * near >= 0.55 then hushT, hushK = t, clamp(vol * near, 0, 1) end
	local take = draw(name, n)
	local ok, id = clocked(vise.audio.play_at, Ear.dir .. name .. "_" .. take .. ".wav", at[1], at[2], at[3],
		{ volume = mixGain(name, CFG.volume * math.min(vol, 1.25) * k * (0.88 + 0.2 * math.random()) * CFG.loud[name]), near = far > 150 and 21 or 14, far = far })
	if Ear.heard and t < Ear.heard and (Ear.heardN or 0) < 200 then
		Ear.heardN = (Ear.heardN or 0) + 1
		log(string.format("heard: %s_%d at %.2f, %.0f m off", name, take, vol, len(minus(at, Ear.p))))
	end
	if not ok or not id then return nil end
	one[#one + 1] = { id = id, small = role == ROLE.small, with = with, off = with and minus(at, with == "me" and Ear.p or E.exists(with) and E.coords(with) or at) }
	if (name == "touch" or name == "step" or name == "landhard") and V.ground then
		local kind = V.ground(at)
		local on = kind and ON[kind]
		if on then sound(on, name == "step" and 0.8 * vol or vol, at, with) end
	end
	return id
end
V.sound = sound
V.next = function()
	started = 0
	if #queue == 0 then return end
	local q = queue
	queue = {}
	for _, o in ipairs(q) do
		lastPlay[o.name] = nil
		local f, p = o.off, Ear.p
		sound(o.name, o.vol, f and { p[1] + f[1], p[2] + f[2], p[3] + f[3] } or o.at, o.with)
	end
end

V.loopStart = function(name, vol)
	local o = { name = name, vol = vol, g = 0, live = true, t = -99, n = 0 }
	loops[#loops + 1] = o
	return o
end
V.loopStop = function(o) if o then o.live = false; V.loopStop(o.also) end end
V.loopsOff = function() for _, o in ipairs(loops) do o.live, o.quick = false, true end end
local function silence(o)
	if o.id then pcall(vise.audio.stop, o.id) end
	if o.old then pcall(vise.audio.stop, o.old) end
	o.id, o.old, o.t = nil, nil, -99
end
-- Contextual voice cues. Only one line can be pending or playing.
local Q = { nextT = 0, checkT = 0, gates = {}, used = {}, groups = {}, hits = {}, seen = {}, volume = 2.04 }
-- Chance, delay after the action, then eligible takes. Repetition adds weight.
local rules = {
	rise   = { 0.36, 0.48, "america" },
	burn   = { 0.60, 0.14, "laser" },
	person = { 0.84, 0.58, "calm", "calm", "who" },
	fight  = { 0.32, 0.23, "who", "okay" },
	throw  = { 0.45, 0.32, "laugh", "chuckle", "hero" },
	slam   = { 0.36, 0.44, "better", "boast" },
	lift   = { 0.20, 0.34, "strong" },
	clap   = { 0.38, 0.42, "laugh", "chuckle" },
	burst  = { 0.36, 0.48, "boast", "better" },
	volley = { 0.70, 0.36, "smart", "smart", "okay" },
	crush  = { 0.75, 0.28, "strong", "strong", "chuckle" },
	streak = { 0.85, 0.39, "stronger" },
}
local group = { strong="speech", smart="speech", boast="speech", better="speech", stronger="speech",
	laugh="laugh", chuckle="laugh", okay="laugh" }
local function nearStory(t)
	local c = V.L.crowd
	return c and c.storyT and t - c.storyT < 5
end
local function grip(e)
	local o = V.L.seize and V.L.seize.o
	if o and o.at == "hold" and not o.save and o.m and o.m.e == e and o.m.human and not o.m.dead and o.m.hung then return o end
end
local function stopLine()
	if Q.id then pcall(vise.audio.stop, Q.id) end
	Q.id, Q.pending, Q.grab, Q.target = nil, nil, nil, nil
end
local function react(name, e, story)
	if name == "save" or name == "free" then
		if Q.grab then stopLine() end
		return
	end
	if not rules[name] and name ~= "kill" then return end
	local t = now()
	if story or nearStory(t) or CFG.volume <= 0 or V.quiet then return end
	-- Count distinct targets during cooldown too. Never replay an expired streak.
	if name == "kill" then
		if not e or e == 0 then return end
		while Q.hits[1] and t - Q.hits[1].t > 12 do Q.seen[table.remove(Q.hits, 1).e] = nil end
		if Q.seen[e] then return end
		Q.seen[e] = true
		Q.hits[#Q.hits+1] = { e=e, t=t }
		if #Q.hits < 3 then return end
		name = "streak"
	end
	if Q.id or t < Q.nextT or t < (Q.gates[name] or 0) then return end
	-- A specific action may replace an unplayed generic cue, never active speech.
	if Q.pending and not ((name == "crush" and Q.pending.event == "lift")
		or (name == "streak" and not Q.grab and Q.pending.event ~= "streak")) then return end
	local hold = name == "person" and grip(e)
	if name == "person" and not hold then return end
	if name == "burn" then
		local what = V.L.eyes and V.L.eyes.what
		if what ~= "ped" and what ~= "car" then return end
	end
	local r = rules[name]
	Q.gates[name] = t + (name == "burn" and 10 or 5)
	if math.random() >= r[1] then return end
	local pool = {}
	for i = 3, #r do
		local k = r[i]
		local family = group[k] or k
		if t >= (Q.used[k] or 0) and t >= (Q.groups[family] or 0) and (k ~= "hero" or e and e ~= 0) then
			pool[#pool+1] = k
		end
	end
	if #pool == 0 then return end
	local k = pool[math.random(1,#pool)]
	Q.pending = { file=k, event=name, at=t+r[2] }
	Q.grab, Q.target = hold or nil, hold and e or nil
	if name == "streak" then Q.hits, Q.seen = {}, {} end
end
local function stepLine(t)
	local q, p = Q.pending, Ear.p
	if V.quiet or CFG.volume <= 0 or not V.me or nearStory(t) then stopLine(); return end
	-- The hold can end without a free event (throw, dropped target or character change).
	if Q.grab and grip(Q.target) ~= Q.grab then stopLine(); return end
	if q and t < q.at then return end
	if q or t >= Q.checkT then
		Q.checkT = t + 0.18
		local m = V.me()
		if Q.grab then
			local e = Q.target
			if not E.exists(e) or call("ENTITY::IS_ENTITY_DEAD","h->b",e) == true then stopLine(); return end
		end
		if not m or m == 0 or call("ENTITY::IS_ENTITY_DEAD","h->b",m) == true
			or call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b") == true
			or call("CAMERA::IS_SCREEN_FADED_OUT","->b") == true then stopLine(); return end
	end
	if q then
		if t-q.at > 0.65 or count() >= MOST then stopLine(); return end
		local ok,id = clocked(vise.audio.play_at, Ear.dir.."hl_"..q.file..".wav", p[1],p[2],p[3]+0.2,
			{ volume=clamp(CFG.volume*Q.volume,0,3.95), near=26, far=120 })
		Q.pending = nil
		if not ok or not id then
			Q.grab, Q.target, Q.nextT = nil, nil, t + 10
			if not Q.warned then log("lines: could not start "..q.file); Q.warned = true end
			return
		end
		Q.id, Q.endT, Q.nextT = id, t+6.5, t+16+10*math.random()
		Q.used[q.file] = t+100
		local family = group[q.file] or q.file
		Q.groups[family] = t + (q.file == "stronger" and 75 or 35)
		log("lines: "..q.event.." -> "..q.file)
	elseif Q.id then
		local ok,on = pcall(vise.audio.playing,Q.id)
		if not ok or not on then Q.id, Q.grab, Q.target = nil,nil,nil
		elseif t > Q.endT then stopLine()
		end
	end
end
local function bindLines()
	if not V.L or V.L.powerLine then return end
	V.L.powerLine = function(...)
		local ok,err = pcall(react,...)
		if not ok and not Q.warned then Q.warned=true; log("lines: "..tostring(err)) end
	end
	V.L.stopLine = function()
		stopLine()
		Q.hits, Q.seen = {}, {}
	end
end

V.cut = function() stopLine(); for _, o in ipairs(loops) do silence(o) end end
local function where(o)
	local k = o.g * clamp(o.level or 1, 0, 1)
	if AIR[o.name] then k = k * env * (1 - 0.55 * hushK * clamp(1 - (now() - hushT - 0.3) / 0.35, 0, 1)) end
	if Q.id then
		if AIR[o.name] then k=k*0.55
		elseif o.name == "beam" or o.name == "burn" or o.name == "charge" then k=k*0.72 end
	end
	local d, q = 4 / math.max(k, 0.05), o.at and minus(o.at, Ear.p)
	local l = q and len(q) or 0
	if l < 0.5 then return Ear.p[1], Ear.p[2], Ear.p[3] + d end
	return Ear.p[1] + q[1] / l * d, Ear.p[2] + q[2] / l * d, Ear.p[3] + q[3] / l * d
end
Ear.follow = function()
	if Q.id then pcall(vise.audio.move,Q.id,Ear.p[1],Ear.p[2],Ear.p[3]+0.2) end
	for _, o in ipairs(loops) do
		if o.id then
			local x, y, z = where(o)
			pcall(vise.audio.move, o.id, x, y, z)
			if o.old then pcall(vise.audio.move, o.old, x, y, z) end
		end
	end
	for i = #one, 1, -1 do
		local o = one[i]
		if o.with then
			local p = o.with == "me" and Ear.p or E.exists(o.with) and E.coords(o.with)
			if p then pcall(vise.audio.move, o.id, p[1] + o.off[1], p[2] + o.off[2], p[3] + o.off[3]) else o.with = nil end
		end
	end
	V.followed = true
end
local function start(o, t)
	o.n = o.n % (LOOPS[o.name] or 1) + 1
	local x, y, z = where(o)
	local ok, id = clocked(vise.audio.play_at, Ear.dir .. o.name .. (o.n > 1 and "-" .. o.n or "") .. ".wav", x, y, z, { volume = mixGain(o.name, CFG.volume * o.vol * CFG.loud[o.name]), near = 4, far = 70 })
	if ok and id then o.old, o.id, o.t = o.id, id, t
	else o.next, o.n = t + 0.1, o.n - 1 end
end
local function paused(t)
	local c, f = call("MISC::GET_GAME_TIMER", "->i32"), call("MISC::_GET_PAUSE_STATE_FLAGS", "->i32")
	if f ~= V.flags and (V.told or 0) < 8 then V.told = (V.told or 0) + 1; log("voice: the pause flags are " .. tostring(f) .. ", the clock of the game " .. tostring(c)) end
	V.flags = f
	if c ~= V.clock then V.clock, V.clockT = c, t end
	return c ~= nil and t - (V.clockT or t) > 0.15
end
local function around(t)
	if t < (V.envT or 0) then return end
	V.envT = t + 0.25
	local me = V.me and V.me()
	if not me or #loops == 0 then room = 1; return end
	room = (call("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", me) or 0) > 0.9 and 0.3 or (call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", me) or 0) ~= 0 and 0.6 or 1
end
V.tick = function()
	local t = now()
	local dt = t - (V.last or t)
	V.last = t
	bindLines()
	if #loops == 0 and #one == 0 and not Q.id and not Q.pending then V.quiet, V.clockT = false, nil; return end
	around(t)
	env = env + (room - env) * math.min(dt / 0.2, 1)
	V.quiet = paused(t) or CFG.volume <= 0
	if Q.pending or Q.id then
		local ok,err = pcall(stepLine,t)
		if not ok then stopLine(); if not Q.warned then log("lines: "..tostring(err)); Q.warned=true end end
	end
	if dt > 0.25 then dt = 0.02; for _, o in ipairs(loops) do o.g = 0 end end
	for i = #loops, 1, -1 do
		local o = loops[i]
		local on = o.live and not V.quiet
		if o.old and t - o.t > SEAM + 0.2 then o.old = nil end
		o.g = clamp(o.g + (on and dt / 0.3 or -dt / (o.quick and 0.15 or V.quiet and 0.12 or 0.3)), 0, 1)
		if o.g <= 0 and not on then
			silence(o)
			if not o.live then table.remove(loops, i) end
		elseif on and t - o.t > LENGTH - SEAM and t >= (o.next or 0) then start(o, t) end
	end
	if #one > 0 and t > (V.sweepT or 0) then V.sweepT = t + 0.5; clear() end
	if not V.followed then Ear.follow() end
	V.followed = false
end

local Warm = { n = 0, t = 0, list = {} }
for n, k in pairs(LOOPS) do for i = 1, k do Warm.list[#Warm.list + 1] = n .. (i > 1 and "-" .. i or "") end end
for n, k in pairs(TAKES) do for i = 1, k do Warm.list[#Warm.list + 1] = n .. "_" .. i end end
V.warm = function()
	if Warm.over or CFG.volume <= 0 or now() < Warm.t then return end
	Warm.t, Warm.n = now() + 0.08, Warm.n + 1
	if Warm.id then pcall(vise.audio.stop, Warm.id); Warm.id = nil end
	local file = Warm.list[Warm.n]
	if not file then Warm.over = true; return end
	local ok, id = clocked(vise.audio.play_at, Ear.dir .. file .. ".wav", 0, 0, 0, { volume = 0, near = 1, far = 2 })
	Warm.id = ok and id or nil
end
vise.on_tick(function()
	pcall(E.turn, now())
	local fine, why = pcall(function() V.next(); V.tick(); V.warm() end)
	if not fine and not V.fault then V.fault = true; log("fault in the voice: " .. tostring(why)) end
end)
return V
end
end)(),
crush = (function()
return function(E)
local CFG, log, call, BTN, clamp, len, minus, L, Hit, now, dust = E.CFG, E.log, E.call, E.BTN, E.clamp, E.len, E.minus, E.L, E.Hit, E.now, E.dust
local coords, sound, shake, rumble, exists, me, J, unit, Tk, Fx = E.coords, E.sound, E.shake, E.rumble, E.exists, E.me, E.J, E.unit, E.Tk, E.Fx
local loopStart, loopStop, Anim = E.loopStart, E.loopStop, E.Anim

local C = CFG.crush
local X = { k = 0, on = false, said = 0 }
local BLOOD = { { 0.45, "BigHitByVehicle" }, { 0.7, "SCR_Torture" }, { 1, "Explosion_Large" } }

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: crush, " .. string.format(...)) end end
local function yes(n, e) return call(n, "h->b", e) == true end
local function bent(e) return call("VEHICLE::_GET_VEHICLE_PERMANENT_DEFORMATION", "h->f32", e) or -1 end
X.asks = function() return BTN.rs.down and BTN.rs.what == "crush" end

local ROUND = { { 0, 1, 0.1 }, { 0, -1, 0.1 }, { 1, 0.1, 0.1 }, { -1, -0.1, 0.1 }, { 0.2, 0.3, 1 }, { 1, 0.75, 0 }, { -1, -0.75, 0 }, { -1, 0.75, 0 }, { 1, -0.75, 0 }, { -0.2, -0.3, 1 }, { 0, 0.2, -1 } }
local function dent(m, o, c)
	o.i = (o.i or math.random(0, 3)) % #ROUND + 1
	local w = ROUND[o.i]
	local yaw = call("ENTITY::GET_ENTITY_HEADING", "h->f32", m.e) or 0
	local r = clamp(m.r or 2.4, 1.2, 6)
	local x, y = w[1] * 0.4 * r, w[2] * 0.85 * r
	local at = { c[1] + x * math.cos(yaw) - y * math.sin(yaw), c[2] + x * math.sin(yaw) + y * math.cos(yaw), c[3] + 0.3 * r * w[3] }
	if len(minus(at, L.p)) < 3.5 then return end
	Hit.spare(m.e, 4)
	Hit.guard(at)
	Hit.near(at)
	L.world.ownT, Hit.ownT = now(), now()
	call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", at[1], at[2], at[3], 0, C.dent * CFG.dent, false, true, 0)
	o.dents = o.dents + 1
	dust(at, 0.5, 0.5, 0.5)
end
local PARTS = {
	{ 0.2, function(e) Hit.glass(e, 6) end }, { 0.24, function(e) Hit.glass(e, 7) end }, { 0.28, function(e) Hit.glass(e, 0) end }, { 0.32, function(e) Hit.glass(e, 3) end }, { 0.36, function(e) Hit.glass(e, 1); Hit.glass(e, 2) end },
	{ 0.40, "door", 4 }, { 0.46, "door", 1 }, { 0.52, "door", 5 }, { 0.58, "door", 0 }, { 0.62, "tyre", 0 }, { 0.68, "door", 2 }, { 0.72, "tyre", 5 }, { 0.78, "door", 3 }, { 0.84, "tyre", 1 }, { 0.88, "tyre", 4 },
}
local function metal(m, o, t)
	local e, c = m.e, coords(m.e)
	if not c then return end
	if yes("FIRE::IS_ENTITY_ON_FIRE", e) then
		call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false)
		if t > (o.fireT or 0) then o.fireT = t + 0.3; o.fires = o.fires + 1 end
	end
	if t > (o.nearT or 0) then
		o.nearT = t + 1
		o.soft = L.combo.theirs(c, 12) or false
		for _, x in ipairs(X.g.list) do if x.kind == "ped" then o.soft = true end end
	end
	if o.k > 0.12 and o.k < 1 and o.fires < 2 and t > (o.nextT or 0) then
		o.nextT = t + C.every * (0.8 + 0.4 * math.random())
		if not o.soft and C.dent > 0 then dent(m, o, c) end
		sound(math.random() < 0.6 and "crunch" or "groan", 0.45 + 0.5 * o.k, c)
		shake(0.05 + 0.1 * o.k)
		rumble(0.08, 0.3 + 0.5 * o.k)
	end
	for i = o.part + 1, #PARTS do
		local p = PARTS[i]
		if o.k < p[1] then break end
		o.part = i
		if p[2] == "door" then call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", e, p[3], false); sound("wreck", 0.5, c)
		elseif p[2] == "tyre" then call("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", e, p[3], true, 1000)
		else p[2](e) end
	end
	if o.k > 0.6 and not o.riders then
		o.riders = true
		for i = -1, 6 do
			local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, i)
			if d and exists(d) and d ~= me() then call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", d, 1000, 0, me(), false, J("WEAPON_UNARMED")) end
		end
	end
	if o.k >= 1 and not o.dead then
		o.dead = true
		Hit.wears(e, 0.1)
		call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", e, false, true, true)
		sound("wreck", 1.1, c)
		say("a car is done: %d dents, bent from %.2f to %.2f, on fire %d times, dead for the game: %s", o.dents, o.bent, bent(e), o.fires, tostring(yes("ENTITY::IS_ENTITY_DEAD", e)))
	end
end
local function lives(o, dt)
	o.live = o.live + dt
	if o.live >= C.live then return 0.7 end
	if o.live < C.only then return 0.1 * o.live / C.only end
	return 0.1 + 0.6 * (o.live - C.only) / math.max(C.live - C.only, 0.1)
end
local function spared()
	for e, o in pairs(X.left) do
		if o.live and o.k > 0 and o.k < 0.7 then
			if exists(e) then say("a person let go alive after %.1f s", o.live) end
			o.k, o.live, o.cried = 0, 0, nil
		end
	end
end
local LIMBS = { { "the left arm", "SKEL_L_UpperArm", "SKEL_L_Forearm" }, { "the right leg", "SKEL_R_Thigh", "SKEL_R_Calf" }, { "the right arm", "SKEL_R_UpperArm", "SKEL_R_Forearm" }, { "the left leg", "SKEL_L_Thigh", "SKEL_L_Calf" } }
local function joint(e, n) local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0); return x and { x, y, z } end
local function wrung(m, o, c)
	if not m.human then return end
	local from = E.CFG.sever.crush
	o.first = o.first or math.random(0, 3)
	while (o.limbs or 0) < 4 and o.k >= from + (1 - from) * (o.limbs or 0) / 3 - 1e-3 do
		local w = LIMBS[(o.first + (o.limbs or 0)) % 4 + 1]
		o.limbs = (o.limbs or 0) + 1
		local a, b = joint(m.e, w[2]), joint(m.e, w[3])
		if a and b then L.sever.off(m.e, a, b, w[1], unit(minus(b, c), { 0, 0, -1 }), "crush") end
	end
end
local function flesh(m, o, t)
	local e, c = m.e, coords(m.e)
	if not c then return end
	if o.k > 0.3 and (o.limbs or 0) < 4 then L.piece.want(e) end
	if not o.cried and o.k > 0.05 then o.cried = true; if not m.dead and m.human then Tk.cry(e, "GENERIC_FRIGHTENED_HIGH") end end
	if o.k < 1 and t > (o.nextT or 0) then
		o.nextT = t + 0.3 - 0.2 * o.k
		o.s = -(o.s or 1)
		local a, k = 2 * math.pi * math.random(), 1.5 + 3 * o.k
		for _, z in ipairs({ 0.45, -0.45 }) do
			local q = k * (z > 0 and 1 or -1)
			call("ENTITY::APPLY_FORCE_TO_ENTITY", "h,i32,v3,v3,i32,b,b,b,b,b->", e, 1, math.cos(a) * q, math.sin(a) * q, 0, 0, 0, z, 0, false, true, true, false, true)
		end
		if o.k > 0.3 then sound("body", 0.3 + 0.4 * o.k, c); rumble(0.06, 0.2 + 0.4 * o.k) end
	end
	for i = (o.blood or 0) + 1, #BLOOD do
		if o.k < BLOOD[i][1] then break end
		o.blood = i
		call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J(BLOOD[i][2]), 0, 1)
		sound("crunch", 0.5 + 0.2 * i, c)
		if i == 2 and not yes("ENTITY::IS_ENTITY_DEAD", e) then
			call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, 1000, 0, me(), false, J("WEAPON_UNARMED"))
			L.crowd.event("kill", c, nil, e)
			if not m.hung then m.dead = true end
		elseif i == 3 then
			say("a person is done, dead for the game: %s", tostring(yes("ENTITY::IS_ENTITY_DEAD", e)))
			Fx.after(1.2, function() if exists(e) then call("GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED", "h->", e) end end)
		end
	end
	wrung(m, o, c)
end
local function thing(m, o)
	if o.k < 0.6 or o.broken then return end
	o.broken, m.broke = true, true
	call("OBJECT::BREAK_ALL_OBJECT_FRAGMENT_BONES", "h->", m.e)
	sound("rubble", 0.6, m.p)
end

X.tick = function(g, dt)
	local t = now()
	if g ~= X.g then X.off(); X.g, X.left = g, {} end
	local may = C.time > 0 and L.on and BTN.grab.down and not g.windT and not g.go and not g.haul and not L.seize.o and not L.deep.on and Tk.there()
	local full = may and X.asks()
	if BTN.rs.hit and BTN.rs.what == "crush" then if may or L.on and not Tk.there() then rumble(0.08, 0.3) else BTN.no() end end
	X.fullT = full and (X.fullT or t) or nil
	local on = X.fullT ~= nil and t - X.fullT > C.wait
	if on ~= X.on then
		X.on, X.t0 = on, t
		if on then
			sound("strain", 0.7, L.p)
			say("begins with %d in the grip, the right stick", #g.list)
		else spared(); X.open = X.k; if X.k > 0.3 and not g.go and not g.windT then sound("letgo", 0.5, L.p) end end
	end
	if on then X.k = math.min(X.k + dt / (X.slow and math.max(C.time, C.live) or C.time), 1) else X.k = math.max(X.k - dt / 0.45, 0) end
	if on then
		X.hum = X.hum or loopStart("charge", 0.7)
		local busy = X.k < 1
		for _, o in pairs(X.left) do busy = busy or not o.story and o.k < 1 end
		X.force = (X.force or 0) + ((busy and 0.15 + 0.75 * X.k or 0.12) - (X.force or 0)) * E.ease(5, dt)
		if X.hum then X.hum.level = X.force end
		if busy and t > (X.buzzT or 0) then X.buzzT = t + 0.1; rumble(0.12, 0.08 + 0.35 * X.k) end
		X.slow = nil
		for _, m in ipairs(g.list) do
			if exists(m.e) and not m.gone and m.phase == "hold" then
				local o = X.left[m.e]
				if not o then
					local pop, story = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", m.e) or 0, nil
					if m.kind == "ped" then story = not Hit.street(m.e) else story = pop == 7 or pop >= 8 and not Hit.lone(m.e) or m.kind == "car" and Hit.saint(m.e) end
					o = { k = 0, dents = 0, fires = 0, part = 0, story = story, bent = m.kind == "car" and bent(m.e) or 0, live = m.kind == "ped" and m.human and not m.dead and 0 or nil }
					X.left[m.e] = o
				end
				if not o.story then
					if o.live and not m.dead and o.k < 0.7 then
						o.k, X.slow = lives(o, dt), true
					else o.k = math.min(o.k + dt / C.time * (m.kind == "ped" and 1.35 or 1 / (1 + 0.6 * (m.heavy or 0))), 1) end
					if m.kind == "car" then metal(m, o, t) elseif m.kind == "ped" then flesh(m, o, t) else thing(m, o) end
				end
			end
		end
	elseif X.hum then loopStop(X.hum); X.hum = nil end
end
X.tight = function() return 1 - 0.18 * X.k end
X.shivers = function(m)
	local o = X.on and X.left[m.e]
	if not o or o.story or o.k >= 1 then return nil end
	local t, a = now(), 45 * X.k
	return { a * math.sin(t * 61 + (m.seed or 0)), a * math.sin(t * 53 + 2 * (m.seed or 0)), a * math.sin(t * 71) }
end
local function clip(shut, held, opens)
	if X.on then
		if X.k >= 0.99 then return held, 0.12, nil end
		return shut, 0.16, clamp(X.k, 0, 0.95)
	end
	if opens and X.k > 0.02 and X.open and X.open > 0.08 then return opens, 0.08, clamp(1 - X.open, 0, 0.9) end
end
X.pose = function()
	if not Anim.of("fcrush").ready then return nil end
	local id, blend, phase = clip("fcrush", "fcrushl", "funcrush")
	return id and string.sub(id, 2), blend, phase
end
X.hero = function()
	if not Anim.of("hcrush").ready then return nil end
	return clip("hcrush", "hcrushl")
end
X.off = function()
	if X.hum then loopStop(X.hum); X.hum = nil end
	X.k, X.on, X.fullT, X.open, X.g, X.force = 0, false, nil, nil, nil, 0
end
X.C = C
L.crush = X
end
end)(),
runway = (function()
return function(E)
local CFG, L, ray, SOLID, exists, len, waterUnder, along, now, act = E.CFG, E.L, E.ray, E.SOLID, E.exists, E.len, E.waterUnder, E.along, E.now, E.act
local sound, rumble, clamp, unit, Hit, dot, minus, scale, plus = E.sound, E.rumble, E.clamp, E.unit, E.Hit, E.dot, E.minus, E.scale, E.plus
local coords, ease, flat, shake, Cam, BTN, wrap, mix = E.coords, E.ease, E.flat, E.shake, E.Cam, E.BTN, E.wrap, E.mix

local C = CFG.run
local X = L.sprint
local UP, STEP, FEET = { 0, 0, 1 }, 42, 1
local BODY = { { 0, -0.35 }, { 0, 0.4 }, { -0.42, 0 }, { 0.42, 0 } }
local ASIDE = { 1.1, 1.7, 2.5, 3.6, 4.8, 6.4 }

X.under = function(x, y, z, up, down)
	local q, n, _, e = ray({ x, y, z + up }, { x, y, z - down }, SOLID)
	if q and e and exists(e) and len(E.velocity(e)) > 3 then
		q, n = ray({ x, y, z + up }, { x, y, z - down }, FEET)
	end
	local g = q and q[3] or nil
	local w = waterUnder({ x, y, z + 1 })
	if w and w > -4 and w < down and (not g or z - w > g + 0.25) then return z - w, { 0, 0, 1 }, true, g end
	return g, n, false, nil
end
local function height(p, d, z)
	for _, up in ipairs({ 1.6, 3.2, 5.6 }) do
		local a = along({ p[1], p[2], z + up }, d, 0.35)
		if ray({ p[1] - d[1] * 0.6, p[2] - d[2] * 0.6, z + up }, a, SOLID) == nil then
			local q = ray(a, { a[1], a[2], z - 0.5 }, SOLID)
			return q and q[3] - z or 0
		end
	end
	return 99
end

X.leap = function(o, vz, why)
	if why == "jump" then
		o.due = { t = now() + 0.12, vz = vz }
		act("sjump", 0.1, nil, true)
		sound("shove", 0.5 + 0.02 * vz, L.p)
		rumble(0.12, 0.4)
		return
	end
	o.mode, o.vz, o.fall, o.leaps, o.airT, o.hop = "air", vz, C.fall, o.leaps + 1, now(), nil
	o.pose = why ~= "edge" or vz > 3
	if not o.pose then return end
	if o.due then o.due = nil else act("sjump", 0.1, 0.13 / math.max(E.Anim.of("sjump").s, 0.2), true) end
	sound("whoosh", 0.8, L.p)
	sound("shove", 0.35 + 0.02 * vz, L.p)
	rumble(0.15, clamp(0.3 + 0.02 * vz, 0, 0.8))
end
X.hop = function(o, h, time)
	o.mode, o.fall, o.airT, o.hop, o.pose = "air", STEP, now(), true, nil
	o.vz = math.min((math.max(h - 0.25, 0.1) + 0.5 * STEP * time * time) / time, 12)
	o.hops = (o.hops or 0) + 1
	act("shop", 0.08, nil, true)
	rumble(0.06, 0.25)
end

local function look(o, way, far)
	local tilt = clamp((o.slope or 0) / math.max(o.s, 8), -0.4, 0.4)
	local d, best = unit({ way[1], way[2], tilt }), nil
	for _, b in ipairs(BODY) do
		local a = { L.p[1] + way[2] * b[1], L.p[2] - way[1] * b[1], L.p[3] + b[2] }
		local q, n, l, e = Hit.ray(a, along(a, d, far))
		if q and n[3] < 0.6 and dot(n, way) < -0.08 and (not best or l < best.l) then best = { p = q, n = n, l = l, e = e } end
	end
	return best
end
local function past(o, thing, most, t)
	local r, was = { o.line[2], -o.line[1], 0 }, o.round
	local first = was and was.side or dot(minus(thing.p, L.p), r) > 0.05 and -1 or dot(o.dir, r) < 0 and -1 or 1
	local high = L.p[3] + (o.slope or 0) * thing.l / math.max(o.s, 1)
	for _, w in ipairs(ASIDE) do
		if w > most or w > 1.6 * thing.l + 1 then return nil end
		for _, side in ipairs({ first, -first }) do
			local a = along(along({ L.p[1], L.p[2], high }, o.line, thing.l + 1.2), r, side * w)
			local wide = scale(r, side * 0.45)
			if not ray(L.p, a, SOLID) and not ray(plus(L.p, wide), plus(a, wide), SOLID) and not ray(a, along(a, o.line, 3), SOLID) then
				local g = X.under(a[1], a[2], a[3] - 1, 1.2, 4)
				if g and math.abs(g - a[3] + 1) < 1.6 then return { p = a, side = side, t = t + 0.06 } end
			end
		end
	end
	return nil
end
X.people = function(o, dt)
	local push = 0
	local t = now()
	for _, m in ipairs(L.street.peds or {}) do
		local was, may = minus(m.p, L.p), 2 + 10 * (t - m.t)
		local a_, b_ = was[1] * o.dir[1] + was[2] * o.dir[2], was[1] * o.dir[2] - was[2] * o.dir[1]
		local p = math.abs(b_) < may and a_ > -may and a_ < math.max(4, o.s * 0.5) + may and exists(m.e) and coords(m.e)
		if p then
			local d = minus(p, L.p)
			local a = d[1] * o.dir[1] + d[2] * o.dir[2]
			local b = d[1] * o.dir[2] - d[2] * o.dir[1]
			if a > -0.5 and a < math.max(4, o.s * 0.5) and math.abs(b) < 1 and math.abs(d[3]) < 2 then
				local want = (1 - math.abs(b)) / math.max(a / math.max(o.s, 1), 0.05)
				push = push + (b > 0 and -1 or 1) * math.min(want, 14)
			end
		end
	end
	o.push = (o.push or 0) + (clamp(push, -18, 18) - (o.push or 0)) * ease(14, dt)
end
X.ahead = function(o, t, dt)
	o.aim = o.line
	local thing = look(o, o.line, clamp(o.s * 0.85, 3, 80))
	if not thing then o.round = nil; return end
	local n = unit(flat(thing.n), scale(o.line, -1))
	local into, time = -dot(n, o.line), thing.l / math.max(o.s, 1)
	local h = height(thing.p, o.line, L.p[3] - 1 + (o.slope or 0) * time)
	local car = thing.e and Hit.sort(Hit.whole(thing.e)) and Hit.sort(Hit.whole(thing.e)).kind == "car"
	if h <= C.over and not car then
		if time < math.max(0.2, 1.5 * dt) and h > 0.25 then X.hop(o, h, math.max(time, 0.07)) end
		return
	end
	if not o.round or t > o.round.t then o.round = past(o, thing, (car or h <= 2.2) and C.round or 0.6 * C.round, t) end
	if o.round then
		o.rounds = (o.rounds or 0) + (o.rounding and 0 or 1)
		o.rounding = true
		o.aim = unit(flat(minus(o.round.p, L.p)), o.line)
		return
	end
	o.rounding = nil
	if h <= 2.2 then
		local tx = math.max(time, 0.06)
		if time < math.max(0.28, 1.5 * dt) and o.s > 4 then X.leap(o, math.min((h + 0.45 + 0.5 * C.fall * tx * tx) / tx, 14), "over") end
		return
	end
	if thing.l > math.max(0.9, o.s * 0.05, o.s * dt * 1.3) then return end
	if into >= 0.5 and o.s >= C.wall_from and X.means(o) then X.wallOn(o, n, t); return end
	if into < 0.85 then
		local d = unit(flat(along(o.line, n, into + 0.05)), o.line)
		o.line, o.dir, o.aim = d, d, d
	end
	if into > 0.35 then
		o.s = o.s * (1 - 0.8 * into)
		if o.s < 5 and not o.stop then sound("touch", 0.8, L.p); rumble(0.1, 0.4); X.brake(o, t) end
	end
end

local function beside(n) return { -n[2], n[1], 0 } end
X.wallOn = function(o, n, t)
	o.due = nil
	o.mode, o.wall, o.wallT, o.walls, o.push, o.lost, o.pose, o.hop, o.round, o.backT = "wall", n, t, o.walls + 1, 0, 0, nil, nil, nil, nil
	o.at = { L.p[1], L.p[2], L.p[3] - 0.85 }
	o.th = 0.7 * math.atan2(dot(o.dir, beside(n)), math.max(-dot(o.dir, n), 0.2))
	o.s, o.foot = math.max(o.s, C.wall), L.p[3] - 1
	act(o.s > 42 and "sprint3" or "sprint2", 0.12, X.sync())
	sound("shove", 0.6, L.p)
	rumble(0.15, 0.6)
	shake(0.25)
end
local function off(o, dir, s, vz)
	o.dir, o.line, o.aim, o.s, o.w, o.g = dir, dir, dir, s, 0, nil
	X.leap(o, vz, "off")
end
local function above(o, n)
	o.climbed = math.max(o.climbed or 0, o.at[3] - o.foot)
	local lift = math.max(o.at[3] + 1.15 - L.p[3], 0)
	L.p[3] = L.p[3] + lift
	Cam.slip = plus(Cam.slip or { 0, 0, 0 }, { 0, 0, lift })
	off(o, unit(along(scale(n, -1), beside(n), 0.6 * math.sin(o.th)), scale(n, -1)), clamp(o.s * 0.6, 14, 34), 7)
end
X.wallJump = function(o)
	local d = len(L.ip) > 0.3 and unit(along(o.wall, L.ip, 0.9), o.wall) or o.wall
	if dot(d, o.wall) < 0.3 then d = unit(along(d, o.wall, 0.6), o.wall) end
	off(o, d, math.max(24, 0.6 * o.s), 11)
end
X.wallTick = function(o, ip, t, dt)
	if o.halt or not (BTN.fast.down or o.flew and len(ip) > 0.4) then return false end
	local n = o.wall
	if len(ip) > 0.3 then
		local x, y = dot(ip, beside(n)), -dot(ip, n)
		if y < -0.75 then
			o.backT = o.backT or t
			if t - o.backT > 0.2 then X.wallJump(o); return true end
		else o.backT = nil end
		o.th = o.th + clamp(wrap(math.atan2(x, math.max(y, -0.25)) - o.th) * 7, -4, 4) * dt
	end
	o.s = o.s < C.wall_top and math.min(o.s + 0.5 * C.gain * dt, C.wall_top) or o.s + (C.wall_top - o.s) * ease(1.2, dt)
	local parts = math.max(1, math.ceil(o.s * dt / 0.7))
	local go = { 0, 0, 1 }
	for _ = 1, parts do
		local h = dt / parts
		n = o.wall
		go = along(scale(beside(n), math.sin(o.th)), UP, math.cos(o.th))
		local c = along(o.at, n, 0.6)
		local q, m = ray(c, along(c, go, o.s * h + 1.1), SOLID)
		if q and go[3] < 0 and m[3] > 0.6 then
			local d = unit(flat(go), n)
			o.mode, o.wall, o.g, o.slope, o.step, o.dir, o.line, o.aim, o.w = "ground", nil, q[3], 0, -1, d, d, d, 0
			L.p = along({ q[1], q[2], q[3] + 1 }, n, 0.3)
			L.move.lead("runway", scale(d, o.s))
			sound("touch", 0.8, L.p); rumble(0.1, 0.4)
			return true
		end
		if q and dot(m, go) < -0.3 then
			local across = unit(flat(m), n)
			if math.abs(m[3]) < 0.5 and dot(across, n) < 0.8 and math.abs(math.sin(o.th)) > 0.3 then
				o.wall, o.th = across, 0.4 * o.th
			else
				local out
				for _, w in ipairs({ 1.1, 1.8, 2.8 }) do
					local a = along(o.at, n, w + 0.35)
					if not ray(c, a, SOLID) and not ray(a, along(a, go, 2.6), SOLID) then out = w; break end
				end
				if not out then off(o, unit(along(n, flat(go), 0.5), n), 16, 4); return true end
				o.at = along(along(o.at, n, out), go, 0.5)
				Cam.slip = along(Cam.slip or { 0, 0, 0 }, n, out)
			end
		else o.at = along(o.at, go, o.s * h) end
		n = o.wall
		local w, wn = ray(along(o.at, n, 1), along(o.at, n, t - o.wallT < 0.3 and -4.5 or -2.6), SOLID)
		if w and math.abs(wn[3]) < 0.7 then
			o.at = mix(o.at, along(w, n, 0.02), ease(16, h))
			o.wall = unit(mix(n, unit(flat(wn), n), ease(8, h)), n)
			o.lost = 0
		else
			o.lost = o.lost + h
			local in_ = along(o.at, n, -0.7)
			local top, tn = ray(along(in_, UP, 1.4), along(in_, UP, -1.5), SOLID)
			local high = along(along(o.at, UP, 2.2), n, 1)
			if math.cos(o.th) > 0.2 and (top and tn[3] > 0.7 or o.lost > 0.12) and not ray(high, along(high, n, -3.6), SOLID) then above(o, n); return true end
			if o.lost > 0.3 then off(o, unit(flat(go), scale(n, -1)), 0.8 * o.s, 5); return true end
		end
	end
	local _, _, crown = E.bodyAxes(true)
	L.p = along(o.at, crown, 1)
	L.move.lead("runway", scale(go, o.s))
	o.climbed = math.max(o.climbed or 0, o.at[3] - o.foot)
	return true
end
end
end)(),
feet = (function()
return function(E)
local L, len, flat, ray, ease, scale, along, dot, clamp, now, BTN = E.L, E.len, E.flat, E.ray, E.ease, E.scale, E.along, E.dot, E.clamp, E.now, E.BTN
local CFG, drift, smooth, call, me, log, unit, face, velocity, Hit = E.CFG, E.drift, E.smooth, E.call, E.me, E.log, E.unit, E.face, E.velocity, E.Hit
local invincible, carrier, Anim, Cam, place, hang, boneTag, SOLID = E.invincible, E.carrier, E.Anim, E.Cam, E.place, E.hang, E.boneTag, E.SOLID
local minus, mix, groundUnder, loopStart = E.minus, E.mix, E.groundUnder, E.loopStart

L.follow = function(dt, down, keep)
	local p, s = L.p, len(flat(L.v))
	local q = ray(p, { p[1], p[2], p[3] - 60 }, 1)
	local z = q and q[3]
	if L.water and (not z or p[3] - 1 - L.water > z) then z = p[3] - 1 - L.water end
	if not z then L.floorZ = nil; return -999 end
	local F = L.floorZ or z
	if z > F then F = F + (z - F) * ease(14, dt) else F = math.max(z, F - (8 + 150 * math.max(0, down - 0.2)) * dt) end
	L.floorZ = F
	local least = (F + 1 + keep - p[3]) * 1.5
	if s > 4 then
		local d = scale(flat(L.v), 1 / s)
		for _, a in ipairs({ 0.35, 0.8 }) do
			local to = along(p, d, s * a)
			local w, n, far = ray(p, to, 1)
			local g, time = nil, math.max(a, 0.67)
			if w then
				if n[3] > 0.5 then g, time = w[3] - 0.35 * s * dot(d, n) / n[3], math.max(far / s + 0.35, 0.45) end
			else
				w = ray(to, { to[1], to[2], to[3] - 30 }, 1)
				g = w and w[3]
			end
			if g then least = math.max(least, (g + 1 + keep - p[3]) / time) end
		end
	end
	return least
end
L.cushion = function(dt)
	local p, s, o = L.p, len(flat(L.v)), L.ride
	local high = math.min(L.ground, L.water or 99)
	if not o then
		if high > 2.6 then return nil end
		local h = high + L.v[3] * 0.35
		o = { h = clamp(h, 0.5, now() - L.kick < 1.5 and 1.3 or 2.4), z = p[3] - 1 - high, v = 0 }
		L.ride = o
	end
	if BTN.low.down then o.h = math.min(o.h, math.max(CFG.settle.high, o.h - 2.2 * dt)) end
	local d, sum, w = s > 0.6 and scale(flat(L.v), 1 / s) or nil, 0, 0
	for i, a in ipairs({ 0, 0.2, 0.42, 0.68 }) do
		local to = d and along(p, d, s * a) or p
		if i > 1 and (not d or ray(p, { to[1], to[2], p[3] + 0.5 }, 1)) then break end
		local q = ray({ to[1], to[2], p[3] + 0.5 }, { to[1], to[2], p[3] - 7 }, 1)
		local g = q and q[3]
		if L.water and (not g or p[3] - 1 - L.water > g) then g = p[3] - 1 - L.water end
		if g and g > o.z - 2.2 then
			local k = 1.2 - a
			sum, w = sum + (g - o.z) * k, w + k
		elseif i == 1 then L.ride = nil; return nil end
	end
	local gap = clamp(sum / math.max(w, 0.1), -1.5, 1.5)
	local k = gap > 0 and 5 or 3.4
	o.v = o.v + (gap * k * k - 2 * k * o.v) * dt
	o.z = o.z + o.v * dt
	local t = now()
	local swell = (math.sin(t * 1.15) * CFG.hover_swell + drift(t * 0.9, 3) * 0.04) * (1 - 0.4 * smooth(s / 6))
	local up = o.v + (o.z + 1 + o.h + swell - p[3]) * 1.9
	if L.dry() then up = math.max(up, 2.5 * (0.7 * CFG.settle.high - L.ground)) end
	return clamp(up, -5, 7)
end
L.dry = function() return not L.deep.on and not (L.water and L.water < L.ground - 1.1) end
L.lands = function()
	local t, high = now(), math.min(L.ground, L.water or 99)
	if not BTN.low.down or L.seize.o or L.haul.o or not L.dry() or high > CFG.settle.high + 1 then L.lowT = nil
	elseif not L.lowT and high < CFG.settle.high + 0.35 then L.lowT = t end
	L.settled = L.lowT ~= nil and t - L.lowT >= CFG.settle.hold
	return L.settled
end
local IN = CFG.room
local room = { nextT = 0, seenT = -9, cap = nil, to = nil }
local AROUND = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 } }
L.roomy = function(dt)
	local t = now()
	if IN.share <= 0 or L.deep.on then room.cap, room.to = nil, nil; return nil end
	if t - (room.askT or -9) > 0.5 then room.cap, room.to = nil, nil end
	room.askT = t
	if t >= room.nextT then
		room.nextT = t + 0.2
		local p = L.p
		local q, n = ray(p, { p[1], p[2], p[3] + IN.top }, 1)
		local inside = q ~= nil and n[3] < -0.5
		if inside and (call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", me()) or 0) == 0 then
			local walls = 0
			for _, d in ipairs(AROUND) do if ray(p, along(p, d, IN.wall), 1) then walls = walls + 1 end end
			inside = walls >= 3
		end
		if inside then
			room.seenT, room.gap = t, q[3] - p[3]
			room.to = math.max(IN.least, IN.share * (room.gap + 1 + math.min(L.ground, 30)))
			if not room.cap and (room.said or 0) < 20 then room.said = (room.said or 0) + 1; log(string.format("check: inside, %.1f m high: up and down at %.1f m/s at most", room.gap + 1 + L.ground, room.to)) end
			room.cap = room.cap or room.to
		end
	end
	if not room.cap then return nil end
	if t - room.seenT > 0.6 then
		room.cap = room.cap + 12 * dt
		if room.cap > CFG.sink_fast then room.cap = nil end
	else room.cap = room.cap + (room.to - room.cap) * ease(4, dt) end
	return room.cap
end
L.level = function(d)
	local u = unit(d)
	local a, s = math.deg(math.asin(clamp(-u[3], -1, 1))), len(flat(u))
	if a <= 0 or a >= 25 or s < 1e-3 then return u end
	a = math.rad(math.max(0, a - 6 * (1 - smooth((a - 6) / 19))))
	return { u[1] / s * math.cos(a), u[2] / s * math.cos(a), -math.sin(a) }
end
L.awake = function() call("PED::FORCE_PED_AI_AND_ANIMATION_UPDATE", "h,b,b->", me(), false, false) end
L.begin = function(p)
	face(call("ENTITY::GET_ENTITY_HEADING", "h->f32", me()) or 0)
	L.move.lead("feet", velocity(me())); L.p, L.soaked, L.soakT = { p[1], p[2], p[3] + L.BELOW }, nil, nil
	L.a, L.av, L.spinT = { 0, 0, 0 }, { 0, 0, 0 }, 0
	L.stillT, L.nap = now(), 7 + 6 * math.random()
	Hit.off()
	L.state.go("hover")
	L.t0, L.safe, L.again, L.catch = now(), nil, 0, nil
	L.noFlare, L.about, L.sink = nil, nil, nil
	L.ground, L.water, L.brakeT, L.skyT = 99, nil, -9, now()
	L.limpT, L.at, L.floorZ, L.ride, L.lowT, L.settled = nil, nil, nil, nil, nil, nil
	L.kick, L.kicked = now() - 1, true
	L.arms.fresh()
	invincible(true)
	L.limped = call("PED::IS_PED_RAGDOLL", "h->b", me()) == true
	local dives = call("PED::IS_PED_IN_PARACHUTE_FREE_FALL", "h->b", me()) == true or (call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me()) or -1) > 0
	L.limped = L.limped or dives or call("TASK::IS_PED_GETTING_UP", "h->b", me()) == true
	if L.limped or L.bound() then
		call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
	end
	L.carried = carrier.phase == "ready"
	Anim.body, Cam.slip, L.tallW, Anim.low, L.tail, L.nose, L.fix, L.off = nil, nil, 0, 0, 0, 0, 0, 0
	place()
	if L.carried then hang() end
end
L.toes = function()
	local low = nil
	for _, n in ipairs({ "SKEL_R_Toe0", "SKEL_L_Toe0" }) do
		local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", me(), boneTag(n), 0, 0, 0)
		local q = x and ray({ x, y, z + 0.45 }, { x, y, z - 1 }, SOLID)
		if q and (not low or z - q[3] < low) then low = z - q[3] end
	end
	return low
end
L.bone = function(n)
	local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", me(), boneTag(n), 0, 0, 0)
	return x and { x, y, z }
end
L.legs = function(floor)
	local root, a, b = L.bone("SKEL_ROOT"), L.bone("SKEL_R_Thigh"), L.bone("SKEL_L_Thigh")
	local k, m, f, g = L.bone("SKEL_R_Calf"), L.bone("SKEL_L_Calf"), L.bone("SKEL_R_Foot"), L.bone("SKEL_L_Foot")
	if not (root and a and b and k and m and f and g) then return end
	local hip, leg = len(minus(mix(a, b, 0.5), root)), (len(minus(a, k)) + len(minus(k, f)) + len(minus(b, m)) + len(minus(m, g))) / 2
	local foot = math.min(f[3], g[3]) - floor
	if leg < 0.6 or leg > 1.1 or foot < 0.03 or foot > 0.2 or hip > 0.2 then
		if not L.oddLegs then L.oddLegs = true; log(string.format("check: no legs to measure: hip %.3f leg %.3f foot %.3f", hip, leg, foot)) end
		return
	end
	hip = math.min(hip, 0.09)
	L.tall = clamp(hip - 0.057 + leg - 0.835 + foot - 0.088, -0.12, 0.12)
	log(string.format("check: legs of %.3f m, hip %.3f, foot %.3f over the ground: the clips are moved by %.1f cm", leg, hip, foot, 100 * L.tall))
end
L.stance = function(p, below, low)
	L.h0 = low
	local hip = L.bone("SKEL_Pelvis")
	if hip then L.hip0 = hip[3] - (p[3] - 1 - below) end
	if not L.tall then L.legs(p[3] - 1 - below) end
	if not L.solesTold then L.solesTold = true; log(string.format("check: the game stands the toes %.1f cm and the body %.1f cm over the ground", low * 100, below * 100)) end
end
L.measure = function(p, t)
	if L.tall and L.h0 or (L.looks or 0) >= 8 then return end
	if len(velocity(me())) > 0.05 then L.restT = nil; return end
	L.restT = L.restT or t
	if t - L.restT < 1.2 then return end
	L.restT = t
	local below = groundUnder(p, 2)
	local _, n = ray(p, { p[1], p[2], p[3] - 2 }, SOLID)
	if below > 0.2 or not n or n[3] < 0.995 or L.busy() or call("PED::IS_PED_RAGDOLL", "h->b", me()) == true or call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me()) == true then return end
	local head, low = L.bone("SKEL_Head"), L.toes()
	if not head or head[3] - (p[3] - 1 - below) < 1.35 then return end
	L.looks = (L.looks or 0) + 1
	if low and low > 0 and low < 0.12 then L.stance(p, below, low) end
end
L.sole = function(t)
	if (L.down or L.perch) and t - (L.soleT or 0) > 0.05 then
		L.soleT = t
		local low = L.toes()
		L.off = low and low - (L.h0 or 0.03) or 0
	elseif not (L.down or L.perch) then L.off = 0 end
end
L.hums = function()
	if not L.hum then L.hum, L.wind = loopStart("hover", 0.7), loopStart("wind", 0.9) end
end
L.swims = function() return call("PED::IS_PED_SWIMMING", "h->b", me()) == true end
L.climbs = function() return call("PED::_IS_PED_CLIMBING_LADDER", "h->b", me()) == true end
L.bound = function() return L.swims() or L.climbs() end
L.busy = function() return L.bound() or call("PED::IS_PED_CLIMBING", "h->b", me()) == true end
end
end)(),
near = (function()
return function(E)
local call, now, J = E.call, E.now, E.J
local dot, unit, scale, along, plus, clamp, smooth, ease, yawOf = E.dot, E.unit, E.scale, E.along, E.plus, E.clamp, E.smooth, E.ease, E.yawOf
local ray, waterUnder, sound, dust, rumble, loopStart, loopStop = E.ray, E.waterUnder, E.sound, E.dust, E.rumble, E.loopStart, E.loopStop
local L, Hit, Fx, Cam, Ear, street = E.L, E.Hit, E.Fx, E.Cam, E.Ear, E.street
local C = E.CFG.near
local SOLID, AHEAD = 1 + 16, 0.05
local X = { gen = 0, rain = 0, wall = 0, shut = 0, passT = -9, leafT = -9, streamT = 0, dripT = 0, feltT = 0, rainT = 0, wetT = -9, hoodT = -9, lane = 0, turn = 1, rides = {}, told = {} }
local say = street.say

local function ride(name, vol, off, back)
	local id = sound(name, vol, plus(Ear.p, off), nil, false)
	if id then X.rides[#X.rides + 1] = { id = id, off = off, back = back or { 0, 0, 0 }, t = now() } end
end
local follow = Ear.follow
Ear.follow = function()
	follow()
	local t = now()
	for i = #X.rides, 1, -1 do
		local o = X.rides[i]
		local p = along(plus(Ear.p, o.off), o.back, t - o.t)
		if t - o.t > 2 then table.remove(X.rides, i) else pcall(vise.audio.move, o.id, p[1], p[2], p[3]) end
	end
end

local function force(d, s)
	if s < C.from or d > C.reach then return 0 end
	return (0.25 + 0.75 * clamp((s - C.from) / (C.full - C.from), 0, 1)) * (1 - smooth((d - C.close) / (C.reach - C.close)))
end
local function past(what, d, s, dir, to, much)
	local t, k = now(), force(d, s) * (much or 1)
	if k < 0.06 or t - X.passT < C.often then return end
	X.passT = t
	ride("pass", C.loud * (0.3 + 0.8 * k), scale(to, d + 1), scale(dir, -math.min(s, 60)))
	if t > (Cam.felt or 0) then rumble(0.06, 0.15 + 0.35 * k) end
	say("near: past %s, %.1f m off at %.0f m/s", what, d, s)
end
local function wall(sign)
	local o = { miss = 0 }
	X[sign] = o
	return function(t, s, dir, side)
		local to = scale(side, sign)
		local a = along(L.p, dir, s * AHEAD)
		local q, n, d, e = ray(a, along(a, to, C.wide), SOLID)
		if q and (e and Hit.mine[e] or -dot(n, to) < 0.5) then q = nil end
		o.far = q and d or nil
		if q and d < C.reach then
			o.d, o.to, o.miss = d, to, 0
			if not o.since then
				o.since = t
				if X.under ~= "tunnel" then past("a wall or a post", d, s, dir, to) end
			end
		else
			o.miss = o.miss + 1
			if o.miss > 1 then
				if o.since and t - o.since > 0.6 then say("near: along a wall for %.1f s", t - o.since) end
				o.since = nil
			end
		end
		return 1
	end
end
local function stream(t, s, dir, dt)
	local most, side = 0, nil
	for sign = -1, 1, 2 do
		local o = X[sign]
		local k = o.since and t - o.since > 0.25 and force(o.d, s) or 0
		if k > most then most, side = k, o end
	end
	X.wall = X.wall + (most - X.wall) * ease(most > X.wall and 10 or 5, dt)
	if side and t > X.streamT and Fx.room(2) == 2 and Fx.near.spare() then
		X.streamT = t + 0.07
		for i = 0, 1 do
			local p = along(along(L.p, dir, s * (AHEAD + 0.03 * i)), side.to, side.d - 0.3)
			p[3] = p[3] + 1.6 * math.random() - 0.8
			Fx.marks.dust(p, 0.45 + 0.5 * most, C.dust * (0.12 + 0.28 * most), "hard")
		end
	end
	if most > 0.1 and t > X.feltT and t > (Cam.felt or 0) then X.feltT = t + 0.1; rumble(0.12, 0.04 + 0.12 * most) end
end
local function edge(s, dir)
	local g, was = L.ground or 99, X.ground
	X.ground = g
	if was and math.abs(dir[3]) < 0.4 and math.abs(was - g) > 6 and math.min(was, g) < 4 then past("the edge of a roof", math.max(math.min(was, g), 0.5), s, dir, { 0, 0, -1 }) end
end

local roof = { hits = 0, miss = 0 }
local function out()
	if X.under == "tunnel" then
		loopStop(X.hum)
		X.hum = nil
		ride("boom", 0.35, { 0, 0, 1 })
		say("near: out of the tunnel after %.1f s", now() - X.underT)
	end
	X.under = nil
end
local function above(t, s, dir)
	local a = along(L.p, dir, s * AHEAD)
	local q, n, d = ray(a, { a[1], a[2], a[3] + C.roof }, 1)
	if not q or n[3] > -0.3 then
		roof.hits, roof.miss = 0, roof.miss + 1
		if roof.miss > 1 and X.under then out() end
		return 1
	end
	roof.hits, roof.miss, roof.d = roof.hits + 1, 0, d
	if X.under ~= "tunnel" and roof.hits > 1 and X[-1].far and X[1].far then
		X.under, X.underT = "tunnel", t
		X.hum = X.hum or loopStart("tunnel", C.hum)
		say("near: into a tunnel at %.0f m/s, the roof %.1f m up", s, d)
	elseif not X.under then
		X.under, X.underT = "roof", t
		if t - X.hoodT > 0.5 then
			X.hoodT = t
			ride("shove", 0.45 * clamp(s / 150, 0.4, 1), { 0, 0, 2 }, scale(dir, -math.min(s, 60)))
			if t > (Cam.felt or 0) then rumble(0.08, 0.2) end
			say("near: under a roof, %.1f m up at %.0f m/s", d, s)
		end
	end
	return 1
end
local function inside(t, s, dir, dt)
	X.shut = X.shut + ((X.under == "tunnel" and 1 or 0) - X.shut) * ease(X.under and 6 or 12, dt)
	if X.hum then X.hum.level = clamp(0.12 + s / 260, 0.12, 1) end
	if X.under == "tunnel" and t > X.dripT and Fx.room(1) == 1 then
		X.dripT = t + 0.1
		local p = along(L.p, dir, s * (AHEAD + 0.05 * math.random()))
		p[1], p[2], p[3] = p[1] + 2 * math.random() - 1, p[2] + 2 * math.random() - 1, p[3] + (roof.d or 3) - 0.3
		Fx.marks.dust(p, 0.5, 0.3 * C.dust, "hard")
	end
end

local function leaf(kind, q, size, secs, dir)
	local s = Fx.source(kind, q, size, secs, yawOf(dir))
	if X.told[kind] == nil then X.told[kind] = true; say("near: leaves ask for %s: %s", kind, s and "it runs" or "not there") end
	if not s then return end
	local t0 = now()
	s.turn = yawOf(dir)
	s.path = function(t) local u = t - t0; return { q[1] + dir[1] * 6 * u, q[2] + dir[2] * 6 * u, q[3] - 0.7 * u * u } end
end
local function rustle(q, s, dir, to)
	local k = clamp(s / 150, 0.35, 1)
	leaf("ent_amb_wind_leaves", q, 1, 1.1, dir)
	leaf("veh_air_downwash_foliage", q, 0.4 + 0.4 * k, 0.45, dir)
	Fx.gust(16, 1)
	ride("leaves", C.leaf_loud * k, scale(to, 1.5), scale(dir, -math.min(s, 60)))
	if now() > (Cam.felt or 0) then rumble(0.07, 0.2 * k) end
end
local function leaves(t, s, dir, side)
	X.lane = X.lane % 4 + 1
	if t - X.leafT < 0.45 then return 0 end
	local to = X.lane == 1 and side or X.lane == 2 and scale(side, -1) or { 0, 0, X.lane == 3 and 1 or -1 }
	local a = along(along(L.p, dir, 0.8), to, 1.1)
	local q, _, d, e = ray(a, along(a, dir, s * 0.33 + 1), -1)
	if not q or e and Hit.mine[e] then return 1 end
	local _, _, hard = ray(a, along(q, dir, 0.6), 95)
	if hard and hard < d + 0.5 then return 2 end
	local w = waterUnder({ q[1], q[2], q[3] + 1 })
	if w and w < 0.4 then return 2 end
	X.leafT = t
	say("near: through leaves at %.0f m/s", s)
	local gen = X.gen
	Fx.after(math.max(0, d / s - AHEAD), function() if gen == X.gen then rustle(q, s, dir, to) end end)
	return 2
end

local WET, COVER = nil, {}
X.cloud, X.cover = 0, 0
local was, will, far = buffer.create(8), buffer.create(8), buffer.create(8)
local function weather(t)
	X.rainT = t + 1
	if not WET then
		WET = {}
		for name, much in pairs({ Drizzle = 0.35, Shower = 0.6, Shower_Clear = 0.5, Shower_Mixed = 0.6, Shower_MixedH = 0.7, Shower_Thin = 0.5, Shower_Thick = 0.7, HeavyShowerA = 1, HeavyShowerB = 1,
			Rain = 0.8, HeavyRain = 1, Thunder = 0.8, Thunder_Thick = 0.8, Thunder_Lightning = 0.8, Thunder_Storm = 1, Tropical_Storm = 1, Hurricane = 1 }) do
			WET[J(name)] = much
			for _, season in ipairs({ "", "_W", "_Sp", "_Su", "_Au" }) do WET[J("AM_" .. name .. season)] = much end
		end
		WET[J("THUNDERSTORM")] = 1
		for name, much in pairs({ scattered_clouds = 0.5, scattered_cool_clouds = 0.5, mixed = 0.6, clouds = 0.7, mixed_heavy = 0.85, overcast_light = 0.8, overcast_bright = 0.9, overcast = 1, convection = 0.8 }) do
			for _, cool in ipairs({ "", "_cool" }) do
				for _, season in ipairs({ "", "_w", "_sp", "_su", "_au" }) do COVER[J("am_" .. name .. cool .. season)] = much end
			end
		end
		COVER[J("CLOUDS")], COVER[J("OVERCASTDARK")] = 0.7, 1
	end
	local level = call("MISC::GET_RAIN_LEVEL", "->f32") or 0
	for _, b in ipairs({ was, will, far }) do buffer.fill(b, 0, 0) end
	call("MISC::GET_CURR_WEATHER_STATE", "buf,buf,buf->", was, will, far)
	local a, b = buffer.readu32(was, 0), buffer.readu32(will, 0)
	local wet = (WET[a] or 0) + ((WET[b] or 0) - (WET[a] or 0)) * clamp(buffer.readf32(far, 0), 0, 1)
	local rain = math.max(level > 0.15 and math.min(level, 1) or 0, wet > 0.1 and wet or 0)
	if (rain > 0) ~= (X.rain > 0) then say("near: rain %.2f, the level says %.2f, the weather is 0x%08X going to 0x%08X", rain, level, a, b) end
	X.rain = rain
	X.cover = (COVER[a] or WET[a] and 0.9 or 0) + ((COVER[b] or WET[b] and 0.9 or 0) - (COVER[a] or WET[a] and 0.9 or 0)) * clamp(buffer.readf32(far, 0), 0, 1)
end
local function clouds(t)
	local z = L.p[3]
	local k = X.cover * smooth((z - 420) / 80) * (1 - smooth((z - 1050) / 350))
	if (k > 0.2) ~= (X.cloud > 0.2) then say("near: %s the height of the clouds, %.0f m, they fill %.2f of the sky", k > 0.2 and "in" or "out of", z, X.cover); if k > 0.2 then rumble(0.15, 0.25) end end
	X.cloud = k
end
local function spray(t, s, dir, side)
	local wet = math.max(X.rain, X.cloud)
	if wet <= 0.05 or X.under or s < C.from then return end
	X.wetT, X.wetDir = t, dir
	if t < (X.mistT or 0) or Fx.room(2) < 2 then return end
	X.mistT = t + 0.04
	local k = clamp((s - C.from) / (C.full - C.from), 0, 1)
	for sign = -1, 1, 2 do
		local p = along(along(L.p, dir, s * 0.016), side, sign * (0.3 + 0.1 * math.random()))
		dust(p, 0.3 + 0.3 * k, 1, (0.07 + 0.1 * k) * wet * C.mist)
	end
end
local function shed(t, s)
	if s > 12 or t - X.wetT > 1.5 then return end
	X.wetT = -9
	local gen, d = X.gen, X.wetDir
	for i = 1, 3 do Fx.after(0.05 * i, function()
		if gen == X.gen and L.on and Fx.room(1) == 1 then dust(along(L.p, d, 0.4 + 0.5 * i), 0.3 + 0.12 * i, 1, (0.2 - 0.04 * i) * math.max(X.rain, X.cloud, 0.3) * C.mist) end
	end) end
	say("near: the rain flies off them")
end

local JOBS = { { f = wall(-1), rays = 1, every = 0.05, t = 0 }, { f = wall(1), rays = 1, every = 0.05, t = 0 }, { f = above, rays = 1, every = 0.06, t = 0 }, { f = leaves, rays = 2, every = 0.08, t = 0 } }
local function still()
	if X.hum then loopStop(X.hum) end
	X.hum, X.under = nil, nil
	for sign = -1, 1, 2 do X[sign].since, X[sign].far = nil, nil end
	roof.hits, roof.miss, X.wall, X.shut, X.ground, X.cloud = 0, 0, 0, 0, nil, 0
end
X.tick, X.tell = street.timed("near", function(dt)
	local t, s = now(), street.flies()
	if X.wetT > 0 then shed(t, s) end
	if s < C.leaves_from then
		if X.on then X.on = false; still() end
		return false
	end
	X.on = true
	local dir = scale(L.v, 1 / s)
	local side = math.abs(dir[3]) < 0.95 and unit({ dir[2], -dir[1], 0 }) or { L.f[2], -L.f[1], 0 }
	local left = street.asked and 0 or 2
	for _ = 1, #JOBS do
		local o = JOBS[X.turn]
		if t >= o.t then
			if o.rays > left then break end
			left = left - o.f(t, s, dir, side)
			o.t = t + o.every
		end
		X.turn = X.turn % #JOBS + 1
	end
	edge(s, dir)
	for _, o in ipairs(street.passed) do
		if o.d < C.reach + 2 then past(o.car and "a car" or "somebody", math.max(o.d - (o.car and 1.5 or 0.3), 0), s, dir, { o.x, o.y, 0 }, o.car and 1 or 0.5) end
	end
	stream(t, s, dir, dt)
	inside(t, s, dir, dt)
	if L.wind then L.wind.level = math.min((L.wind.level or 1) * (1 + C.wind * X.wall) * (1 - 0.45 * X.shut), 1.45) end
	if t > X.rainT and s >= C.from then weather(t) end
	clouds(t)
	spray(t, s, dir, side)
	return true
end)
X.off = function()
	X.gen, X.on, X.rides, X.wetT = X.gen + 1, false, {}, -9
	X.tell()
	still()
end
return X
end
end)(),
armed = (function()
return function(E)
local call, now, log, clamp, smooth, len, minus, dot = E.call, E.now, E.log, E.clamp, E.smooth, E.len, E.minus, E.dot
local L, BTN, Anim = E.L, E.BTN, E.Anim
local C = E.CFG.arms
local X = { on = false, k = 0, useT = -9, said = 0, fell = 0, emptyT = -9, askT = -9, wheelT = -9, openT = -9, endT = -9 }
local FAST = L.state.HANDS
local FIST = 0x5595784F

local HANG = {
	{ "skel_r_foot", -22, 3, 0.9 }, { "skel_r_toe0", 9, 3, 1.2 }, { "skel_l_foot", -26, 3, 4.3 }, { "skel_l_toe0", 11, 3, 4.6 },
}

local function yes(name) return call(name, "h->b", E.me()) == true end
local function say(...) X.said = X.said + 1; if X.said <= 60 then log("arms: " .. string.format(...)) end end
local function lt() return E.pad("LT") or E.vk(2) end
local function rt() return E.pad("RT") or E.vk(1) end
local function wheel() return E.key("TAB") or E.pad("LB") and not L.on end
local function number() for i = 0x31, 0x39 do if E.vk(i) then return true end end return false end

local function armed() return call("WEAPON::IS_PED_ARMED", "h,i32->b", E.me(), 7) == true end
local function chosen() return call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", E.me()) or 0 end
local function fist()
	local h = call("WEAPON::_GET_DEFAULT_UNARMED_WEAPON_HASH", "h->u32", E.me())
	return h and h ~= 0 and h or FIST
end
local function thing()
	local e = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", E.me(), 0)
	return e and E.exists(e) and e or nil
end
local function take(what, atOnce) call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", E.me(), what, atOnce, 0, false, false, 0) end

local function show()
	if X.hid and E.exists(X.hid) then call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", X.hid, true) end
	X.hid, X.goneT = nil, nil
end
local function hide()
	local e = thing()
	if not e then return end
	if X.hid and X.hid ~= e then show() end
	X.hid, X.goneT = e, nil
	call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false)
end
local function away(t)
	if thing() == X.hid then
		X.goneT = nil
		if not L.on and (chosen() ~= fist() or t - X.endT > 1) then show() end
		return
	end
	X.goneT = X.goneT or t
	if t - X.goneT > 0.15 then show() end
end

local function put(t)
	local was, hand = chosen(), fist()
	if was ~= 0 and was ~= hand then X.had = { w = was, me = E.me() } end
	hide()
	take(hand, true)
	X.askT = t
	return was
end

X.empty = function(why)
	if not L.on or not (BTN.gun or armed()) then return end
	local t = now()
	local was = put(t)
	X.emptyT, X.fromT = t, X.on and t or nil
	X.on, X.view = false, false
	BTN.gun = false
	BTN.gate = true
	L.rights.fresh()
	say("%s: the hands, weapon %08X is put away%s", why or L.state.at, was, armed() and ", the game needs a moment for it" or "")
end
X.look = function()
	local t, gun = now(), armed()
	if X.hid then away(t) end
	if gun and not BTN.gun then
		local ours = L.on and t - (L.rights.lbT or -9) < 1.2 and t - X.wheelT > 1.5
		if ours and not X.oursT then X.oursT = t; say("LB in the air: the game took out %08X, away with it", chosen()) elseif not ours then X.oursT = nil end
		if FAST[L.state.at] or ours or t - X.emptyT < 1.5 and X.wheelT < X.emptyT then
			hide()
			local had = X.had
			if t - X.askT > 0.1 then put(t) end
			if ours then X.had = had end
			if FAST[L.state.at] then X.emptyT = t end
			gun = false
		else X.had = nil end
	end
	if gun and X.hid then show() end
	if gun == (BTN.gun or false) then return end
	BTN.gun = gun
	L.rights.fresh()
	BTN.gate = not gun
	log("powers: " .. (gun and "a weapon in the hands, LT RT RB are its own" or "bare hands, LT RT RB are the powers'"))
end
X.bare = function()
	local is = chosen()
	return not armed() and (is == fist() or is == 0 and not thing())
end
X.keeps = function() return BTN.gun == true and L.on end

local limbs = {}
for i, o in ipairs(HANG) do limbs[i] = { bone = o[1], rot = { x = 0, y = 0, z = 0, w = 1 } } end
local function clear()
	if X.posed then pcall(vise.anim.pose.clear, X.posed) end
	X.posed = nil
end
local function pose(t)
	if X.k <= 0.001 or t < (X.badT or -9) then if X.posed then clear() end return end
	for i, o in ipairs(HANG) do
		local a = math.rad(o[2] + o[3] * math.sin(t * 1.15 + o[4])) / 2
		local q = limbs[i].rot
		q.x, q.y, q.z, q.w = 0, 0, math.sin(a), math.cos(a)
	end
	local me = E.me()
	if X.posed and X.posed ~= me then clear() end
	local ok, did, why = pcall(vise.anim.pose.set_many, me, limbs, { weight = smooth(X.k), additive = true, ttl_ms = 1500 })
	X.posed = me
	if not ok or did == false then X.badT = t + 5; clear(); log("arms: the feet do not hang (" .. tostring(ok and why or did) .. ")") end
end
local function check(t)
	if not (X.on and BTN.gun and lt()) then X.ltT = t; return end
	if t - (X.ltT or t) > 0.7 and X.told ~= X.ltT then
		X.told = X.ltT
		say("LT held for 0.7 s: aiming %s, free aim %s, its camera %s, falling %s, %.0f m/s", tostring(yes("PED::_IS_PED_AIMING")), tostring(call("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", call("PLAYER::PLAYER_ID", "->i32") or 0) == true),
			tostring(call("CAMERA::IS_AIM_CAM_ACTIVE", "->b") == true), tostring(yes("PED::IS_PED_FALLING")), len(L.v))
	end
end

X.tick = function(dt)
	local t, gun = now(), BTN.gun
	local l, r = gun and lt(), gun and rt()
	local w = wheel() and (gun or not (Anim.cast or L.eyes.o or L.has or L.clap))
	X.lbT = w and (X.lbT or t) or nil
	w = w and t - X.lbT > 0.05
	if wheel() or number() then
		if t - X.wheelT > 0.1 then X.wheelG = gun end
		X.wheelT = t
	end
	if w and L.hero and not (L.hero.wall or L.hero.strike) then E.heroOff("brake"); say("the wheel: out of the fast flight") end
	if w then X.openT, X.had = t, nil end
	X.wheel = w
	local swap = not wheel() and not Anim.cast and not lt() and not rt() and (t - X.openT < 0.3 or X.wheelG and t - X.wheelT < C.draw)
	local on = (L.state.at == "hover" and (gun or w or swap) or gun and L.down ~= nil and L.down.armed) and true or false
	if on and not X.on then say("the game has the body: %s", gun and "a weapon in the hands" or w and "the wheel" or "the weapon is put away")
	elseif X.on and not on then X.fromT = t end
	X.on = on
	if on and gun and not L.down and len(L.v) > C.fast then X.empty("fast up or down"); return end
	if l or r then X.useT = t end
	X.view = on and (w or l or r or gun and t - X.useT < 0.5)
	X.k = clamp(X.k + (on and not L.down and dt / 0.25 or -dt / (Anim.body and 0.08 or 0.12)), 0, 1)
	if on and (l or r or yes("PED::IS_PED_SHOOTING")) then L.world.ownT = t end
	pose(t)
	if w and X.asked ~= X.lbT and t - X.lbT > 0.6 then
		X.asked = X.lbT
		say("LB held for 0.6 s: may choose a weapon %s, our camera %s", tostring(call("0x1DCC2C16FEAFF6BF", "h,i32->b", E.me(), 0) ~= true), E.Cam.id and "on" or "off")
	end
	check(t)
end
X.has = function()
	if not X.on then return false end
	if Anim.body and now() - Anim.body.t0 > 0.06 then E.bodyStop(0.25) end
	return true
end
X.falls = function()
	if not X.on or not BTN.gun then return end
	X.fell = X.fell + 1
	say("the game began to fall while it had the body, %d", X.fell)
	if X.fell == 3 then X.empty("it does not let them hang") end
end
X.strikes = function() return X.on and rt() and not (E.pad("B") or E.pad("X") or E.pad("Y") or E.pad("A") or E.key("F") or E.key("Z") or E.key("SPACE") or E.vk(0xA2)) end
Anim.mix.game = function()
	if not X.fromT or now() - X.fromT > 0.5 then return nil end
	local root, out = E.bone(E.me(), "SKEL_ROOT"), {}
	local x, y, z = E.axes(true)
	for _, n in ipairs({ "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_L_Foot", "SKEL_R_Foot" }) do
		local p = root and E.bone(E.me(), n)
		if not p then return nil end
		local d = minus(p, root)
		for _, a in ipairs({ x, y, z }) do out[#out + 1] = 100 * dot(d, a) end
	end
	return out
end

local function back(t)
	local o = X.had
	if not o or L.on then return end
	local why = L.rights.away()
	local led = why == "the game leads"
	if led then o.ledT = o.ledT or t end
	if o.me ~= E.me() or why == "dead" or why == "cutscene" or why == "faded out" or led and t - o.ledT > 3 or wheel() or number()
		or call("PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", E.me(), true) == true then
		X.had = nil
		say("weapon %08X stays away: %s", o.w, why or "their own choice, or arrested")
		return
	end
	if why or L.busy() or t < math.max(Anim.home or 0, X.endT + 0.1) then return end
	if o.t then
		if thing() then X.had = nil; say("weapon %08X is back in the hand", o.w)
		elseif t - o.t > 0.8 then take(o.w, true); X.had = nil; say("weapon %08X is put into the hand", o.w) end
		return
	end
	local is = chosen()
	if is ~= 0 and is ~= fist() then X.had = nil; return end
	if call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", E.me(), o.w, 0, false) ~= true then X.had = nil; say("weapon %08X is no longer theirs", o.w); return end
	o.t = t
	take(o.w, false)
end
X.rest = function(dt)
	local t = now()
	if X.hid then away(t) end
	if X.posed then X.k = math.max(0, X.k - dt / 0.2); pose(t) end
	back(t)
end
X.fresh = function()
	X.fell, X.badT, X.on, X.view, X.emptyT, X.wheelT, X.openT = 0, nil, false, false, -9, -9, -9
	X.lbT, X.wheelG, X.wheel = nil, nil, nil
	BTN.gun = armed()
	if BTN.gun then X.had = nil elseif X.had then X.had.t, X.had.ledT = nil, nil end
end
X.forget = function() X.had = nil end
X.off = function(why, soft)
	X.on, X.view, X.wheel, X.lbT, X.fromT, X.endT = false, false, nil, nil, nil, now()
	if soft then return end
	X.k = 0
	clear()
	show()
	if why == "script unloaded" and X.had and X.had.me == E.me() and L.rights.away() == nil then take(X.had.w, false); X.had = nil end
end
return X
end
end)(),
street = (function()
return function(E)
local call, now, J, note = E.call, E.now, E.J, E.note
local len, clamp, exists, coords, velocity, push = E.len, E.clamp, E.exists, E.coords, E.velocity, E.push
local L, Hit, Fx, Tk, Near = E.L, E.Hit, E.Fx, E.Tk, E.Near
local C = E.CFG.street
local MACH = 340
local READ, KEEP, WIDE = 24, 90, 65
local X = { cars = {}, peds = {}, passed = {}, met = {}, drove = {}, plain = {}, autos = {}, kind = 2, gen = 0, nextT = 0, crowdT = 0, crowd = 0, brakes = 0, brakeT = -9, storyT = -99, lawT = 0, lookT = 0, tested = 0, went = 0, cries = 0 }

X.say = function(...)
	local s = string.format(...)
	note(s)
	if L.bench then L.bench.note(s) end
end
X.timed = function(name, f)
	local n, sum, top, lines = 0, 0, 0, 0
	local function tell()
		if n >= 60 and lines < 40 then
			local s = string.format("%s: %.2f ms on the average, %.2f at most, %d frames", name, sum / n, top, n)
			lines = lines + 1
			E.log(s)
			if L.bench then L.bench.note(s) end
		end
		n, sum, top = 0, 0, 0
	end
	return function(dt)
		local a = now()
		local busy = f(dt)
		if busy then
			local cost = (now() - a) * 1000
			n, sum, top = n + 1, sum + cost, math.max(top, cost)
		elseif n > 0 and not L.on then tell() end
	end, tell
end
X.flies = function()
	if not L.on or L.down or L.leave or L.wall then return 0 end
	return len(L.v)
end
local function later(wait, e, f)
	local gen = X.gen
	Fx.after(wait, function() if gen == X.gen and exists(e) and not Hit.mine[e] then f() end end)
end
local function story(t) return not X.seen or t - X.storyT < 5 end
local function cop(e) return call("PED::_IS_PED_A_COP", "h->b", e) == true end
local function auto(e)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	if not model then return false end
	if X.autos[model] == nil then X.autos[model] = call("VEHICLE::IS_THIS_MODEL_A_CAR", "u64->b", model) == true end
	return X.autos[model]
end
local function free(e)
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	if pop == 7 or pop == 8 or not auto(e) or Hit.saint(e) then return false end
	local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
	return not (d and exists(d) and cop(d))
end

local function look(t, s, d)
	X.nextT = t + 0.25
	X.kind = X.kind == 2 and 1 or 2
	local r, a = X.kind == 1 and clamp(40 + 0.2 * s, 48, 110) or clamp(15 + 0.25 * s, 28, 110), 0.35 * s
	X.scan = { list = Near.list({ L.p[1] + d[1] * a, L.p[2] + d[2] * a, L.p[3] + d[3] * a }, r, X.kind), i = 0, car = X.kind == 2, out = {} }
end
local function read(t, d)
	local o, me, p = X.scan, E.me(), L.p
	local left = READ
	while left > 0 do
		left, o.i = left - 1, o.i + 1
		local e = o.list[o.i]
		if not e then
			if o.car then X.cars = o.out else X.peds, X.seen = o.out, true end
			X.scan = nil
			return
		end
		local c = e ~= me and not Hit.mine[e] and coords(e)
		if c then
			local x, y, z = c[1] - p[1], c[2] - p[2], c[3] - p[3]
			local a = x * d[1] + y * d[2] + z * d[3]
			local off = x * x + y * y + z * z - a * a
			if a > 0 and off < WIDE * WIDE then
				if #o.out < KEEP then o.out[#o.out + 1] = { e = e, car = o.car, p = c, v = o.car and velocity(e) or nil, t = t, a = a } end
				if off < 1600 and (X.plain[e] or 0) < t then
					left = left - (o.car and 6 or 2)
					local his
					if o.car then his = Hit.saint(e) else his = not Hit.street(e) end
					if his then X.storyT = t else X.plain[e] = t + 10 end
				end
			end
		end
	end
end

local function brake(o, t, a)
	X.drove[o.e] = t + 15
	if t - X.brakeT > 3 then X.brakes = 0 end
	if X.brakes >= C.brake_most or len(o.v) < 3 then return end
	local k = Hit.sort(o.e)
	if not k or k.kind ~= "car" or not free(o.e) then return end
	local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", o.e, -1)
	if not d or not exists(d) or d == E.me() or call("ENTITY::IS_ENTITY_DEAD", "h->b", d) == true then return end
	X.brakes, X.brakeT = X.brakes + 1, t
	local horn = math.random() < C.horn
	later(0.2 + 0.3 * math.random(), o.e, function()
		if story(now()) or not exists(d) or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", o.e, -1) ~= d then return end
		if not X.stuck then call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", d, o.e, 27, math.floor(1000 * C.brake_time)) end
		if horn then later(0.25, o.e, function() call("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", o.e, 350 + math.floor(500 * math.random())) end) end
		X.say("street: a driver %s%s, seen at %.0f m", X.stuck and "wonders" or "brakes", horn and " and hoots" or "", a)
		if not X.stuck then later(C.brake_time + 4, o.e, function()
			X.tested = X.tested + 1
			if len(velocity(o.e)) > 1.5 then X.went = X.went + 1 end
			X.say("street: %d of %d drivers went on", X.went, X.tested)
			if X.tested >= 4 and X.went == 0 then X.stuck = true; X.say("street: braking leaves them standing, from now on only the horn") end
		end) end
	end)
end

local function stares(e) call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", e, E.me(), 0, 0, 0, J("default_shocked"), 2 + 1.5 * math.random(), 0, 4) end
local function fit(e)
	return call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) ~= true and call("PED::IS_PED_HUMAN", "h->b", e) == true and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true
		and call("PED::IS_PED_RAGDOLL", "h->b", e) ~= true and call("PED::IS_PED_FLEEING", "h->b", e) ~= true and call("WEAPON::IS_PED_ARMED", "h,i32->b", e, 7) ~= true
end
X.cop, X.free, X.fit = cop, free, fit
local function ducks(o, t, s, late)
	local d, e = o.d, o.e
	if X.law or L.crowd.busyIs(e) then return end
	if d > (late and C.wave_people or C.look) or not late and d > C.near and math.random() < 0.5 then return end
	if t > X.crowdT then X.crowdT, X.crowd = t + 0.4, 0 end
	Tk.seen_ = Tk.seen_ or {}
	if X.crowd >= C.people or (Tk.seen_[e] or 0) > t then return end
	local k = Hit.sort(e)
	if not k or k.kind ~= "ped" or k.story or cop(e) or not fit(e) then return end
	X.crowd, Tk.seen_[e] = X.crowd + 1, t + C.calm
	local seat = L.crowd.seated(e)
	local reels, low = s >= 214 and d < 3, late and d < 20 or s >= 102 and d < 5
	X.cries = X.cries + 1
	local cries = X.cries % 3 == 0 and d < 12
	local x, y = o.x, o.y
	later((late or 0) + 0.02 * d + 0.1 * math.random(), e, function()
		if X.law or not fit(e) then return end
		if story(now()) then return stares(e) end
		if cries then Tk.cry(e) end
		X.say("street: somebody %s, %.0f m off at %.0f m/s", reels and "reels" or low and "ducks" or "looks round", d, s)
		if seat or not (reels or low) then return stares(e) end
		if reels then push(e, { x * 1.4, y * 1.4, 0 }) end
		call("TASK::TASK_COWER", "h,i32,h,i32->", e, 1200, E.me(), 0)
		later(1.25 + 0.3 * math.random(), e, function()
			if X.law or not fit(e) then return end
			if d < 5 and not story(now()) and math.random() < 0.3 then call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", e, E.me(), 0, 0) elseif story(now()) then stares(e) else L.crowd.one("pass", e) end
		end)
	end)
end

X.boom = function(speed, k)
	if X.wave then X.over() end
	X.wave = { t = now(), k = k, cars = 0, alarms = 0, panes = 0 }
	X.say("street: the wall of air breaks at %.0f m/s, force %.2f", speed, k)
end
X.over = function()
	local w = X.wave
	X.wave = nil
	X.say("street: the wave rocked %d cars, %d alarms, %d with broken glass", w.cars, w.alarms, w.panes)
end
local function rocks(o, late, t)
	local w, e, d = X.wave, o.e, o.d
	if d > C.wave or w.cars >= C.wave_cars then return end
	local k = Hit.sort(e)
	if not k or k.kind ~= "car" or not free(e) then return end
	w.cars = w.cars + 1
	local g = w.k * clamp(1.1 - d / C.wave, 0.1, 1)
	local alarm, panes = false, 0
	if not story(t) and e ~= call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h") then
		local driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
		if w.alarms < C.alarms and not (driver and exists(driver)) then alarm, w.alarms = true, w.alarms + 1 end
		if w.panes < C.panes and d < C.glass then panes, w.panes = math.random(1, 3), w.panes + 1 end
	end
	local much, x, y = g * clamp(1500 / k.mass, 0.3, 1), o.x, o.y
	later(late, e, function()
		local c = coords(e)
		if c and Near.lets(c, 6) then
			call("PHYSICS::ACTIVATE_PHYSICS", "h->", e)
			push(e, { 0.4 * x * much, 0.4 * y * much, -1.6 * much })
		end
		if story(now()) then return end
		if alarm then
			call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", e, true)
			call("VEHICLE::START_VEHICLE_ALARM", "h->", e)
		end
		for _ = 1, panes do Hit.glass(e, math.random(0, 7)) end
	end)
end

local function shaken(o, t)
	local e = o.e
	if (X.drove[e] or 0) > t or story(t) or X.law or not free(e) or e == call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h") then return end
	local driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
	if driver and exists(driver) then return end
	X.drove[e] = t + 60
	push(e, { 0.35 * o.x, 0.35 * o.y, -0.5 })
	if t - (X.alarmT or -9) < 1.2 then return end
	X.alarmT = t
	call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", e, true)
	call("VEHICLE::START_VEHICLE_ALARM", "h->", e)
end

local function pass(list, t, s, d, low)
	local px, py, pz, dx, dy, dz = L.p[1], L.p[2], L.p[3], d[1], d[2], d[3]
	local asked = false
	for i = 1, #list do
		local o = list[i]
		local x, y, z = o.p[1] - px, o.p[2] - py, o.p[3] - pz
		if o.v then local u = t - o.t; x, y, z = x + o.v[1] * u, y + o.v[2] * u, z + o.v[3] * u end
		local a = x * dx + y * dy + z * dz
		if a <= 0 and o.a > 0 then
			if (X.met[o.e] or 0) < t then
				X.met[o.e] = t + 2
				local l = math.max(math.sqrt(x * x + y * y), 0.1)
				o.d, o.x, o.y = math.sqrt(math.max(x * x + y * y + z * z - a * a, 0)), x / l, y / l
				X.passed[#X.passed + 1] = o
			end
		elseif low and o.car and not asked and a > 0 and a < C.brake_far and (X.drove[o.e] or 0) < t and x * x + y * y + z * z < 1.33 * a * a then
			asked = true
			brake(o, t, a)
		end
		o.a = a
	end
end
local function forget(t)
	X.lookT = t + 10
	for _, list in ipairs({ X.met, X.drove, X.plain, Tk.seen_ or {} }) do
		for e, till in pairs(list) do if till < t then list[e] = nil end end
	end
end
X.tick, X.tell = X.timed("street", function()
	local t, s = now(), X.flies()
	X.asked = false
	if #X.passed > 0 then X.passed = {} end
	X.on = s >= (L.run and 9 or C.from)
	if X.wave and (s <= MACH or t - X.wave.t > 4) then X.over() end
	local high = math.min(L.ground or 99, L.water or 99)
	if not X.on or high > (s > 300 and 60 or 30) then
		if X.scan or X.seen then X.scan, X.cars, X.peds, X.seen, X.kind = nil, {}, {}, nil, 2 end
		return false
	end
	local d = { L.v[1] / s, L.v[2] / s, L.v[3] / s }
	if t > X.lookT then forget(t) end
	if t > X.lawT then X.lawT = t + 1; X.law = (call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", E.me()) or 0) > 0 end
	if X.scan then read(t, d) elseif t > X.nextT then X.asked = true; look(t, s, d) end
	pass(X.cars, t, s, d, high < C.brake_high and high == L.ground and not X.law and not story(t))
	pass(X.peds, t, s, d, false)
	local wave = X.wave and s > MACH and math.sqrt((s / MACH) ^ 2 - 1) / s or nil
	for _, o in ipairs(X.passed) do
		if o.car then if wave then rocks(o, o.d * wave, t) end
		else ducks(o, t, s, wave and o.d * wave) end
		if o.car and L.run and s > 45 and o.d < 5 then shaken(o, t) end
	end
	return true
end)
X.off = function()
	X.gen = X.gen + 1
	X.scan, X.cars, X.peds, X.passed, X.wave, X.on, X.nextT, X.seen, X.kind = nil, {}, {}, {}, nil, false, 0, nil, 2
	X.tell()
end
return X
end
end)(),
bench = (function()
return function(E)
local call, now, J, L, Pad = E.call, E.now, E.J, E.L, E.Pad
local X = { rows = {}, notes = {} }
local BONES = { "SKEL_Pelvis", "SKEL_Spine3", "SKEL_Head", "SKEL_L_UpperArm", "SKEL_L_Forearm", "SKEL_L_Hand", "SKEL_R_UpperArm", "SKEL_R_Forearm", "SKEL_R_Hand",
	"SKEL_L_Thigh", "SKEL_L_Calf", "SKEL_L_Foot", "SKEL_R_Thigh", "SKEL_R_Calf", "SKEL_R_Foot", "PH_R_Hand" }
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function control(name, v) call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, J(name), v) end
local function hex(e) return (string.gsub(e, ".", function(c) return string.format("%02x", string.byte(c)) end)) end
local function unhex(h) return (string.gsub(h, "%x%x", function(x) return string.char(tonumber(x, 16)) end)) end
local GAME = { A = "INPUT_JUMP", LS = "INPUT_SPRINT" }
local axis = Pad.axis
Pad.axis = function(n)
	local v = Pad.fake and Pad.fake[n]
	if v == true then return X.depth or 0.7 end
	return axis(n)
end
X.start = function(job)
	X.job, X.t0, X.rows, X.notes, X.n, X.yaw = job, now(), {}, {}, 0, job.yaw and math.rad(job.yaw) or nil
	X.frame = 0
	X.seen = {}
	for i, h in ipairs(job.watch or {}) do X.seen[i] = unhex(h) end
	if E.Hit and not X.street then
		X.street = E.Hit.street
		E.Hit.street = function(e)
			if X.job then for _, m in ipairs(X.seen) do if m == e then return true end end end
			return X.street(e)
		end
	end
	Pad.fake = {}
	return true
end
X.stop = function() X.job, Pad.fake = nil, nil end
X.put = function(p, yaw)
	local me = E.me()
	if L.on then L.move.lead("bench", { 0, 0, 0 }); L.p = { p[1], p[2], p[3] } end
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", me, p[1], p[2], p[3], false, false, true, -1.0)
	if not L.on then call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", me, 0, 0, 0) end
	if yaw then
		if L.on then L.yaw = math.rad(yaw) end
		call("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.rad(yaw))
	end
	return true
end
X.pace = function(k)
	Pad.pace(k)
	X.k = k < 1 and k or nil
	call("MISC::SET_TIME_SCALE", "f32->", k)
	return true
end
X.note = function(s) if X.job then X.notes[#X.notes + 1] = string.format("%.3f %s", now() - X.t0, s) end end
X.before = function()
	local o = X.job
	if X.k and Pad.real() - (X.askT or 0) > 60 then X.pace(1) end
	if X.k then call("MISC::SET_TIME_SCALE", "f32->", X.k) end
	L.frame.deep(o ~= nil)
	if not o then return end
	local t, f = now() - X.t0, {}
	if t > o.len then X.stop(); X.done = true; return end
	X.done = false
	for _, k in ipairs(o.keys or {}) do if t >= k[2] and t < k[3] then f[k[1]] = true end end
	for _, s in ipairs(o.stick or {}) do if t >= s[1] and t < s[2] then f.LX, f.LY = s[3], s[4] end end
	X.depth = nil
	for _, d in ipairs(o.deep or {}) do if t >= d[1] and t < d[2] then X.depth = d[3] end end
	Pad.fake = f
	if f.LX or f.LY then control("INPUT_MOVE_LR", f.LX or 0); control("INPUT_MOVE_UD", -(f.LY or 0)) end
	for key, name in pairs(o.game or GAME) do if f[key] then control(name, 1) end end
	local rx, _, rz = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if rz then
		X.yaw = X.yaw or rz
		for _, w in ipairs(o.at or {}) do
			local x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
			if x and t >= w[1] and t < w[2] then
				local dx, dy, dz = w[3] - x, w[4] - y, w[5] - z
				control("INPUT_LOOK_LR", math.max(-1, math.min(1, -4 * wrap(math.atan2(-dx, dy) - rz))))
				control("INPUT_LOOK_UD", math.max(-1, math.min(1, -4 * (math.atan2(dz, math.sqrt(dx * dx + dy * dy)) - rx))))
			end
		end
		for _, w in ipairs(o.look or {}) do
			if t >= w[1] and t < w[2] then
				local dy, dp = wrap(X.yaw + math.rad(w[3]) - rz), math.rad(w[4] or 0) - rx
				control("INPUT_LOOK_LR", math.max(-1, math.min(1, -(w[5] or 3) * dy)))
				control("INPUT_LOOK_UD", math.max(-1, math.min(1, -(w[5] or 3) * dp)))
			end
		end
	end
end
X.after = function(dt, cost, parts)
	local o = X.job
	if not o or #X.rows >= 9000 then return end
	X.frame = X.frame + 1
	if o.every and X.frame % o.every ~= 0 then return end
	local me = E.me()
	local p = { call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true) }
	if not p[1] then return end
	local v = { call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", me, -1) }
	local c = { call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3") }
	local r = { call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2) }
	local out = { string.format("%.4f|%.4f|%.2f|%s|%s|%s", now() - X.t0, dt, cost * 1000, E.state(), E.clip(), E.more()),
		string.format("%.3f,%.3f,%.3f", p[1], p[2], p[3]), string.format("%.2f,%.2f,%.2f", v[1] or 0, v[2] or 0, v[3] or 0),
		string.format("%.3f,%.3f,%.3f,%.4f,%.4f,%.4f", c[1] or 0, c[2] or 0, c[3] or 0, r[1] or 0, r[2] or 0, r[3] or 0) }
	local b = {}
	for i, n in ipairs(BONES) do
		local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", me, E.tag(n), 0, 0, 0)
		b[i] = x and string.format("%.3f,%.3f,%.3f", x - p[1], y - p[2], z - p[3]) or "0,0,0"
	end
	out[#out + 1] = table.concat(b, ";")
	local h = {}
	for i, e in ipairs(E.held()) do
		if i > 4 then break end
		local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
		if x then h[#h + 1] = string.format("%.2f,%.2f,%.2f", x - p[1], y - p[2], z - p[3]) end
	end
	out[#out + 1] = table.concat(h, ";")
	out[#out + 1] = X.more(me, o, p)
	out[#out + 1] = parts or ""
	X.rows[#X.rows + 1] = table.concat(out, "|")
end
local function v3(v) return v and string.format("%.3f,%.3f,%.3f", v[1] or 0, v[2] or 0, v[3] or 0) or nil end
X.more = function(me, o, at_)
	local m = {}
	local function put(k, v) if v ~= nil then m[#m + 1] = k .. "=" .. (v == true and "1" or v == false and "0" or tostring(v)) end end
	if L.on then put("lp", v3(L.p)); put("lv", v3(L.v)); put("la", v3(L.a)); put("yaw", L.yaw and string.format("%.3f", L.yaw)) end
	put("gear", L.hero and L.hero.gear)
	put("wall", L.wall and (L.wall.kind or "yes"))
	if L.hero then put("flow", L.hero.flow and string.format("%.1f", L.hero.flow)); put("slide", L.hero.slide and string.format("%.1f", L.hero.slide)) end
	put("hand", L.seize and L.seize.o and L.seize.o.at); put("lift", L.haul and L.haul.o and (L.haul.o.at .. (L.haul.o.upT and "+" or "")))
	local held = L.seize and L.seize.o
	if held then put("save", type(held.save) == "table" and held.save.why or nil); put("his", held.m.hung and held.m.hung.c and held.m.hung.c.id or nil) end
	if L.crush and L.crush.on then put("crush", "1") end
	if L.hero then
		local h, w = L.hero, {}
		for k, v in pairs({ has = L.has or false, slam = L.slam or false, stun = L.stun or false, sink = L.sink or false, toss = L.toss or false, deep = L.deep.on or false, view = L.arms.view or false,
			speed0 = h.speed0 or false, facade = h.facade or false, edge = h.edge or false, rear = h.rear or false, seize = L.seize.o or false, haul = L.haul.o or false, eyes = L.eyes.o or false, clap = L.clap or false,
			force = L.force.open or false, shield = L.shield.busy() }) do if v then w[#w + 1] = k end end
		table.sort(w)
		put("tied", #w > 0 and table.concat(w, "+") or nil)
	end
	put("vis", call("ENTITY::IS_ENTITY_VISIBLE", "h->b", me)); put("cold", call("ENTITY::GET_ENTITY_COLLISION_DISABLED", "h->b", me)); put("ice", call("ENTITY::_IS_ENTITY_FROZEN", "h->b", me))
	put("limp", call("PED::IS_PED_RAGDOLL", "h->b", me)); put("hp", call("ENTITY::GET_ENTITY_HEALTH", "h->i32", me)); put("sky", call("ENTITY::IS_ENTITY_IN_AIR", "h->b", me)); put("wet", call("ENTITY::IS_ENTITY_IN_WATER", "h->b", me))
	if o.boom then put("boom", call("FIRE::IS_EXPLOSION_IN_SPHERE", "i32,v3,f32->b", -1, o.boom[1], o.boom[2], o.boom[3], o.boom[4])) end
	local X_ = L.eyes
	if X_ and (X_.o or (X_.k or 0) > 0.01) then
		put("beam", string.format("%.2f", X_.k or 0)); put("lit", string.format("%.2f", X_.lit or 0)); put("off", X_.off_ and string.format("%.1f", X_.off_)); put("what", X_.what); if X_.last and X_.last.dir then put("bd", v3(X_.last.dir)) end
		if X_.last then put("far", string.format("%.1f", X_.last.far or 0)); put("spot", v3(X_.last.p)) end
	end
	local gun = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", me, 0)
	put("sel", string.format("%08X", call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", me) or 0))
	put("aim", call("PED::_IS_PED_AIMING", "h->b", me))
	if gun and gun ~= string.rep("\0", 16) then
		local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", gun, true)
		if x then put("gun", v3({ x - at_[1], y - at_[2], z - at_[3] })); put("gunvis", call("ENTITY::IS_ENTITY_VISIBLE", "h->b", gun)) end
	end
	if o.game then
		local dead = {}
		for key, name in pairs(o.game) do if Pad.fake and Pad.fake[key] and call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, J(name)) ~= true then dead[#dead + 1] = key end end
		put("dead", #dead > 0 and table.concat(dead, "+") or nil)
	end
	if E.loops then put("loops", E.loops()) end
	for i, e in ipairs(X.seen) do
		if call("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true then
			local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
			local a, b, c = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, -1)
			local rx, ry, rz = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
			put("w" .. i, string.format("%.3f,%.3f,%.3f,%.2f,%.2f,%.2f,%d,%d,%d,%d,%.4f,%.4f,%.4f", x or 0, y or 0, z or 0, a or 0, b or 0, c or 0, call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e) or -1,
				call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true and 1 or 0, call("PED::IS_PED_RAGDOLL", "h->b", e) == true and 1 or 0, call("FIRE::IS_ENTITY_ON_FIRE", "h->b", e) == true and 1 or 0, rx or 0, ry or 0, rz or 0))
		else put("w" .. i, "gone") end
	end
	return table.concat(m, ";")
end
X.cab = function(e)
	local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
	if not d or call("ENTITY::DOES_ENTITY_EXIST", "h->b", d) ~= true then return "nobody" end
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	local lo, hi = buffer.create(32), buffer.create(32)
	call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, lo, hi)
	local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
	local a, b, c = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
	local u, v, w = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", d, E.tag("SKEL_Pelvis"), 0, 0, 0)
	if not (x and a and u) then return "no numbers" end
	local sa, ca, sb, cb, sc, cc = math.sin(a), math.cos(a), math.sin(b), math.cos(b), math.sin(c), math.cos(c)
	local f, r = { -sc * ca, cc * ca, sa }, { cc * cb - sc * sa * sb, sc * cb + cc * sa * sb, -ca * sb }
	local up = { r[2] * f[3] - r[3] * f[2], r[3] * f[1] - r[1] * f[3], r[1] * f[2] - r[2] * f[1] }
	local q, out = { u - x, v - y, w - z }, { model = tostring(model), half = {}, at = {}, share = {} }
	for i, ax in ipairs({ r, f, up }) do
		local p, n, m = q[1] * ax[1] + q[2] * ax[2] + q[3] * ax[3], buffer.readf32(lo, i * 4 - 4), buffer.readf32(hi, i * 4 - 4)
		out.half[i], out.at[i], out.share[i] = math.floor((m - n) * 50 + 0.5) / 100, math.floor(p * 100 + 0.5) / 100, math.floor((p - (m + n) / 2) / math.max((m - n) / 2, 0.01) * 100 + 0.5) / 100
	end
	return out
end
X.ask = function(what, a, b)
	X.askT = Pad.real()
	if what == "start" then return X.start(a)
	elseif what == "stop" then X.stop(); return true
	elseif what == "pace" then return X.pace(a)
	elseif what == "state" then return { state = E.state(), clip = E.clip(), more = E.more(), busy = X.job ~= nil, t = now() - (X.t0 or 0), rows = #X.rows, notes = X.notes, held = #E.held(), on = L.on == true, me = E.me() and hex(E.me()) }
	elseif what == "put" then return X.put(a, b)
	elseif what == "dent" then
		local c = L.crush and L.crush.C
		if c and a then c.dent, L.crush.said = a, 0 end
		return c and c.dent
	elseif what == "cab" then return X.cab(unhex(a))
	elseif what == "cost" then return E.cost()
	elseif what == "rows" then
		local out = {}
		local size = 0
		for i = a, math.min(b, #X.rows) do
			size = size + #X.rows[i]
			if i > a and size > 14000 then break end
			out[#out + 1] = X.rows[i]
		end
		return table.concat(out, "\n")
	end
	return "?"
end
X.off = function() if X.street then E.Hit.street, X.street = X.street, nil end; X.job, Pad.fake = nil, nil; if X.k then X.pace(1) end; pcall(vise.exports.revoke, "control_powers.bench") end
pcall(vise.exports.provide, "control_powers.bench", X.ask)
return X
end
end)(),
poise = (function()
return function(E)
local CFG, L, len, clamp, dot, unit, log, Anim, Near, me, exists = E.CFG, E.L, E.len, E.clamp, E.dot, E.unit, E.log, E.Anim, E.Near, E.me, E.exists
local isPed, call, coords, minus, flat, ray, along, scale, sound = E.isPed, E.call, E.coords, E.minus, E.flat, E.ray, E.along, E.scale, E.sound
local rumble, act, bodyBusy, bodyIs, bodyAge, now, shake, smooth, mix = E.rumble, E.act, E.bodyBusy, E.bodyIs, E.bodyAge, E.now, E.shake, E.smooth, E.mix
local Hit = E.Hit

local C = CFG.poise
local PALMIN, PALM, BRUSH = { l = "palminl", r = "palminr" }, { l = "palml", r = "palmr" }, { l = "brushl", r = "brushr" }
local X = { t = -9, hitT = -9, burstT = -9, n = 0, actT = -9, swayT = -9, feltT = -9, brushT = -9, nextT = -9, listT = -9, seenT = -9, list = {} }

local function side() return { L.f[2], -L.f[1], 0 } end
local function rests() return len(L.ip or { 0, 0, 0 }) < 0.3 and len(L.v) < 4 end
local function rock(push, k)
	L.av[1] = clamp(L.av[1] + dot(push, L.f) * k, -3, 3)
	L.av[2] = clamp(L.av[2] + dot(push, side()) * k, -3, 3)
end

local cases, told = {}, 0
local WHERE = { "ahead", "behind", "the right", "the left", "above", "below" }
local function whence(to)
	local a, b, c = dot(to, L.f), dot(to, side()), to[3]
	if math.abs(c) > math.max(math.abs(a), math.abs(b)) then return WHERE[c > 0 and 5 or 6] end
	if math.abs(a) > math.abs(b) then return WHERE[a > 0 and 1 or 2] end
	return WHERE[b > 0 and 3 or 4]
end
local function open(kind, t, o)
	o.t0, o.v0, o.low, o.hand, o.dir, o.clips = t, len(L.v), len(L.v), 0, unit(L.v), {}
	cases[kind] = o
	return o
end
local function close(kind, t)
	local o = cases[kind]
	cases[kind] = nil
	told = told + 1
	if not o or told > 150 then return end
	log(string.format("check: %s, %s, %.2f s, clips %s, speed %.0f > %.0f (least %.0f), the hand at most %.0f cm in a frame", kind, o.say(o), t - o.t0,
		#o.clips > 0 and table.concat(o.clips, " ") or "none", o.v0, len(L.v), o.low, o.hand * 100))
end
local function follow(t)
	local clip = Anim.body and Anim.body.c.id
	for kind, o in pairs(cases) do
		o.hand, o.low = math.max(o.hand, L.handStep or 0), math.min(o.low, len(L.v))
		if clip and clip ~= o.clip and #o.clips < 12 then o.clip = clip; o.clips[#o.clips + 1] = clip end
		if o.over(o, t) then close(kind, t) end
	end
end

local function aims(t)
	if t > X.listT then
		X.listT = t + (t - X.hitT < 6 and 0.6 or 1.3)
		X.scan = { list = Near.list(L.p, C.far, 1), i = 0, out = {} }
	end
	local s = X.scan
	if s then
		for _ = 1, 30 do
			s.i = s.i + 1
			local e = s.list[s.i]
			if not e or s.i > 90 or #s.out >= 12 then X.list, X.scan = s.out, nil; break end
			if e ~= me() and exists(e) and isPed(e) and call("WEAPON::IS_PED_ARMED", "h,i32->b", e, 7) == true then s.out[#s.out + 1] = e end
		end
	end
	local near, sure
	for _, e in ipairs(X.list) do
		if call("PED::IS_PED_SHOOTING", "h->b", e) == true then
			local p = exists(e) and coords(e)
			local to = p and minus(L.p, p)
			if to and len(to) < C.far + 10 then
				local a = call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
				local way = unit(flat(to), { 0, 0, 0 })
				local faces = -math.sin(a) * way[1] + math.cos(a) * way[2] > 0.9 or len(flat(to)) < 6
					or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, false) == true
				if faces and not ray({ p[1], p[2], p[3] + 0.6 }, L.p, 1, e) then
					if call("PED::IS_PED_IN_COMBAT", "h,h->b", e, me()) == true then
						sure = sure or p
						L.shield.shot(e, p, t)
					end
					near = near or p
				end
			end
		end
	end
	return sure or near, sure ~= nil
end
local function struck(t)
	local p, sure = aims(t)
	local aim, felt = sure and "aim" or nil, nil
	if t - (L.world.ownT or -9) > 0.6 then
		local a = L.p
		if call("MISC::IS_BULLET_IN_AREA", "v3,f32,b->b", a[1], a[2], a[3], 1.3, false) == true
			or call("MISC::HAS_BULLET_IMPACTED_IN_AREA", "v3,f32,b,b->b", a[1], a[2], a[3], 1.3, false, false) == true then felt = "area" end
		local n = call("MISC::_GET_NUMBER_OF_BULLETS_IMPACTED_ENTITY", "h,b,b->i32", me(), false, false)
		n = type(n) == "number" and n or 0
		if X.count and n > X.count then felt = felt or "count" end
		X.count = n
		if call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED", "h->b", me()) == true then
			call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", me())
			felt = felt or X.clean and "damage" or nil
		end
		X.clean = true
	else X.count = nil end
	return aim, felt, p
end
local function shots(t, casting)
	if t < X.seenT then return end
	X.seenT = t + 0.03
	local aim, felt, p = struck(t)
	local on = X.on
	X.on = aim ~= nil or felt ~= nil
	if not X.on then return end
	local o = cases["under fire"]
	if o then for _, w in ipairs({ aim or false, felt or false }) do if w then o.by[w] = (o.by[w] or 0) + 1 end end end
	if on and t - X.hitT < 0.1 then return end
	if p then X.from, X.fromT = unit(flat(minus(p, L.p)), L.f), t
	elseif not X.from or t - X.fromT > 4 then X.turn = not X.turn; X.from, X.fromT = unit(along(scale(side(), X.turn and 1 or -1), L.f, 0.5)), t end
	if not aim then L.shield.felt(X.from, t) end
	if t - X.hitT > C.pause then
		X.n, X.burstT = 0, t
		open("under fire", t, { by = { [aim or felt] = 1 }, from = p and whence(X.from) or "somewhere", busy = casting or L.arms.has(), over = function(_, u) return u - X.hitT > C.pause + 0.3 end, say = function(q)
			local by = {}
			for k, v in pairs(q.by) do by[#by + 1] = k .. " " .. v end
			return string.format("known by %s, from %s, %d bullets%s", table.concat(by, " + "), q.from, X.n, q.busy and ", the hands are full" or "")
		end })
	end
	X.n, X.hitT, X.new = X.n + 1, t, true
	if t - X.feltT > 0.16 then
		X.feltT = t
		sound("body", X.palm and 0.22 or 0.3, L.p)
		rumble(0.07, X.palm and 0.22 or 0.35)
	end
	if (casting or not rests() and len(L.v) > C.slow) and t - X.swayT > C.again then X.swayT, X.new = t, false; rock(scale(X.from, -1), C.sway) end
end

X.fire = function(t, casting)
	if casting or L.arms.has() then X.palm, X.new = nil, false; return false end
	local from = X.from
	if X.palm then
		local s = X.palm
		if not rests() then X.palm = nil; return false end
		if t - X.hitT > C.pause then
			X.palm, X.brushT, X.new = nil, t, false
			act(BRUSH[s], 0.25)
			sound("whoosh", 0.25, L.p)
			return true
		end
		if not bodyBusy(PALMIN[s], 0.08) then act(PALM[s], 0.2) end
		return true
	end
	if X.new and t - X.hitT > 0.6 then X.new = false end
	if X.new and len(L.v) <= C.slow and L.ground > 0.4 then
		if X.n >= C.burst and t - X.burstT > 0.25 and rests() then
			X.new, X.palm = false, dot(from, side()) < 0 and "l" or "r"
			act(PALMIN[X.palm], 0.14)
			return true
		elseif t - X.actT >= C.again then
			local a, b = dot(from, L.f), dot(from, side())
			local id = a > 0.85 and not bodyIs("shotf") and "shotf" or b < 0 and "shotl" or "shotr"
			X.new, X.actT, L.dir = false, t, nil
			act(id, 0.1, nil, true)
			return true
		end
	end
	for _, x in ipairs({ "shotl", "shotr", "shotf" }) do if bodyBusy(x, 0.3) and (rests() or bodyAge() < 0.4) then return true end end
	for _, x in ipairs({ "brushl", "brushr" }) do if bodyBusy(x, 0.3) and rests() then return true end end
	return false
end

local function boom(at, r) return call("FIRE::IS_EXPLOSION_IN_SPHERE", "i32,v3,f32->b", -1, at[1], at[2], at[3], r) == true end
X.toss = function(to, force, back, what)
	local t, h = now(), L.hero
	if L.slam or L.down or L.wall or L.flare or L.perch then return false end
	if t < X.nextT then return true end
	local a, b = dot(to, L.f), dot(to, side())
	local fly = h and not (h.wall or h.tuck or h.strike or h.edge or h.due or t < h.burst + 0.3)
	local busy = X.casting or L.arms.has() or L.eyes.o ~= nil or L.has or L.combo.busy()
	local late = X.palm and 0.18 or 0.1
	X.nextT, X.palm, X.new = t + 1.1, nil, false
	local case = open("tumble", t, { over = function(o, u) return o.id == nil and u - o.t0 > 0.5 or o.id ~= nil and (L.hurt ~= o.id or u - o.t0 > 3) end, say = function(o)
		return string.format("%s from %s, %s, turned %.0f deg off the course", what, o.from, o.id and "over in the air" or o.why or "only a jolt", o.v0 > 6 and math.deg(math.acos(clamp(dot(unit(L.v), o.dir), -1, 1))) or 0)
	end })
	case.from = whence(to)
	L.world.bangT = t
	sound("shove", clamp(0.4 + force / 20, 0.4, 0.9), L.p)
	rumble(0.25, 0.8)
	shake(0.5)
	if h then
		h.speed = h.speed * (1 - C.spin_cost)
		if fly and not busy then
			L.hurt = b < 0 and "spinr" or "spinl"
			case.id = L.hurt
			act(L.hurt, 0.16, nil, true)
			sound("whoosh", 0.8, L.p)
		else rock(scale(to, -1), 1.4) end
		return true
	end
	if back and busy then case.why = "the hands are full, the old blow"; return false end
	local push = scale(to, -force * (busy and 0.4 or 1))
	push[3] = math.max(push[3], 0) + 0.18 * force
	L.toss = { t0 = t, v0 = back and along(L.v, to, back) or scale(L.v, 1), v = push }
	L.move.push("poise", scale(L.toss.v0, 1))
	if busy then rock(scale(to, -1), 1.2); case.why = "the hands are full, only a jolt"; return true end
	local id = math.abs(a) >= math.abs(b) and (a >= 0 and "tossf" or "tossb") or b < 0 and "tossl" or "tossr"
	if L.ground < 0.7 then id = id == "tossf" and "bumpf" or id == "tossb" and "bumpb" or id == "tossl" and "bumpl" or "bumpr" end
	L.hurt, L.stillT, L.dir, L.thrust = id, t, nil, nil
	X.face = len(flat(to)) > 0.3 and { way = unit(flat(to)), t0 = t } or nil
	case.id = id
	act(id, late, nil, true)
	if L.ground >= 0.7 then sound("whoosh", 0.7, L.p) end
	return true
end
X.carry = function(t)
	local o = L.toss
	local u = (t - o.t0) / C.time
	if u >= 1 or L.hero or L.slam then L.toss = nil; return end
	local go = along(scale(o.v0, 1 - smooth(u / 0.4)), o.v, smooth(u / 0.18) * (1 - smooth((u - 0.18) / 0.82)))
	L.move.push("poise", mix(go, L.v, smooth((u - 0.5) / 0.5)))
end
local function blast(t)
	if not boom(L.p, C.near) then X.boomed = nil; return end
	if X.boomed then return end
	X.boomed = t
	if t - (Hit.ownT or -9) < C.own then return end
	local axes, to = { L.f, side(), { 0, 0, 1 } }, { 0, 0, 0 }
	for i = 1, 3 do
		for s = -1, 1, 2 do if boom(along(L.p, axes[i], s * C.near * 0.6), C.near * 0.62) then to = along(to, axes[i], s) end end
	end
	if len(to) < 0.5 then to = L.f end
	X.toss(unit(to), C.push * (boom(L.p, C.near * 0.55) and 1 or 0.7), nil, "a blast")
end

X.up = function(phase)
	local t = now()
	local o = cases["ram up"]
	if not o then
		o = open("ram up", t, { over = function(q, u) return u - (q.hitT or q.t0) > (q.hitT and 0.9 or 1.2) end, say = function(q)
			return q.hitT and string.format("%.0f deg up, the fist %.2f s before the blow, struck %d", q.steep, q.hitT - q.t0, q.n) or string.format("%.0f deg up, nothing was struck", q.steep)
		end })
		o.n, o.steep = 0, math.deg(math.asin(clamp(L.hero and L.hero.dir[3] or 0, -1, 1)))
	end
	if phase then o.hitT, o.n = o.hitT or t, o.n + 1 end
end
X.tick = function(t, casting)
	if t - X.t > 0.5 then
		cases = {}
		X.palm, X.new, X.boomed, X.face, X.count, X.clean, X.hitT, X.n = nil, false, t, nil, nil, nil, -9, 0
	end
	X.t, X.casting = t, casting
	if casting or L.arms.has() then X.palm = nil end
	follow(t)
	if L.slam or L.flare or L.stun then return end
	blast(t)
	if not L.hero then shots(t, casting) end
end
X.faces = function(t)
	if L.hero or L.slam then return nil end
	local o = X.face
	if o then
		local age = t - o.t0
		if age > 1.7 or age > 0.9 and not rests() then X.face = nil elseif age > 0.12 then return o.way else return L.f end
	end
	return X.palm and X.from or nil
end
L.poise = X
end
end)(),
load = (function()
return function(E)
local Tk, Hit, call, modelRadius, CFG, dimB, dimA, clamp, me, made = E.Tk, E.Hit, E.call, E.modelRadius, E.CFG, E.dimB, E.dimA, E.clamp, E.me, E.made
local now, exists, isPed, isCar, note, L, plus, scale, show = E.now, E.exists, E.isPed, E.isCar, E.note, E.L, E.plus, E.scale, E.show
local setCoords, drift, minus, spring, along, setRotation, loopStop = E.setCoords, E.drift, E.minus, E.spring, E.along, E.setRotation, E.loopStop
local len, flat, smooth, yawOf, unit, loopStart, PI, Fx, J, dust = E.len, E.flat, E.smooth, E.yawOf, E.unit, E.loopStart, E.PI, E.Fx, E.J, E.dust
local bodyIs, rumble, cross = E.bodyIs, E.rumble, E.cross

local held = nil
local function H() return held end
Tk.grasp = function(h) held = h end
local flying = {}
Hit.flying = function() return flying end
local loose = {}
local fixed = Hit.fixed
local Aim = { shot = {} }

local function gravity(e, on)
	call("ENTITY::SET_ENTITY_HAS_GRAVITY", "h,b->", e, on)
	loose[e] = (not on) or nil
end
local beasts = {}
Tk.beast = function(e)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	if not model then return nil end
	model = tostring(model)
	if beasts[model] == nil then beasts[model] = call("PED::IS_PED_HUMAN", "h->b", e) ~= true and (modelRadius(e) or 0) end
	return beasts[model] or nil
end
local function sizeOf(e, kind)
	if kind == "ped" then
		local r = Tk.beast(e)
		return r and r >= CFG.hand.beast and math.min(r, 20) or 0.8
	end
	local r = modelRadius(e)
	if not r then
		local s = 0
		for i = 0, 2 do s = s + (buffer.readf32(dimB, i * 4) - buffer.readf32(dimA, i * 4)) ^ 2 end
		s = math.sqrt(s) / 2
		if s >= 60 and s < 400 then r = s end
	end
	return clamp(r or (kind == "car" and 2.4 or 0.7), 0.25, 60)
end
local function sort(e)
	if not e or e == me() or made[e] or Hit.mine[e] or (Aim.shot[e] or 0) > now() or not exists(e) then return nil end
	if isPed(e) then
		if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, false) == true then
			local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false)
			if exists(car) then if Hit.mine[car] or (Aim.shot[car] or 0) > now() then return nil end return car, "car" end
		end
		if not CFG.grab_story_people and not Hit.street(e) then return nil end
		return e, "ped"
	end
	if isCar(e) then return e, "car" end
	if call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) ~= true then return nil end
	if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", e) == true then return nil end
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	if model and fixed[tostring(model)] then return nil end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	if pop == 7 or pop == 8 then note("left alone, a thing of a mission: model " .. tostring(model)); return nil end
	return e, "obj"
end
local crumbs = {}
local function crumbsFall(kick)
	for _, c in ipairs(crumbs) do
		if c.held then
			c.held, c.t0 = false, now()
			c.floor = L.on and L.p[3] - 1 - math.min(L.ground, 40) or L.p[3] - 1
			if kick then c.v = plus(scale(c.v, 0.4), { kick[1] + math.cos(c.seed) * 2, kick[2] + math.sin(c.seed) * 2, kick[3] + 1.5 }) end
		end
	end
end
local function parkSlot(s)
	s.used = false
	if not exists(s.e) then return end
	show(s, false)
	setCoords(s.e, { L.p[1], L.p[2], L.p[3] - 12 })
end
local function crumbsTick(dt)
	local t = now()
	for i = #crumbs, 1, -1 do
		local c = crumbs[i]
		local hub = c.held and H()
		if hub then
			local turn = c.seed + t * (0.8 + 0.25 * (i % 3))
			local far = math.min(hub.r, 5) + 0.3 + 0.16 * (i % 3)
			local want = { hub.p[1] + math.cos(turn) * far, hub.p[2] + math.sin(turn) * far, hub.p[3] + drift(t, c.seed) * (0.3 + hub.r * 0.4) }
			local rel = minus(c.v, hub.v)
			spring(c.p, rel, want, 34, 0.55, dt)
			c.p = along(c.p, hub.v, dt * 0.9)
			c.v = plus(rel, hub.v)
		else
			c.held = false
			if not c.rest then c.v[3] = c.v[3] - 9.8 * dt; c.p = along(c.p, c.v, dt) end
			if c.bounce and not c.rest and c.v[3] < 0 and c.p[3] < c.floor then
				c.p[3] = c.floor
				c.v = { c.v[1] * 0.55, c.v[2] * 0.55, -0.36 * c.v[3] }
				for k = 1, 3 do c.w[k] = c.w[k] * 0.5 end
				if c.v[3] < 0.6 then c.rest, c.v, c.w = true, { 0, 0, 0 }, { 0, 0, 0 } end
			end
			if c.rest and t - c.t0 > 4.5 then c.p[3] = c.p[3] - 0.3 * dt end
		end
		for k = 1, 3 do c.a[k] = c.a[k] + c.w[k] * dt end
		if not exists(c.s.e) or (not hub and (t - c.t0 > (c.bounce and 5.6 or 2.5) or (not c.bounce and c.floor and c.v[3] < 0 and c.p[3] < c.floor - 0.1))) then
			parkSlot(c.s)
			table.remove(crumbs, i)
		else
			setCoords(c.s.e, c.p)
			setRotation(c.s.e, c.a[1], c.a[2], c.a[3])
		end
	end
end

local Air = { t = -9 }
Air.dry = function(from)
	if not from then loopStop(Air.hiss); Air.hiss = nil end
	for i = from or 1, 6 do if Air[i] then Air[i].stop = 0; Air[i] = nil end end
end
Air.calm = function()
	if Air.wind then Air.wind.stop = 0; Air.wind = nil end
	Air.many = nil
	Air.dry()
end
Air.spray = function(h, high)
	local v, t = h.speed * len(flat(h.dir)), now()
	local step = v * clamp(t - (Air.wetT or t), 0.004, 0.05)
	Air.wetT = t
	local near = 1 - smooth((high - 1) / (5 + 0.03 * v))
	if near < 0.03 then Air.dry() return end
	local turn, way = yawOf(h.dir), unit(flat(h.dir), L.f)
	local mid, side = along({ L.p[1], L.p[2], L.p[3] - 1 - high }, way, -9), { way[2], -way[1], 0 }
	local fast = clamp((v - 14) / 420, 0.03, 0.22)
	Air.hiss = Air.hiss or loopStart("spray", 0.9)
	Air.hiss.level, Air.hiss.at = near * clamp((v - 10) / 90, 0.05, 1), { L.p[1], L.p[2], L.p[3] - 1 - high }
	local size = CFG.spray_size * (0.45 + 0.1 * clamp(v / 300, 0, 1)) * (1 + 0.2 * (1 - smooth((t - h.burst) / 0.6)))
	local pairs_ = math.min(1 + math.floor(step / 2.5), 3)
	if pairs_ >= (Air.many or 1) then Air.many, Air.manyT = pairs_, t elseif t - Air.manyT > 0.5 then Air.many, Air.manyT = Air.many - 1, t end
	pairs_ = Air.many
	Air.dry(pairs_ * 2 + 1)
	for i = 1, pairs_ * 2 do
		local left = i % 2 == 0
		local rot = turn + (left and PI or 0)
		local at = along(along(mid, way, -step * math.floor((i - 1) / 2) / pairs_), side, left and -0.12 or 0.12)
		if not Air[i] then Air[i] = Fx.source("veh_grd_disturb_water_plane_jet", at, size, 1e9, rot) end
		local o = Air[i]
		if o then
			Fx.move(o, at, rot)
			call("GRAPHICS::SET_PARTICLE_FX_LOOPED_SCALE", "i32,f32->", o.h, size)
			for n, x in pairs({ LOD = 0, speed = fast, effectspeed = fast, distance = 0.5 * near, angle = 0 }) do
				call("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", o.h, J(n), x, false)
			end
		end
	end
	if t - Air.t < 0.06 then return end
	Air.t = t
	local k = near * clamp(v / 120, 0.3, 1)
	local p = along({ L.p[1], L.p[2], L.p[3] - 0.9 - high }, way, -1.5)
	dust(p, 0.3 + 0.2 * k, 1, 0.07 + 0.05 * k)
	Fx.after(0.25, function() dust(p, 0.5 + 0.3 * k, 1, 0.04 + 0.04 * k) end)
end
local function airFx()
	local t, h = now(), L.hero
	if L.deep.on then h = nil end
	local near = math.min(L.ground, L.water or 99)
	local wet = L.water ~= nil and L.water <= L.ground
	if not (L.on and h and not L.down and not h.wall and t > h.burst and near < (wet and CFG.low_water or CFG.low_land) and h.speed > 16) then return Air.calm() end
	if wet then Air.spray(h, L.water) else Air.wetT, Air.many = nil, nil; Air.dry() end
	if near > CFG.low_land then
		if Air.wind then Air.wind.stop = 0; Air.wind = nil end
		return
	end
	local f = unit(flat(h.dir), L.f)
	local out, shade = { f[2], -f[1], 0 }, wet and 1 or nil
	local k = (1 - near / CFG.low_land) * clamp(h.speed / 80, 0.3, 1.4)
	local at = along({ L.p[1], L.p[2], L.p[3] - 0.95 - near }, f, -2.5)
	if not wet and t - Air.t > 0.05 then
		Air.t = t
		for s = -1, 1, 2 do
			local p = along(at, out, s * (0.8 + 0.4 * math.random()))
			dust(p, 0.4 + 1.1 * k, shade, 0.4)
			if h.speed < 90 then Fx.after(0.14, function() dust(along(p, out, s * 1.6), 0.4 + 1 * k, shade, 0.28) end) end
			if h.speed < 40 then Fx.after(0.32, function() dust(along(p, out, s * 3.6), 0.4 + 0.9 * k, shade, 0.16) end) end
		end
	end
	if t > (Air.handT or 0) then
		Air.handT = t + 0.05
		if near < 1.1 and (bodyIs("skim") or bodyIs("skiml")) then
			dust(along(along({ L.p[1], L.p[2], at[3] }, f, 0.9), out, bodyIs("skim") and 0.55 or -0.55), 0.35, shade)
			rumble(0.07, 0.12)
		end
	end
	if near < 6 and not wet then
		if t > (Air.askT or 0) then
			Air.askT = t + 0.25
			local lies = Fx.marks.ground(at, { 0, 0, 1 }, E.SOLID).litter
			if Air.wind and not lies then Air.wind.stop = 0; Air.wind = nil elseif lies and not Air.wind then Air.wind = Fx.blow(at, 1, 1e9) end
		end
		if Air.wind then Fx.move(Air.wind, along(at, f, -1.5)) end
	elseif Air.wind then Air.wind.stop = 0; Air.wind = nil end
	if h.speed > 95 and near < 7 and t > (Air.front or 0) then
		Air.front = t + 0.3
		Fx.front({ L.p[1], L.p[2], L.p[3] - near * 0.5 }, 5 + 0.015 * h.speed, 0.5, true)
	end
end

Tk.axes = function(up, turn)
	local a, b = Fx.plane(up)
	local r_ = along(scale(a, math.cos(turn)), b, math.sin(turn))
	return { r_, cross(up, r_), up }
end
Tk.of = function(b, v) return along(along(scale(b[1], v[1]), b[2], v[2]), b[3], v[3]) end
Tk.middle = function(s)
	if s.midE ~= s.e then
		buffer.fill(dimA, 0, 0)
		buffer.fill(dimB, 0, 0)
		call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", call("ENTITY::GET_ENTITY_MODEL", "h->u64", s.e), dimA, dimB)
		s.midE, s.mid, s.half = s.e, {}, {}
		for i = 1, 3 do
			local lo, hi = buffer.readf32(dimA, i * 4 - 4), buffer.readf32(dimB, i * 4 - 4)
			s.mid[i], s.half[i] = (lo + hi) / 2, (hi - lo) / 2
		end
	end
	return s.mid
end
Tk.loose = function(m)
	m.bolted, m.dynamic = call("ENTITY::_IS_ENTITY_FROZEN", "h->b", m.e) == true, call("OBJECT::_IS_DYNAMIC_OBJECT", "h->b", m.e) == true
end
local function begin(e, kind, r, at, body)
	local heavy, t = clamp((r - 0.6) / 2.2, 0, 1), now()
	local far = len(minus(at, body))
	if not H() then Tk.grasp({ list = {}, p = { at[1], at[2], at[3] }, v = { 0, 0, 0 }, r = r, a = math.random() * 6, heavy = 0, t0 = t, hum = loopStart("hold", 0.8) }) end
	local m = {
		e = e, kind = kind, model = kind == "obj" and tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)) or nil, r = r, heavy = heavy, phase = "pull", t0 = t, seed = math.random() * 6, far0 = far, v = { 0, 0, 0 },
		from = { at[1], at[2], at[3] }, p = { at[1], at[2], at[3] }, q = { at[1], at[2], at[3] },
		time = clamp(0.28 + far * 0.009, 0.32, 0.95) * (1 + 0.35 * heavy) * CFG.pull_time,
	}
	if kind == "obj" then Tk.loose(m) end
	H().list[#H().list + 1] = m
	H().n = nil
	H().heavy = math.max(H().heavy, heavy)
	Hit.mine[e] = true
	Tk.bulk.add(m)
	rumble(0.16, 0.25 + 0.4 * heavy)
	return m
end
Tk.rails = function(m)
	if not m.pace and not m.tries or not exists(m.e) then return end
	if m.tries then call("VEHICLE::_SET_TRAIN_DESTRUCTION_ENABLED", "h,b->", m.e, false) end
	if m.pace and call("ENTITY::_IS_ENTITY_ON_TRAIN_TRACK", "h->b", m.e) == true then call("VEHICLE::SET_TRAIN_SPEED", "h,f32->", m.e, m.pace) end
	m.pace, m.tries = nil, nil
end
Tk.leave = function(m, thrown)
	if H() then H().n = nil end
	if m.rail and not thrown then Tk.rails(m) end
	Tk.bulk.tame(m)
	if m.kind == "ped" then Tk.calm(m.e) end
	if m.bolted and not m.moved and not thrown and exists(m.e) then call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, true) end
	Hit.mine[m.e] = nil
	if m.kind == "car" and exists(m.e) then Hit.spare(m.e, 2.5) end
	Hit.seen[m.e] = now() + 0.5
	if not H() then return end
	for i, x in ipairs(H().list) do if x == m then table.remove(H().list, i); break end end
	if #H().list == 0 then
		loopStop(H().hum)
		crumbsFall(nil)
		Tk.grasp(nil)
	end
end

E.H, E.flying, E.loose, E.Aim, E.gravity, E.sizeOf, E.sort, E.crumbs, E.crumbsFall = H, flying, loose, Aim, gravity, sizeOf, sort, crumbs, crumbsFall
E.parkSlot, E.crumbsTick, E.Air, E.airFx, E.begin = parkSlot, crumbsTick, Air, airFx, begin
end
end)(),
crowd = (function()
return function(E)
local call, now, log, note, len, clamp, exists, coords = E.call, E.now, E.log, E.note, E.len, E.clamp, E.exists, E.coords
local minus, ray, me, isPed, L, Hit, Tk, Near = E.minus, E.ray, E.me, E.isPed, E.L, E.Hit, E.Tk, E.Near
local C = E.CFG.crowd
local A = require("@/acts")({ call = call, J = E.J, me = me, log = log, NOBODY = E.NOBODY })
local CALM = { [0] = 14, 20, 40 }
local OFTEN = { [0] = 2.5, 1, 0.7 }
local X = { acts = A, who = {}, busy = {}, jobs = {}, places = {}, spots = {}, heard = {}, used = {}, voiceT = 0, restT = 0, metT = 0, spotT = 0, sweepT = 0, lawT = 0, storyT = -99, told = 0, at = { 0, 0, 0 } }

local function person(e, t)
	local o = X.who[e]
	if not o then
		local n, kind = 100 * math.random(), "gaper"
		for k, part in pairs(A.kinds) do n = n - part; if n <= 0 then kind = k; break end end
		o = { e = e, kind = kind, side = math.random() < 0.5 and -1 or 1, nextT = 0, saidT = 0, metT = 0, level = 0, times = {} }
		X.who[e] = o
	end
	if not o.line and not o.seat and t - (o.doneT or -99) > 30 then o.seat = call("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", e, false) == true end
	o.t = t
	return o
end
local function lawful(t)
	if t > X.lawT then X.lawT = t + 1; X.law = (call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me()) or 0) > 0 end
	return X.law
end
local function story(e, k)
	return k and k.kind == "ped" and k.story and e ~= call("PLAYER::_GET_PARTNER_PED", "->h")
end
local function spoken(e)
	if Hit.mine[e] then return true end
	for _, o in ipairs(L.combo.set) do if o.e == e then return true end end
	for _, o in ipairs(Tk.woke) do if o.e == e then return true end end
	return false
end
local function off(e, p, at)
	local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
	local x, y = at[1] - p[1], at[2] - p[2]
	local l = math.max(math.sqrt(x * x + y * y), 0.1)
	return math.deg(math.acos(clamp((-math.sin(h) * x + math.cos(h) * y) / l, -1, 1)))
end
local function sees(p, at) return ray({ p[1], p[2], p[3] + 0.6 }, { at[1], at[2], at[3] + 0.5 }, 1) == nil end

local function place(p, make, t)
	for i = #X.places, 1, -1 do
		local o = X.places[i]
		if t - o.t > C.memory then table.remove(X.places, i) elseif len(minus(p, o.p)) < C.place then return o end
	end
	if not make then return nil end
	if #X.places >= 24 then table.remove(X.places, 1) end
	local o = { p = { p[1], p[2], p[3] }, t = t, saw = 0, fear = 0, love = 0 }
	X.places[#X.places + 1] = o
	return o
end

local function has(line, act) for _, s in ipairs(line) do if s[1] == act then return true end end return false end
local function busyWith(act) local n = 0; for _, o in ipairs(X.busy) do if has(o.line, act) then n = n + 1 end end return n end
local LOOK, START = { A.read("look 3") }, { A.read("flinch, look 3") }
local FLEE = { A.read("run"), A.read("say fright, run"), A.read("flinch, run") }
local function pick(lines, t)
	local n = #lines
	local i = math.random(n)
	for _ = 1, n do
		if (X.used[lines[i]] or 0) < t then break end
		i = i % n + 1
	end
	X.used[lines[i]] = t + C.again
	return lines[i]
end
local function choose(ev, o, t)
	local lines = ev[o.kind] or ev.gaper
	local line = pick(lines, t)
	if lines ~= ev.gaper and ((has(line, "film") or has(line, "selfie")) and busyWith("film") + busyWith("selfie") >= C.film or has(line, "come") and busyWith("come") > 0) then line = pick(ev.gaper, t) end
	return line
end
local function staying(o, line, level)
	if not o.seat then return line end
	local out = {}
	for _, s in ipairs(line) do
		if s[1] == "run" and level < 2 then out[#out + 1] = { "duck", 2.5 }
		elseif s[1] == "say" or not A.acts[s[1]].free then out[#out + 1] = s end
	end
	return #out > 0 and out or LOOK[1]
end
local function begin(o, name, line, wait, t, at)
	if not o.line then X.busy[#X.busy + 1] = o end
	o.line, o.i, o.stepT, o.at, o.name, o.level, o.proof, o.turned = line, 0, t + wait, at, name, A.events[name].level, nil, nil
	o.saw = true
	if o.level == 2 then o.fear = true end
	o.times[name] = (o.times[name] or 0) + 1
end
local function over(o, t)
	o.line, o.nextT, o.doneT = nil, t + CALM[o.level], t
	for i, x in ipairs(X.busy) do if x == o then table.remove(X.busy, i); break end end
end
local function speak(o, word, t)
	if t < X.voiceT or t < o.saidT then return end
	X.voiceT, o.saidT = t + C.voice, t + 12
	local w = A.words[word]
	Tk.cry(o.e, w[math.random(#w)])
end

local function ask(job, e, t)
	if e == me() or e == job.but or not exists(e) or not isPed(e) or spoken(e) then return end
	local ev, k = A.events[job.name], Hit.sort(e)
	if not k or k.kind ~= "ped" then return end
	if k.story then return end
	local o = person(e, t)
	if o.line and o.level >= ev.level or o.nextT > t and o.level >= ev.level then return end
	if #X.busy >= C.most * (ev.level == 2 and 1.5 or 1) and not o.line then return end
	if ev.level == 0 and (o.times[job.name] or 0) >= 3 and math.random() < 0.6 then return end
	local p = coords(e)
	if not p or L.street.cop(e) or not L.street.fit(e) then return end
	local d = len(minus(p, job.p))
	if d > job.r then return end
	local at = job.spot and job.p or X.at
	local seen, there = sees(p, at), job.spot
	if not seen and not job.spot and sees(p, job.p) then at, seen, there = job.p, true, true end
	local back, line = off(e, p, at) > 100, nil
	if not seen then
		if not ev.loud then return end
		line = pick(START, t)
	elseif t - X.storyT < 5 and ev.level < 2 then line = pick(LOOK, t)
	elseif ev.level == 2 and d < 6 and o.kind ~= "brave" then line = pick(FLEE, t)
	elseif job.owner and d < A.events.owner.r then job.owner, line = nil, pick(A.events.owner.gaper, t)
	else line = choose(ev, o, t) end
	line = staying(o, line, ev.level)
	local wait = (ev.level == 2 and 0.1 or 0.2) + 0.4 * math.random() + 0.03 * d + (back and not ev.loud and 0.5 or 0)
	begin(o, job.name, line, wait, t, there and job.p or nil)
	job.n = job.n + 1
end
X.event = function(name, p, r, but, owner, cue)
	local t, ev = now(), A.events[name]
	if p and L.powerLine then L.powerLine(cue or name, but, t - X.storyT < 5) end
	if not p or t < (X.heard[name] or 0) then return end
	X.heard[name] = t + OFTEN[ev.level]
	if name ~= "hover" and name ~= "pass" then
		local o = place(p, true, t)
		o.t, o.saw, o.fear, o.love = t, o.saw + 1, o.fear + (ev.fear or 0), o.love + (ev.love or 0)
	end
	if lawful(t) and ev.level < 2 or #X.jobs > 3 then return end
	r = (r or ev.r) * E.CFG.scare
	X.jobs[#X.jobs + 1] = { name = name, p = { p[1], p[2], p[3] }, r = r, but = but, owner = owner, n = 0, i = 0, j = 0, t = t + 0.12 }
	if name == "slam" or name == "burn" or name == "kill" or name == "throw" then
		for i = #X.spots, 1, -1 do if len(minus(X.spots[i].p, p)) < 12 or t - X.spots[i].t > C.trace then table.remove(X.spots, i) end end
		if #X.spots > 3 then table.remove(X.spots, 1) end
		X.spots[#X.spots + 1] = { p = { p[1], p[2], p[3] }, t = t }
	end
	if ev.loud or owner then X.hoots = { t = t + 0.6 + 0.6 * math.random(), p = p } end
end
X.one = function(name, e)
	local t = now()
	local o = person(e, t)
	if o.line or o.nextT > t or spoken(e) then return end
	if #X.busy >= 0.5 * C.most then A.play(e, "look", 2.5); return end
	begin(o, name, staying(o, choose(A.events[name], o, t), 0), 0, t)
end
X.seated = function(e) return person(e, now()).seat end
X.busyIs = function(e) local o = X.who[e]; return o ~= nil and o.line ~= nil end

local function jobs(t)
	local left = 3
	while left > 0 and X.jobs[1] do
		local job = X.jobs[1]
		if t < job.t then break end
		if not job.list then job.list = Near.list(job.p, job.r, 1); break end
		local more = 12
		while more > 0 and job.j < math.min(#job.list, 60) do
			more, job.j = more - 1, job.j + 1
			local e = job.list[job.j]
			if e ~= me() and not Hit.mine[e] and exists(e) and story(e, Hit.sort(e)) then X.storyT = t; job.j = 60 end
		end
		if more == 0 then break end
		job.i = job.i + 1
		local e = job.list[job.i]
		if e and job.i <= 60 then left = left - 1; ask(job, e, t)
		else
			table.remove(X.jobs, 1)
			if job.n > 0 and X.told < 80 then X.told = X.told + 1; log(string.format("check: crowd, %s: %d of %d people within %.0f m answer%s", job.name, job.n, #job.list, job.r, t - X.storyT < 5 and ", a story is close" or "")) end
		end
	end
	local h = X.hoots
	if h and t > h.t then
		X.hoots = nil
		if X.law or t - X.storyT < 5 then return end
		local n = 0
		for i, e in ipairs(Near.list(h.p, 28, 2)) do
			if i > 8 or n >= C.horns then break end
			if exists(e) and not Hit.mine[e] and L.street.free(e) then
				local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
				if d and exists(d) and d ~= me() and call("ENTITY::IS_ENTITY_DEAD", "h->b", d) ~= true then
					n = n + 1
					call("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", e, 300 + math.floor(700 * math.random()))
				end
			end
		end
	end
end
local function step(o, t)
	local e = o.e
	if not exists(e) or Hit.mine[e] then return false end
	if o.proof and t > o.proof then o.proof = nil; A.proof(e, o.act) end
	if t < o.stepT then return true end
	o.i = o.i + 1
	local s = o.line[o.i]
	if not s then return false end
	if spoken(e) or not L.street.fit(e) then return false end
	if s[1] == "say" then speak(o, s[2], t); return true end
	local p = coords(e)
	if not p then return false end
	o.p = p
	local at = o.at or X.at
	local to = minus(at, p)
	local act = A.name(s[1], not o.at and to[3] > 2.5 and to[3] > 0.5 * len({ to[1], to[2], 0 }))
	if A.acts[act].scene and not o.turned and off(e, p, at) > 30 then
		o.turned, o.i, o.stepT = true, o.i - 1, t + 0.8
		A.play(e, "turn", 0.8, at, o)
		return true
	end
	o.turned = nil
	if A.play(e, act, s[2], at, o) then o.act, o.proof = act, t + 1.6 end
	o.stepT = t + s[2] + 0.25 * math.random()
	return act ~= "run"
end
local function spots(t)
	if t < X.spotT or #X.spots == 0 or #X.jobs > 0 then return end
	X.spotT = t + C.often
	local i = math.random(#X.spots)
	local s = X.spots[i]
	if t - s.t > C.trace then table.remove(X.spots, i); return end
	if t - s.t < 8 or len(minus(X.at, s.p)) > 80 or lawful(t) or #X.busy >= C.most then return end
	for k, e in ipairs(Near.list(s.p, A.events.spot.r, 1)) do
		if k > 6 then return end
		local job = { name = "spot", p = s.p, r = A.events.spot.r, spot = true, n = 0 }
		ask(job, e, t)
		if job.n > 0 then return end
	end
end
local function listen(t)
	for i = #Tk.ears, 1, -1 do
		local o = Tk.ears[i]
		if t > o.t then
			table.remove(Tk.ears, i)
			if exists(o.e) then Tk.spoke(o, (call("AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", o.e) or 0) ~= 0) end
		end
	end
end
local function run(t)
	listen(t)
	jobs(t)
	for i = #X.busy, 1, -1 do
		local o = X.busy[i]
		if not step(o, t) then over(o, t) end
	end
	spots(t)
	if t > X.sweepT then
		X.sweepT = t + 20
		for e, o in pairs(X.who) do if not o.line and (t - o.t > C.memory or not exists(e)) then X.who[e] = nil end end
		for _, list in ipairs({ X.used, Tk.seen_ or {}, E.Aim.shot }) do for x, till in pairs(list) do if till < t then list[x] = nil end end end
	end
end
X.tick = function(at)
	X.at, X.metT = at, now() + 4
	run(now())
end

X.rest = function(at, walking)
	local t = now()
	X.at = at
	run(t)
	if t < X.restT then return end
	X.restT = t + 1
	local o = place(at, false, t)
	if #X.busy == 0 and not o then return end
	if not walking or L.rights.away() then X.busy, X.jobs = X.let(), {}; return end
	if not o or t < X.metT or #X.busy >= C.ground or lawful(t) then return end
	if t > (X.lookT or 0) then
		X.lookT = t + 4
		for i, e in ipairs(Near.list(at, 40, 1)) do
			if i > 40 then break end
			if e ~= me() and exists(e) and story(e, Hit.sort(e)) then X.storyT = t; break end
		end
	end
	if t - X.storyT < 6 then return end
	local name = o.fear > o.love + 1 and "shy" or "met"
	for i, e in ipairs(Near.list(at, A.events[name].r, 1)) do
		if i > 10 then return end
		local w = e ~= me() and exists(e) and isPed(e) and person(e, t)
		if w and not w.line and w.nextT < t and w.metT < t then
			w.metT = t + 9
			local mood = w.fear and "shy" or name
			local k, p = Hit.sort(e), coords(e)
			if k and k.kind == "ped" and not k.story and p and not spoken(e) and math.random() < (w.saw and C.knows or C.heard * math.min(1, o.saw / 3)) and off(e, p, at) < 80 and not L.street.cop(e) and L.street.fit(e) and not w.seat and sees(p, at) then
				begin(w, mood, choose(A.events[mood], w, t), 0.2 + 0.4 * math.random(), t)
				w.metT, X.metT = t + 90, t + C.gap
				if X.told < 80 then X.told = X.told + 1; log(string.format("check: crowd, on the street: a %s %s them, %s", w.kind, w.saw and "has seen" or "has heard of", mood)) end
				return
			end
		end
	end
end
X.let = function() for _, o in ipairs(X.busy) do o.line = nil end return {} end
X.off = function(why, soft)
	if soft or why == "the traces are gone" then return end
	if L.stopLine then L.stopLine() end
	X.busy, X.jobs, X.spots, X.hoots = X.let(), {}, {}, nil
	if why == "another character" then X.who, X.places = {}, {} end
	note("crowd: " .. tostring(why))
end
return X
end
end)(),
}
