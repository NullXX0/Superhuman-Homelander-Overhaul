-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local CFG, wrap, L, clamp, ease, face, BTN, now, Anim, len, flat = E.CFG, E.wrap, E.L, E.clamp, E.ease, E.face, E.BTN, E.now, E.Anim, E.len, E.flat
local ray, plus, roof, ledge, minus, compass, act, exists, call, log = E.ray, E.plus, E.roof, E.ledge, E.minus, E.compass, E.act, E.exists, E.call, E.log
local bodyBusy, yawOf, unit, Fx, sound, velocity, along, me, scale = E.bodyBusy, E.yawOf, E.unit, E.Fx, E.sound, E.velocity, E.along, E.me, E.scale
local mix, dot, cross, coords, SOLID, rumble, dust, stick, smooth = E.mix, E.dot, E.cross, E.coords, E.SOLID, E.rumble, E.dust, E.stick, E.smooth
local bodyAxes, waterUnder, place = E.bodyAxes, E.waterUnder, E.place

local Perch = { said = 0, lead = CFG.perch.lead }
local C = CFG.perch
local function turnTo(o, yaw, most, dt)
	local d = wrap(yaw - L.yaw)
	o.spin = o.spin + (clamp(d * 7, -most, most) - o.spin) * ease(10, dt)
	face(L.yaw + o.spin * dt)
end
local function wants() return BTN.grab.down or BTN.eyes.down or BTN.clap.down or BTN.rs.down or BTN.hand.down end
local function start(cam)
	local t = now()
	if BTN.low.hit then Perch.tapT = t elseif Perch.tapT and t - Perch.tapT > (BTN.low.down and C.tap or C.tap + 0.45) then Perch.tapT = nil end
	if C.on <= 0 or not Perch.tapT or BTN.low.down or L.hero or L.slam or L.sink or L.stun or L.catch or Perch.broken or L.arms.has() or not Anim.of("perch").ready or not Anim.of("perchin").ready then return false end
	if t - L.t0 < 0.8 or t < (Perch.nextT or 0) or wants() or E.H() or L.seize.o or L.haul.o or L.eyes.o or L.clap or L.combo.busy() then return false end
	if Perch.falls then return false end
	Perch.nextT = t + 0.1
	if len(flat(L.v)) > C.speed and not ray(L.p, plus(L.p, { 0, 0, -2.3 }), 2) then return false end
	local g = roof(cam) or len(flat(L.v)) <= C.speed and L.v[3] > -12 and ledge(cam)
	if not g then return false end
	local from = L.p
	if ray(from, { g.at[1], g.at[2], g.at[3] + 0.9 }, 1) then return false end
	local o = {
		what = g.what, at = g.at, out = g.out, e = g.e, on = g.on, room = g.room, story = g.story, t0 = t, spin = 0, side = 0, tilt = { 0, 0 }, was = g.v or { 0, 0, 0 }, vcar = g.v or { 0, 0, 0 },
		off = { from[1] - g.at[1], from[2] - g.at[2], from[3] - g.at[3] - 1 }, v = minus(L.v, g.v or { 0, 0, 0 }), a = { L.a[1], L.a[2], L.a[3] }, weightT = t + 5, jump = 0, late = 0, strikes = true,
	}
	local d = len(o.off)
	o.s = clamp(d / 3.2, 0.34, 0.55)
	if o.what == "ride" then o.head, o.yaw = compass(o.e, o.on) or 0, L.yaw end
	Perch.tapT = nil
	L.state.go("perch", o)
	if o.s > 0.4 then act("reach", 0.2) end
	return true
end
local function goes(o, how, clip, v)
	L.state.go("hover")
	L.move.lead("perch", v); L.brakeT = now()
	for i = 1, 3 do L.av[i] = 0 end
	if clip then act(clip, 0.2, nil, true) end
	Perch.nextT = now() + 0.6
	Perch.said = Perch.said + 1
	if Perch.said <= 60 then
		local e = o.e and o.what == "ride" and exists(o.e) and call("ENTITY::GET_ENTITY_MODEL", "h->u64", o.e)
		log(string.format("check: perch %s%s, room %.2f m, %.1f s, off by %s; the soles %.1f cm over it, most %.1f, the hip %.0f cm lower than standing; in one picture the hip %.0f cm, hand %.0f cm; way in %.2f m in %.2f s%s", o.what, o.story and " of the story" or "",
			o.room or 0, now() - o.t0, how, 100 * (o.sole or 0), 100 * (o.soleMost or 0), -100 * (o.hip or 0), 100 * o.jump, 100 * (o.handJump or 0), len(o.off), o.s,
			o.what == "ride" and string.format("; rode %s at %.0f m/s at most, the roof was %.0f cm off at most, put %.1f pictures ahead", tostring(e), o.fast or 0, 100 * o.late, Perch.lead) or ""))
	end
