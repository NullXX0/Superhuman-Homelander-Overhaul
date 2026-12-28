-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local L, now, note, dot, len, unit, scale, along, plus, minus, mix = E.L, E.now, E.note, E.dot, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix
local flat, clamp, smooth, ease, wrap, yawOf, ray, spring, dust = E.flat, E.clamp, E.smooth, E.ease, E.wrap, E.yawOf, E.ray, E.spring, E.dust
local sound, shake, rumble, loopStart, loopStop, Fx, Tk, Cam, BTN = E.sound, E.shake, E.rumble, E.loopStart, E.loopStop, E.Fx, E.Tk, E.Cam, E.BTN
local Anim, Hit, Ear, CFG, SOLID, act, bodyStop, bodyAge, bodyAxes = E.Anim, E.Hit, E.Ear, E.CFG, E.SOLID, E.act, E.bodyStop, E.bodyAge, E.bodyAxes
local face, place, slide, stick, land, waterUnder, carrier, coords, me = E.face, E.place, E.slide, E.stick, E.land, E.waterUnder, E.carrier, E.coords, E.me
local hang, call, log, bodyIs, bodyBusy, PI, ring, groundUnder, Wall = E.hang, E.call, E.log, E.bodyIs, E.bodyBusy, E.PI, E.ring, E.groundUnder, E.Wall
local cross, qrot, qvec = E.cross, E.qrot, E.qvec

L.landing = require("@/land")({
	now = now, note = note, dot = dot, len = len, unit = unit, scale = scale, along = along, plus = plus, minus = minus, mix = mix, flat = flat, clamp = clamp, smooth = smooth,
	ease = ease, wrap = wrap, yawOf = yawOf, ray = ray, spring = spring, dust = dust, sound = sound, shake = shake, rumble = rumble, loopStart = loopStart, loopStop = loopStop,
	L = L, Fx = Fx, Tk = Tk, Cam = Cam, BTN = BTN, Anim = Anim, Hit = Hit, Ear = Ear, CFG = CFG, SOLID = SOLID, act = act, bodyStop = bodyStop, bodyAge = bodyAge, bodyAxes = bodyAxes,
	face = face, place = place, slide = slide, stick = stick, land = land, waterUnder = waterUnder,
})

local function keepHanging()
	local t = now()
	if L.board.native() then return end
	if L.carried and carrier.phase ~= "ready" then L.carried = false; note("the carrier is gone") end
	if not L.carried then
		local p = coords(me())
		if p then L.p = { p[1], p[2], p[3] + L.BELOW } end
		if carrier.phase == "ready" then L.carried = true; place(); hang() end
	elseif t - L.hung > 0.04 and call("ENTITY::IS_ENTITY_ATTACHED", "h->b", me()) == false then
		L.again = L.again + 1
		if L.again == 1 or L.again % 50 == 0 then note("the player came off the carrier, " .. L.again .. " times so far") end
		place()
		hang()
	end
	if call("PED::IS_PED_RAGDOLL", "h->b", me()) == true then
		L.limpT = L.limpT or t
		if t - (L.limpAt or -9) > 0.3 then
			L.limpAt = t
			call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
			if L.carried then hang() end
			if Anim.body then act(Anim.body.c.id, 0, Anim.body.c.loop and 0 or clamp(bodyAge() / Anim.body.c.s, 0, 0.99), true) end
			L.awake()
			L.show = t + 2
			log("check: the player went limp in the air, taken out of it")
		end
		if t - L.limpT > 1.2 then L.limpT, Hit.drop = nil, true; land("still limp: the game takes over"); return end
	else L.limpT = nil end
	if t - L.skyT > 0.25 then
		L.skyT = t
		if call("PED::IS_PED_IN_PARACHUTE_FREE_FALL", "h->b", me()) == true or (call("PED::GET_PED_PARACHUTE_STATE", "h->i32", me()) or -1) > 0 then
			call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
			if L.carried then hang() end
			if Anim.body then act(Anim.body.c.id, 0.1, Anim.body.c.loop and 0 or clamp(bodyAge() / Anim.body.c.s, 0, 0.99), true) end
			L.show = t + 2
			L.arms.falls()
			note("ended the game's skydive")
		end
	end
	if L.show and t < L.show and call("ENTITY::IS_ENTITY_VISIBLE", "h->b", me()) == false then call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", me(), true) end
end

local TAGS = {}
local function boneTag(name)
	if TAGS[name] then return TAGS[name] end
	local h = 0
	for i = 1, #name do
		h = h * 16 + string.byte(string.upper(name), i)
		local top = math.floor(h / 268435456)
		h = bit32.bxor(h - top * 268435456, (top % 16) * 16)
	end
	TAGS[name] = h % 65167 + 368
	return TAGS[name]
end

local IDLES = { "idle1", "idle3", "idle4", "idle5", "idle6", "idle7", "idle8", "idle9", "idle10" }
local HANGS = { "hang1", "hang2", "hang3", "hang4", "hang5", "hang6", "hang7", "hang8" }
local LIE = { { 0, 74 }, { 13, 54 }, { 30, 34 }, { 62, 21 }, { 125, 12 }, { 175, 8 }, { 235, 5 }, { 999, 5 } }
local STOPS = { ahead = "stopf", back = "stopb", left = "stopl", right = "stopr", steerl = "stopf", steerr = "stopf", up = "upout", climb2 = "upout", down = "downout", down2 = "downout2", aheadl = "stopf", aheadr = "stopf", backl = "stopb", backr = "stopb", swervel = "stopl", swerver = "stopr", passl = "stopl", passr = "stopr" }
local ENDS = { stopf = { "stopf", "stopf2", "stopf3" }, stopb = { "stopb", "stopb2" }, stopl = { "stopl", "stopl2" }, stopr = { "stopr", "stopr2" } }
local STARTS = { ahead = "goahead", back = "goback", left = "goleft", right = "goright", up = "upin", down = "downin", down2 = "downin2", aheadl = "goahead", aheadr = "goahead", backl = "goback", backr = "goback" }
local function sinks() return bodyIs("down") or bodyIs("down2") end
local function leg()
	local t = now()
	if t - (L.legT or -9) > 1 then L.sinkLeg = not L.sinkLeg end
	L.legT = t
	return L.sinkLeg
end
local TURNED = { ahead = { left = "swervel", right = "swerver" }, left = { right = "passr" }, right = { left = "passl" } }
local SLANT = { aheadl = true, aheadr = true, backl = true, backr = true }
L.HOLDS = { fholdf = true, fholdb = true, fholdl = true, fholdr = true }
local function calm() for _, x in ipairs(HANGS) do if bodyIs(x) then return true end end return false end
local function flares()
	local ahead = Anim.two() or bodyIs("flare")
	act("flare", ahead and 0.14 or 0.3, clamp(1 - L.flare.time / Anim.of("flare").s, ahead and 0 or 0.2, 0.7))
end
L.heroClip = function(t, h)
	if bodyBusy("sfly", 0.08) and not h.wall and not h.tuck then return end
	if L.clap and L.clap.hero and not L.clap.shown and not h.wall and not h.tuck then L.clap.shown = true; act("hclap", 0.1, nil, true) end
	if h.wall then
		local late = clamp(1 - h.wall.time / Anim.of("wallin").s, 0, 0.6)
		act("wallin", late > 0 and math.min(0.2, 0.6 * h.wall.time) or 0.12, late); return
	end
	if h.scrape and t - h.scrape < (bodyIs(h.scrapeSide) and 0.55 or 0.25) and not Anim.leads() then act(h.scrapeSide, 0.22); return end
	if h.tuck then flares(); return end
	if bodyBusy("hclap", 0.25) then return end
	if L.guard and t - L.guard < 0.12 then act("guard", 0.24); return end
	if bodyBusy("hthrow", 0.2) or bodyBusy("hthrow2", 0.2) or bodyBusy("hhurl", 0.2) then return end
	if L.combo.winds() then return end
	if L.pass.pose(t) or L.seize.pose(t) or L.haul.pose(t) then return end
	if L.has then
		local id, blend, phase = L.crush.hero()
		if not id and h.rear and bodyIs("hbrk") then return end
		act(id or L.gears.bends("htk", "htkl", "htkr"), blend or 0.46, phase)
		return
	end
	if bodyBusy("hmiss", 0.25) then return end
	if L.deep.pose(t, h) then return end
	if L.turns.pose(t, h) then return end
	if L.drive.pose(t, h) then return end
	if L.drive.aside(t, h) then return end
	if h.gear > 3 and L.gears.clip(t, h) then return end
	L.gears.home(t, h)