end
local function leaps(o, how, clip, wait, v)
	o.exit = { how = how, t = now() + wait, v = v }
	act(clip, 0.2, nil, true)
end
local LOOKS = { "perchl", "perchr", "perchd" }
local BURNS = { "perchlook0", "perchlook1", "perchlook2", "perchlook3", "perchlook4", "perchlook5", "perchlook6", "perchlook7", "perchlook8", "perchlook9", "perchlook10" }
local function clipOf(o, cam, t)
	local b = Anim.body
	local id = b and b.c.id or ""
	if not o.fold then
		if t - o.t0 < o.s - 0.28 then return end
		o.fold = true
		act("perchin", 0.16)
	end
	if bodyBusy("perchin", 0.22) then return end
	local age = t - o.t0
	if L.eyes.o then act(BURNS[tonumber(string.sub(L.eyes.level(cam.f, string.sub(id, 1, 9) == "perchlook" and string.sub(id, 6) or nil), 5)) + 1], 0.25); return end
	local cast = Anim.cast
	if cast then
		if cast ~= o.cast then o.castT = t end
		local row = string.sub(cast, 1, 3) == "vol"
		local arm = cast == "burst" and (t - o.castT < 0.17 and "perchclapin" or "perchclap") or cast == "clapin" and "perchclapin" or cast == "clapl" and "perchclapl" or cast == "clap" and "perchclap" or (row or cast == "hurl" or string.sub(cast, 1, 5) == "throw" or string.sub(cast, 1, 5) == "flick") and "perchthrow" or "perchhold"
		if cast ~= o.cast or row and not bodyBusy("perchthrow", 0.4) then o.throwT = t + (cast == "hurl" and 0.1 or 0) end
		if arm == "perchthrow" and o.throwT then if t >= o.throwT then o.throwT = nil; act(arm, 0.08, nil, true) end elseif arm ~= "perchthrow" or not bodyBusy(arm, 0.25) then act(arm, arm == "perchclap" and 0.05 or arm == "perchhold" and 0.3 or 0.18) end
		o.cast, o.weightT = cast, t + 3
		return
	end
	o.cast = nil
	for _, x in ipairs({ "perchthrow", "perchclap", "perchswl", "perchswr" }) do if bodyBusy(x, 0.35) then return end end
	if o.what == "ride" and (o.fast_ or 0) > C.hold then
		local s = o.side
		id = s > 0.25 and "perchrl" or s < -0.25 and "perchrr" or math.abs(s) < 0.15 and "perchride" or id
		if id ~= "perchrl" and id ~= "perchrr" then id = "perchride" end
		act(id, 0.5)
		return
	end
	local yaw, pitch = wrap(yawOf(unit(flat(cam.f), L.f)) - L.yaw), math.asin(clamp(cam.f[3], -1, 1))
	local want = pitch < (id == "perchd" and -0.42 or -0.55) and math.abs(yaw) < 0.6 and "perchd" or yaw > (id == "perchl" and 0.35 or 0.5) and yaw < 2.4 and "perchl" or yaw < (id == "perchr" and -0.35 or -0.5) and yaw > -2.4 and "perchr" or "perch"
	if want ~= o.want then o.want, o.wantT = want, t end
	if t - o.wantT > 0.12 or id == "perchin" then id = want end
	if want == "perch" and id == "perch" and t > o.weightT and age > 2 and math.abs(o.spin) < 0.1 then
		o.weightT = t + C.shift * (0.7 + 0.7 * math.random())
		o.foot = not o.foot
		act(o.foot and "perchswl" or "perchswr", 0.25, nil, true)
		Fx.after(0.7, function() if L.perch == o then sound("touch", 0.16, o.at) end end)
		return
	end
	local known = id == "perch"
	for _, x in ipairs(LOOKS) do known = known or id == x end
	act(known and id or "perch", 0.45)