end
Anim.LEFT = { htk = true, htkl = true, htkr = true, hbrk = true, reachr = true, cruise2 = true, thrust2 = true, ease2 = true, carver = true }
Anim.left = function() return Anim.body ~= nil and Anim.LEFT[Anim.body.c.id] == true end
Anim.TWO = {}
for x in string.gmatch("kick6 leaprun cruise5 thrust4 climb3 dive3 kick4 kick3 ease4 pull3 over3 level3 level4 join1 join2 join3 look2 roll2 bankl bankr stream1 outl outr evenl evenr scoop kick5 wallkick wallkick2 wallrunl wallrunr rush4 fly4 veerl veerr out5 out6", "%w+") do Anim.TWO[x] = true end
Anim.two = function() return Anim.body ~= nil and Anim.TWO[Anim.body.c.id] == true end
local function flightClip(casting)
	local t, h = now(), L.hero
	local dt = L.world.tick(t)
	Anim.eyed = h ~= nil and L.eyes.o ~= nil
	L.poise.tick(t, casting)
	if L.slam then act(L.force.slam(t)); return end
	if L.flare then flares(); return end
	if L.hurt then
		if bodyBusy(L.hurt, Hit.EARLY[L.hurt]) then L.stillT = t; return end
		L.hurt = nil
	end
	if L.limbs.pose(t) then L.stillT = t; return end
	if h then
		if Anim.eyed then
			h.moodT = math.max(h.moodT or 0, t + 6)
			local m = Anim.body and Anim.body.c.id
			if m == "look1" or m == "look2" or m == "look3" or m and (string.sub(m, 1, 3) == "buf" or string.sub(m, 1, 4) == "gust") then act(Anim.body.c.to or "cruise3", 0.25) end
		end
		L.heroClip(t, h)
		local b = Anim.body
		if b and Anim.of(b.c.id) ~= b.c then act(b.c.id, 0.2, b.c.loop and bodyAge() / b.c.s % 1 or clamp(bodyAge() / b.c.s, 0, 0.99), true) end
		return
	end
	if L.seize.pose(t) or L.haul.pose(t) then L.stillT = t; return end
	if L.arms.has() then L.stillT = t; return end
	if Anim.cast then
		L.stillT = t
		if string.sub(Anim.cast, 1, 4) == "hold" and Anim.cast ~= "holdu" and Anim.cast ~= "holdd" then
			local v = flat(L.v)
			local s, on = len(v), Anim.body and L.HOLDS[Anim.body.c.id]
			if s > (on and 1.6 or 2.6) then
				local a, b = dot(v, L.f) / s, (v[1] * L.f[2] - v[2] * L.f[1]) / s
				local lies = bodyIs("fholdl") or bodyIs("fholdr")
				local id = math.abs(a) > math.abs(b) * (lies and 1.35 or on and 0.74 or 0.9) and (a > 0 and "fholdf" or "fholdb") or b > 0 and "fholdr" or "fholdl"
				if Anim.of(id).ready then
					if bodyIs(id) or on and bodyAge() < 0.4 then return end
					act(id, 0.42); return
				end
			elseif on then act(Anim.real("f" .. Anim.cast), 0.5); return end
		end
		Anim.gesture("f" .. Anim.cast); return
	end
	if L.deep.hangs() then L.stillT = t; return end
	for _, x in ipairs({ "perchup", "perchgo", "perchhop", "brake1", "brake2", "brake3", "aboutl", "aboutr", "brakel", "braker", "brakeh", "brakes", "walloff", "walloff2", "wallpalm", "wallpalm2", "wallflip", "wallflip2", "swingl", "swingr", "takeoff", "takeoff2", "pop1", "pop2", "dashl", "dashr", "dashf", "dashb", "catch1", "catch2", "sfly1", "sfly2", "cleave" }) do if bodyBusy(x, 0.35) then return end end
	if L.poise.fire(t, casting) then L.stillT = t; return end
	if L.world.bang(t, casting) then L.stillT = t; return end
	if L.dir and bodyBusy(L.dir, 0.3) and (len(L.ip) < 0.3 and not BTN.jump.down and not BTN.low.down or bodyAge() < 0.3) then L.stillT = t; return end
	L.dir = nil
	if L.brace and t - L.brace < 0.12 and not casting then L.stillT = t; act("brace", 0.25); return end
	local v = flat(L.v)
	if t > (L.moodT or 0) or not L.mood then L.moodT, L.mood = t + 4.5 + 6 * math.random(), L.world.mood() or Anim.pick(table.unpack(HANGS)) end
	local rest = L.mood
	if not casting and L.v[3] < -0.9 and BTN.low.down and L.settled and L.ground / -L.v[3] < 0.5 and not (L.water and L.water < L.ground) then L.stillT = t; act(leg() and "reach2" or "reach", 0.3); return end
	local s, id, up = len(v), rest, L.v[3]
	if not casting and s > 5 and s < 24 and len(L.ip) > 0.5 and L.drive.round and dot(L.ip, v) < -0.3 * s and math.abs(up) < 4 and t - (L.swingT or -9) > 1.2 and t - L.brakeT > 1 and t - L.t0 > 1 and not L.ride then
		L.swingT, L.stillT, L.dir = t, t, nil
		act(wrap(yawOf(unit(L.ip)) - L.yaw) > 0 and "swingl" or "swingr", 0.2)
		return
	end
	if not casting and Anim.body and bodyAge() > 0.5 then
		local stop = STOPS[Anim.body.c.id]
		if stop and L.world.ends(Anim.body.c.id, s) then
			stop = ENDS[stop] and Anim.pick(table.unpack(ENDS[stop])) or stop
			L.dir, L.stopT = stop, t; act(stop, 0.24)
			return
		end
		if s < 2.5 and math.abs(L.spinT or 0) > 2.4 and t - (L.pivT or -9) > 1 and not L.brace then
			L.pivT, L.dir = t, L.spinT > 0 and "turnl" or "turnr"
			act(L.dir, 0.2)
			return
		end
	end
	if s > (calm() and 3 or 1.8) then
		local a, b = dot(v, L.f) / s, (v[1] * L.f[2] - v[2] * L.f[1]) / s
		id = a > 0.6 and "ahead" or a < -0.6 and "back" or b > 0 and "right" or "left"
		if math.min(math.abs(a), math.abs(b)) > (Anim.body and SLANT[Anim.body.c.id] and 0.3 or 0.45) then
			if a > 0 then id = b > 0 and "aheadr" or "aheadl" else id = b > 0 and "backr" or "backl" end
		end
	end
	if len(L.ip) < 0.1 and t - math.max(L.stopT or -9, L.brakeT) < 2.2 then id = rest end
	if (L.nose or 0) > (bodyIs("climb2") and 0.3 or 0.5) and s + math.abs(up) > 4 and up > 0 and L.noseUp then id = "climb2"
	elseif math.abs(up) > ((up > 0 and bodyIs("up") or up < 0 and sinks()) and 1.8 or 3) and math.abs(up) > s * (up > 0 and 0.8 or sinks() and 0.6 or 0.85) then id = up > (bodyIs("climb2") and 17 or 22) and "climb2" or up > 0 and "up" or leg() and "down2" or "down" end
	id = L.world.way(id, s)
	if L.world.lean(t, dt, id == rest and not casting) then return end
	if id ~= rest or casting or math.abs(L.v[3]) > 1.5 then L.stillT = t
	else
		for _, x in ipairs(IDLES) do if bodyBusy(x, 0.35) then L.stillT = t; return end end
		if t - L.stillT > L.nap then
			L.stillT, L.nap = t, 8 + 9 * math.random()
			act(Anim.pick("idle6", table.unpack(IDLES)), 0.5)
			return
		end
	end
	local go = STARTS[id]
	if go and bodyBusy(go, 0.2) then return end
	local by = Anim.body and Anim.body.c
	if by and by.to == id and TURNED[id] and bodyBusy(by.id, 0.2) then return end
	if not bodyIs(id) and t - (L.clipT or -9) > 0.35 then
		L.clipT = t
		local over = by and TURNED[by.id] and TURNED[by.id][id]
		if over and Anim.of(over).ready then act(over, 0.22)
		elseif go and calm() then act(go, 0.25)
		else act(id, go and bodyIs(go) and 0.3 or not Anim.body and 0.35 or id == rest and 1.0 or 0.42) end
	end
end

L.lie = function(dir, s, k)
	local a = 0
	for i = 2, #LIE do
		local p, q = LIE[i - 1], LIE[i]
		if s <= q[1] then a = p[2] + (q[2] - p[2]) * (s - p[1]) / (q[1] - p[1]); break end
	end
	local z = clamp(dir[3], -1, 1)
	a = a * (z < 0 and clamp(1 + 3.2 * z, 0, 1) or 1 - z)
	a = math.max(a - clamp(dot(L.felt or { 0, 0, 0 }, dir) * 0.45, -20, 12) * (k or 1), 0)
	return clamp(PI / 2 - math.asin(z) - math.rad(a), -0.6, PI)
end

local function heroFly(cam, ip, ahead, dt)
	local t, h = now(), L.hero
	L.gears.fly(h)
	if h.fresh and t >= (h.open or h.burst) then
		h.fresh, h.open = false, nil
		local gear = h.gear
		if h.goal then
			if h.kicked or dot(cam.f, h.facade.n) < -0.5 then h.dir = h.goal else h.facade = nil end
			h.goal = nil
		end
		if gear > 3 then L.gears.burst(h) else
		h.speed = math.max(h.speed, h.surge and h.speed + 12 or CFG.hero_speed * 0.75)
		ring(along(L.p, h.dir, 1.4), h.dir, 1.4 + 0.3 * gear, 1.1 + 0.2 * gear, 12 + 2 * gear)
		for i = 1, 1 + gear do Fx.after(0.045 * i, function() if L.hero then ring(along(L.p, L.hero.dir, 2), L.hero.dir, 1.8 + 1.1 * i, 0.9 + 0.25 * i, 12 + 2 * i, math.max(0.5 - 0.09 * i, 0.12)) end end) end
		if h.surge then
			sound("surge", 0.9 + 0.1 * gear, L.p)
			if not h.over and gear > 1 then Fx.after(0.12, function() if L.hero then sound("boom", 0.3 + 0.2 * gear, L.p) end end) end
		else sound("boom", h.ran and 0.65 or 0.95, L.p) end
		rumble(0.35, 0.9)
		Cam.kick = -3 - 2 * gear
		local below, wet = groundUnder(L.p, 14), L.water ~= nil and L.water < L.ground
		if below < 12 and not wet and not L.deep.on then
			local c, near = { L.p[1], L.p[2], L.p[3] - 0.95 - below }, 1 - below / 14
			Fx.air(c, 6 + 5 * gear, 0.6, near, 2)
			Fx.front({ c[1], c[2], c[3] + 1 }, 6 + 2 * gear, 0.6 * near, true)
			if below < 2.5 then
				local q, up = Fx.under_(c)
				Fx.smear(q, up, L.f, 1.4, 1.8, 20, 0.35, "dust")
			end
			Fx.gust(12 + 5 * gear, 0.8)
			Fx.blow(c, 1.6, 0.6)
		end
		end
	end
	if t < h.burst and h.kicked then
		L.move.lead("pose", scale(h.kicked, 16 * smooth((t - h.t0 - 0.13) / 0.08)))
		return
	end
	if t < h.burst and h.ran then
		h.speed = h.speed + (26 - h.speed) * ease(7, dt)
		local go = scale(h.dir, h.speed)
		go[3] = go[3] * smooth((t - h.t0 - 0.06) / 0.12)
		L.move.lead("pose", mix(L.v, go, ease(11, dt)))
		return
	end
	if t < h.burst and not h.surge then
		L.move.lead("pose", mix(L.v, along({ 0, 0, 0.6 }, h.dir, -1.6), ease(7, dt)))
		h.dir = L.level(cam.f)
		if h.dir[3] > -0.54 then
			h.dir[3] = math.max(h.dir[3], math.min((1.5 - math.min(L.ground, L.water or 99)) * 0.033, 0.3))
			h.dir = unit(h.dir)
		end
		return
	end
	local bent = L.eyes.steer(cam, dt)
	local want = L.eyes.o and unit(bent, h.dir) or L.level(bent)
	if h.spent and not BTN.jump.raw then h.spent = nil end
	local c = h.course
	if c then
		local x, y = BTN.move()
		if math.abs(x - c.x) + math.abs(y - c.y) > 0.35 or t - c.t > 0.5 and math.abs(x) > 0.4 or BTN.looks() > 0.25 or BTN.low.down or BTN.jump.down and not h.spent or h.strike or h.facade or L.eyes.o
			or t - c.t > 0.7 and dot(unit(want), c.dir) > 0.997 then
			h.course = nil
			log(string.format("check: out of the run, %.1f s straight on, %.0f deg up, %.0f m/s", t - c.t, math.deg(math.asin(clamp(h.dir[3], -1, 1))), h.speed))
		else want = { c.dir[1], c.dir[2], c.dir[3] } end
	end
	local held = BTN.low.down and now() - BTN.low.since > CFG.settle.fast
	local own = unit(want)[3]
	L.lowT, L.settled = nil, nil
	if BTN.jump.down and not h.spent then want[3] = want[3] + 0.8 end
	if BTN.low.down then want[3] = want[3] - 0.8 end
	if held and not L.deep.on and not h.strike then
		local side = len(flat(want))
		if want[3] > -0.65 * side then want[3] = -0.65 * side end
	end
	if h.facade then want = Wall.climb(cam, want) end
	want = unit(want, h.dir)
	if h.strike then
		if h.mark and len(minus(h.mark, L.p)) > 12 then h.strike = L.steep(minus(h.mark, L.p)) end
		want = h.strike
	end
	local runs = L.sprint.comes(h, want)
	h.plunge = not runs and not L.deep.on and want[3] < (h.plunge and -0.42 or -0.54) and (not BTN.low.down or held or h.strike ~= nil or own < -0.54)
	if h.plunge or runs then L.floorZ = nil
	else
		local keep = 0.45 + clamp((h.speed - 80) / 120, 0, 1) + 3 * clamp((h.speed - 240) / 200, 0, 1) - 0.3 * clamp((-want[3] - 0.2) / 0.2, 0, 1)
		local least = L.follow(dt, -want[3], keep) / math.max(h.speed, 20)
		if want[3] < least then want[3] = math.min(least, 0.6); want = unit(want, h.dir) end
	end
	local axis = cross(h.dir, want)
	local angle = math.atan2(len(axis), dot(h.dir, want))
	local tip = math.abs(math.asin(clamp(want[3], -1, 1)) - math.asin(clamp(h.dir[3], -1, 1)))
	local most = CFG.hero_turn * clamp(90 / math.max(h.speed, 1), 0.6, 1)
	most = most + math.max(CFG.hero_tip - most, 0) * clamp(tip / math.max(angle, 0.05), 0, 1)
	h.wish, h.look = want, cam.f
	if angle > 2.7 then axis = { 0, 0, (L.spinT or 0) < 0 and -1 or 1 } end
	local eager, quick = L.gears.soft(h, angle)
	local wish = angle > 1e-3 and scale(unit(axis, cam.u), math.min(angle * eager, most)) or { 0, 0, 0 }
	h.w = mix(h.w or { 0, 0, 0 }, wish, ease(quick, dt))
	h.w = along(h.w, h.dir, -dot(h.w, h.dir))
	h.dir = unit(qrot(qvec(scale(h.w, dt)), h.dir), h.dir)
	L.drive.nears(h, dt)
	if h.gear > 3 then L.gears.speed(h, angle, dt) else
	local gears = CFG.hero_gears
	local top = L.drive.top(h)
	top = top * (1 - CFG.gear_cost * clamp(math.abs(h.turn) / 1.6, 0, 1))
	top = L.drive.slope(h, top)
	h.top = top
	h.speed = h.speed + (top - h.speed) * ease(h.speed < top and L.gears.rise(h) or 1.2, dt)
	end
	if h.strike and h.dir[3] < -0.3 then h.speed = math.max(h.speed, math.min((h.speed0 or h.speed) + CFG.slam_gain * (t - (h.strikeT or t)), CFG.slam_fast)) end
	L.move.lead("pose", along(scale(h.dir, h.boost and h.speed * h.boost or h.speed), L.drive.slides(h, ip, cam, dt), 1))
	L.dip.steers(h, dt)
	L.deep.steers(h, dt)
	if h.speed > 90 and h.gear > 1 and not h.loud and not L.deep.on then
		h.loud = true
		for i = 0, 2 do Fx.after(0.05 * i, function() if L.hero then ring(along(L.p, L.hero.dir, 1.5), L.hero.dir, 1.5 + 0.9 * i, 1.3 + 0.2 * i, 13 + 3 * i, 0.55 - 0.1 * i) end end) end
		rumble(0.25, 0.6)
	elseif h.speed < 80 then h.loud = nil end
	if h.gear < 4 and h.speed > 125 and not L.deep.on and t > (h.cone or 0) then
		h.cone = t + (0.7 + 1.1 * math.random()) * clamp(277 / h.speed, 0.6, 1)
		ring(along(L.p, h.dir, 0.1 * h.speed), h.dir, 1.2 + 0.7 * math.random(), 0.9, 10, 0.3)
	end
	if h.speed > 34 and not L.roar then L.roar = loopStart("roar", 0.9); L.roar.also = loopStart("trail", 0.8) end
end

E.keepHanging, E.boneTag, E.calm, E.flightClip, E.heroFly = keepHanging, boneTag, calm, flightClip, heroFly
end