end
local function tick(cam, dt)
	local o, t = L.perch, now()
	local age, ride = t - o.t0, o.what == "ride"
	local at, vcar, up = o.at, { 0, 0, 0 }, { 0, 0, 1 }
	if ride then
		local x, y, z, ux, uy, uz
		local alive = exists(o.e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", o.e) ~= true
		if alive then
			x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", o.e, o.on[1], o.on[2], o.on[3])
			ux, uy, uz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", o.e, o.on[1], o.on[2], o.on[3] + 1)
		end
		local why = not x and "it is gone" or uz - z < 0.6 and "it fell over" or (call("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", o.e) or 0) > 0.7 and "it sank" or nil
		if not why then
			vcar, up = velocity(o.e), { ux - x, uy - y, uz - z }
			at, o.here = { x, y, z }, { x, y, z }
			local jump = len(minus(at, along(o.at, vcar, dt)))
			if age > 0.1 and jump > 4 + 0.3 * len(vcar) then why = "it was put somewhere else"
			elseif len(vcar) > 3 and ray({ x, y, z + 0.8 }, along({ x, y, z + 0.8 }, vcar, 0.22), 1) then why = "something is in the way of the head" end
		end
		if why then goes(o, why, "perchgo", along({ o.was[1], o.was[2], 0 }, { 0, 0, 1 }, 4)); sound("whoosh", 0.5, L.p); return false end
		call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.e, me(), true)
		local head = compass(o.e, o.on) or o.head
		local turned = wrap(head - o.head)
		o.head = head
		if math.abs(turned) < 0.5 then face(L.yaw + turned); if o.yaw then o.yaw = wrap(o.yaw + turned) end end
		local gain = dt > 0 and scale(minus(vcar, o.vcar), 1 / dt) or { 0, 0, 0 }
		o.gain = mix(o.gain or { 0, 0, 0 }, len(gain) < 30 and gain or { 0, 0, 0 }, ease(4, dt))
		o.vcar = vcar
		o.fast_, o.fast = len(vcar), math.max(o.fast or 0, len(vcar))
		o.side = o.side + (clamp(-dot(o.gain, cross(L.f, { 0, 0, 1 })) / 4, -1, 1) - o.side) * ease(4, dt)
		local c = coords(me())
		if c and o.stood and age > 0.7 and dt > 0 then
			local d = flat(minus(minus(c, o.here), o.stood))
			o.late = math.max(o.late, len(d))
			if len(vcar) > 5 then Perch.lead = clamp(Perch.lead - clamp(dot(d, vcar) / (dot(vcar, vcar) * dt), -2, 2) * ease(1.5, dt), 0, 3) end
		end
		at = along(at, vcar, dt * Perch.lead)
	elseif t > (o.lookT0 or 0) then
		o.lookT0 = t + 0.5
		if age > 0.6 and not ray({ at[1], at[2], at[3] + 0.3 }, { at[1], at[2], at[3] - 0.4 }, SOLID) then
			o.none = (o.none or 0) + 1
			if o.none >= 2 then goes(o, "nothing is there any more", "perchgo", { 0, 0, 1 }); return false end
		else o.none = nil end
	end
	o.at, o.was = at, vcar
	if L.stun then goes(o, "a blow", nil, L.v); return false end
	local strikes = E.pad("X") or E.key("F")
	if strikes and not o.strikes then L.fights.raw = false; goes(o, "X", "perchgo", plus(vcar, { 0, 0, 2.5 })); return false end
	o.strikes = strikes
	if wants() then goes(o, "a power", "perchgo", plus(vcar, { 0, 0, 2.5 })); return false end
	local x = o.exit
	if x then
		if t >= x.t then
			goes(o, x.how, nil, plus(vcar, x.v))
			if x.how == "A" then
				sound("takeoff", 0.4, L.p)
				rumble(0.15, 0.3)
				dust({ at[1], at[2], at[3] + 0.05 }, 0.6)
			else sound("whoosh", 0.25, L.p) end
			if x.how == "B" then Perch.falls = { t = t } end
			return false
		end
	elseif age > 0.3 then
		local ip = stick(cam)
		L.ip = ip
		o.push = len(ip) > 0.5 and (o.push or t) or nil
		if BTN.jump.hit then leaps(o, "A", "perchup", 0.2, along(scale(ip, 3), { 0, 0, 1 }, C.jump))
		elseif BTN.low.hit and age > 0.5 then
			local way = len(ip) > 0.3 and unit(ip) or ride and { math.cos(o.head), math.sin(o.head), 0 } or o.out
			leaps(o, "B", "perchhop", 0.18, along(scale(way, C.hop), { 0, 0, 1 }, 2.2))
		elseif BTN.fast.hit or BTN.slam.hit then goes(o, BTN.fast.hit and "L3" or "Y", nil, vcar); return false
		elseif L.arms.has() then goes(o, "a weapon", "perchgo", plus(vcar, { 0, 0, 1.5 })); return false
		elseif o.push and t - o.push > 0.12 then leaps(o, "the stick", "perchgo", 0.14, along(scale(ip, 2.5), { 0, 0, 1 }, 1.6)) end
	else L.ip = { 0, 0, 0 } end
	local eye = yawOf(unit(flat(cam.f), L.f))
	local side = math.abs(wrap(eye - L.yaw))
	if Anim.cast or L.eyes.o then o.yaw = side > 0.35 and eye or nil; turnTo(o, o.yaw or L.yaw, 5, dt)
	else
		o.farT = side > 1.35 and (o.farT or t) or nil
		if o.farT and t - o.farT > 0.6 then o.yaw, o.farT = eye, nil; o.weightT = t + 3 end
		if o.yaw and not ride and math.abs(wrap(eye - yawOf(o.out))) < 0.9 then o.yaw = nil end
		local goal = o.yaw or not ride and yawOf(o.out) or L.yaw
		turnTo(o, goal, age < 0.8 and 6 or 2.6, dt)
	end
	local lean, bank = 0, 0
	if ride then
		local g = o.gain
		local r = cross(L.f, { 0, 0, 1 })
		lean = math.asin(clamp(dot(up, L.f), -0.6, 0.6)) * 0.7 + clamp(dot(g, L.f) * 0.022, -0.16, 0.2)
		bank = math.asin(clamp(dot(up, r), -0.6, 0.6)) * 0.7 + clamp(dot(g, r) * 0.02, -0.14, 0.14)
	end
	o.tilt[1] = o.tilt[1] + (lean - o.tilt[1]) * ease(6, dt)
	o.tilt[2] = o.tilt[2] + (bank - o.tilt[2]) * ease(6, dt)
	local k = smooth(clamp(age / o.s, 0, 1))
	L.a[1], L.a[2], L.a[3] = o.a[1] * (1 - k) + o.tilt[1], o.a[2] * (1 - k) + o.tilt[2], o.a[3] * (1 - k)
	L.av[1], L.av[2], L.av[3] = 0, 0, 0
	local u = clamp(age / o.s, 0, 1)
	local h, g = 2 * u ^ 3 - 3 * u ^ 2 + 1, (u ^ 3 - 2 * u ^ 2 + u) * o.s
	local _, _, s = bodyAxes(true)
	local was = L.p
	o.stood = { s[1] * k, s[2] * k, 0 }
	L.p = { at[1] + o.off[1] * h + o.v[1] * g + s[1] * k, at[2] + o.off[2] * h + o.v[2] * g + s[2] * k, at[3] + math.max(o.off[3] * h + o.v[3] * g, 0) + 1 - (1 - s[3]) * k }
	L.move.lead("perch", vcar); L.ground, L.water, L.felt, L.thrust = math.max(L.p[3] - 1 - at[3], 0), waterUnder(L.p), { 0, 0, 0 }, { 0, 0, 0 }
	if u >= 1 and not o.sat then
		o.sat = true
		sound("touch", 0.5, at); rumble(0.08, 0.18)
		dust({ at[1], at[2], at[3] + 0.03 }, 0.35)
	end
	if not o.exit then clipOf(o, cam, t) end
	place()
	o.jump = math.max(o.jump, len(minus(minus(L.p, was), scale(vcar, dt))))
	if t > (o.measT or 0) and age > 1 then
		o.measT = t + 0.5
		local low, hip = L.toes(), L.bone("SKEL_Pelvis")
		if hip and L.hip0 then o.hip = hip[3] - at[3] - L.hip0 end
		if low then o.sole = low - (L.h0 or 0.03); if math.abs(o.sole) > math.abs(o.soleMost or 0) then o.soleMost = o.sole end end
	end
	if age < 1.2 then
		local b, c = L.bone("SKEL_L_Hand"), coords(me())
		if b and c then
			local d = minus(b, c)
			if o.handAt then o.handJump = math.max(o.handJump or 0, len(minus(d, o.handAt))) end
			o.handAt = d
		end
	end
	return true
end
local function safe(f, ...)
	local ok, r = pcall(f, ...)
	if ok then return r end
	Perch.broken = true
	log("check: perch does not work, an ordinary landing from now on: " .. tostring(r))
	if L.perch then L.state.go("hover") end
	return false
end
Perch.start = function(cam) return safe(start, cam) end
Perch.tick = function(cam, dt) return safe(tick, cam, dt) end
Perch.hop = function()
	local f, t = Perch.falls, now()
	if not f then return end
	if L.state.at ~= "hover" or f.t < L.t0 or t - f.t > 25 or t - f.t > 0.35 and math.min(L.ground, L.water or 99) < CFG.settle.high + 0.5 or BTN.jump.hit or BTN.fast.hit or BTN.slam.hit then Perch.falls = nil; return end
	if t - f.t > 0.35 then
		f.since = f.since or t
		BTN.low.down, BTN.low.seen, BTN.low.since = true, t, f.since
	else BTN.low.down = false
	end
end

E.Perch = Perch
end
