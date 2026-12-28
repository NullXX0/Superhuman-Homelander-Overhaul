-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local L, CFG, Hit, Tk, Near, BTN, Anim, Pad, S = E.L, E.CFG, E.Hit, E.Tk, E.Near, E.BTN, E.Anim, E.Pad, E.S
local call, now, log, me, J, pad = E.call, E.now, E.log, E.me, E.J, E.pad
local clamp, smooth, len, unit, scale, along, plus, minus, mix, dot, flat, wrap, yawOf = E.clamp, E.smooth, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.dot, E.flat, E.wrap, E.yawOf
local coords, exists, ray, SOLID, velocity, setVelocity, setCoords = E.coords, E.exists, E.ray, E.SOLID, E.velocity, E.setVelocity, E.setCoords
local sound, rumble, shake, act, place, spring, face, heroOff, groundUnder = E.sound, E.rumble, E.shake, E.act, E.place, E.spring, E.face, E.heroOff, E.groundUnder
local C = CFG.board
local X = { said = 0 }
local SHUT = { door = 0.26, pull = 0.46, free = 0.60, out = 0.60, turn = 0.72, last = 1.08 }
local OPEN = { pull = 0.15, free = 0.30, out = 0.32, turn = 0.50, last = 0.88 }
local AFT = { pull = 0.20, free = 0.34, out = 0.34, turn = 0.46, last = 0.82, walk = 0.42, from = 0.26 }
local COLLAR = { { 0, 0.10, 0.55, 0.29 }, { 0.45, 0.37, 0.25, 0.33 }, { 1, 0.62, -0.10, 0.28 } }
local AWAY = 0.55

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: aboard, " .. string.format(...)) end end
local function yes(name, e) return call(name, "h->b", e) == true end
local function driver(e) local d = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1); return d and exists(d) and d or nil end
local function rides(e) return call("PED::IS_PED_IN_VEHICLE", "h,h,b,b,b->b", me(), e, false, false, true) == true end

local function look(o)
	if not o.half then
		local s = { e = o.e }
		Tk.middle(s)
		o.half, o.heart, o.ax = s.half, s.mid, { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
	end
	Tk.bulk.look(o)
	o.p = coords(o.e) or o.p
	return plus(o.p, o.mid)
end
local function fits(e)
	local k = Hit.sort(e)
	if not k or k.kind ~= "car" or Hit.saint(e) or Tk.grip.train(e) then return false end
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	if pop == 7 or pop == 8 and not Hit.lone(e) then return false end
	for _, m in ipairs(E.flying) do if m.e == e then return false end end
	if yes("ENTITY::IS_ENTITY_DEAD", e) or yes("ENTITY::IS_ENTITY_ATTACHED", e) or yes("FIRE::IS_ENTITY_ON_FIRE", e) or call("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", e, false, false) ~= true then return false end
	local d = driver(e)
	if d then return Hit.street(d) and yes("PED::IS_PED_HUMAN", d) end
	return call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", e, -1) == true
end
local function whom(cam)
	local all = {}
	for i, e in ipairs(Near.list(L.p, C.far, 2)) do
		if i > 200 then break end
		local o = { e = e, p = not Hit.mine[e] and coords(e) or nil }
		if o.p then
			local c = look(o)
			local d, r = minus(c, cam.p), math.max(o.half[1], o.half[2])
			local l = len(d)
			local flies = yes("ENTITY::IS_ENTITY_IN_AIR", e) and not ray(c, { c[1], c[2], c[3] - o.half[3] - 2.5 }, SOLID, e)
			local sea = flies and E.waterUnder(c)
			if sea and sea + 1 < o.half[3] + 2.5 then flies = false end
			local wide = math.atan2(0.6 * r, l)
			local miss = math.max(math.acos(clamp(dot(d, cam.f) / math.max(l, 0.1), -1, 1)) - (flies and wide or math.min(wide, 0.1)), 0)
			if not flies and dot(minus(c, L.p), flat(cam.f)) < 0 then miss = 9 end
			local gap = math.max(len(minus(c, L.p)) - r, 0)
			if miss < math.rad(flies and C.angle_air or C.angle) and gap < (flies and C.far or C.near) then o.flies, o.w = flies, gap * (1 + 3 * miss); all[#all + 1] = o end
		end
	end
	table.sort(all, function(a, b) return a.w < b.w end)
	for i = 1, math.min(#all, 4) do
		local o = all[i]
		if fits(o.e) and o.ax[3][3] > 0.35 then return o end
	end
	return nil
end
local function hips(e)
	local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag("SKEL_Pelvis"), 0, 0, 0)
	return x and { x, y, z } or nil
end
local function inside(o, q) local d = minus(q, o.p); return { dot(d, o.ax[1]), dot(d, o.ax[2]), dot(d, o.ax[3]) } end
local function within(o, v) for i = 1, 3 do if math.abs(v[i] - o.heart[i]) > o.half[i] + 0.3 then return false end end return true end
local function enters(e, flags) call("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", me(), e, 7000, -1, 1, flags) end
local function getting() return call("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", me()) == true end
local JACK, WARP = 8, 2
local sky
pcall(function() sky = vise.storage.get("skydoor") end)
local function learns(ok)
	sky = ok and "yes" or sky == "once" and "no" or "once"
	pcall(function() vise.storage.set("skydoor", sky) end)
end
local function halts(o, dt)
	local v = velocity(o.e) or o.v
	local s = len(flat(v))
	if not o.brakes then
		o.brakes, o.held = true, s
		local d = driver(o.e)
		if d then call("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", d, o.e, 27, 9000) end
		if s > 6 then sound("brake", 0.5, o.p) end
	end
	o.held = math.max(math.min(o.held, s) - C.halt * dt, 0)
	if s > 0.05 then local f = scale(unit(flat(v)), o.held); setVelocity(o.e, { f[1], f[2], v[3] }) end
	return o.held < 0.3
end
local function foot(t, walking)
	local w = X.foot
	local e = w.e
	if not exists(e) or yes("ENTITY::IS_ENTITY_DEAD", me()) or yes("PED::IS_PED_RAGDOLL", me()) then X.foot = nil; say("at the door: they or it are gone"); return false end
	local why = L.rights.away()
	if why == "cutscene" or why == "faded out" or why == "the game leads" and not w.t then X.foot = nil; say("at the door: %s", why); return false end
	local v = velocity(e) or { 0, 0, 0 }
	if not w.seen and len(flat(v)) > 0.05 and len(flat(v)) < 2.5 then setVelocity(e, { 0, 0, v[3] }) end
	if not walking and rides(e) then
		X.foot, X.mine, X.tap = nil, e, nil
		say("the game let them in by itself, %.1f s from the door to the seat, the %d. try", t - w.t0, w.n)
		return true
	end
	if not w.t then w.t, w.n = t, w.n + 1; enters(e, w.jack and JACK or 0) end
	if getting() then w.seen = w.seen or t; w.gone = nil else w.gone = w.gone or t end
	if BTN.push() < 0.3 then w.free = true end
	if w.free and BTN.push() > 0.6 and t - w.t0 > 0.5 and not w.seen then
		call("TASK::CLEAR_PED_TASKS", "h,b,b->", me(), false, false)
		X.foot = nil
		say("at the door: they went away")
		return false
	end
	if not w.seen and t - w.t > 1.5 and w.n < 2 then w.t = nil end
	if t - w.t0 > 9 or w.seen and w.gone and t - w.gone > 1 or w.n >= 2 and not w.seen and w.t and t - w.t > 2.5 then
		if not w.seen then call("TASK::CLEAR_PED_TASKS", "h,b,b->", me(), false, false) end
		X.foot = nil
		say("at the door: the game did not sit them down (%s, %d tries, somebody at the wheel: %s)", w.seen and "it had begun" or "it did not begin", w.n, tostring(w.jack))
		return false
	end
	return true
end
X.native = function() return X.o ~= nil and X.o.nat ~= nil end

local function at(o, v) return along(along(along(o.p, o.ax[1], v[1]), o.ax[2], v[2]), o.ax[3], v[3]) end
local function entry(o)
	local x, y, z = call("VEHICLE::_GET_ENTRY_POINT_POSITION", "h,h,i32->v3", me(), o.e, -1)
	if type(x) == "number" and type(y) == "number" and (x ~= 0 or y ~= 0) then
		local s = inside(o, { x, y, z or o.p[3] })
		local a = math.abs(s[1] - o.heart[1])
		if a > 0.2 and a < o.half[1] + 4 and math.abs(s[2] - o.heart[2]) < o.half[2] + 4 then return s, "by the game" end
	end
	for _, n in ipairs({ "door_dside_f", "door_pside_f" }) do
		local b = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", o.e, J(n))
		if type(b) == "number" and b >= 0 then x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", o.e, b) else x = nil end
		if x then
			local s = inside(o, { x, y, z })
			if within(o, s) and math.abs(s[1] - o.heart[1]) > 0.2 then return s, "by its bone" end
		end
	end
	return nil, "nobody knows"
end
local function hull(o, y, z)
	local c = o.heart[1]
	local q, _, _, e = ray(at(o, { c + o.side * 4.2, y, z }), at(o, { c, y, z }), SOLID, me())
	local w = q and e and Hit.whole(e) == o.e and math.abs(inside(o, q)[1] - c)
	return w and w > math.max(0.35, math.abs(o.seat[1] - c) + 0.2) and w < 3.8 and w or nil
end
X.seats = {}
local function seat(o)
	local model = tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", o.e))
	o.model = model
	local d = driver(o.e)
	local q = d and hips(d)
	if q then
		local s = inside(o, { q[1], q[2], q[3] + L.BELOW })
		if within(o, s) then o.seat, o.by = s, "by the driver" end
	end
	if not o.seat and X.seats[model] then local s = X.seats[model]; o.seat, o.by = { s[1], s[2], s[3] }, "from the last time" end
	local b = not o.seat and call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", o.e, J("seat_dside_f"))
	local x, y, z
	if type(b) == "number" and b >= 0 then x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", o.e, b) end
	local c, h = o.heart, o.half
	if x then
		local s = inside(o, { x, y, z })
		if within(o, s) then o.seat, o.by = s, "by its bone" end
	end
	o.seat = o.seat or { c[1] - (h[1] > 0.6 and 0.4 or 0) * math.min(h[1], 1), c[2] + (o.wing and 0.35 or o.heli and 0.05 or o.open and 0 or -0.12) * h[2], c[3] + 0.1 * h[3] }
	local mid = o.seat[1] - c[1]
	o.side = math.abs(mid) > 0.12 and (mid < 0 and -1 or 1) or dot(minus(L.p, o.p), o.ax[1]) < 0 and -1 or 1
	local wide = math.min(h[1], o.wing and 1.1 or o.open and 0.45 or 1.4)
	local s, by = entry(o)
	o.stand, o.doorBy = by == "by the game" and s or nil, by
	if s then o.side = s[1] < c[1] and -1 or 1 end
	local y = o.seat[2] - 0.05
	if o.wing or o.heli then
		o.doors = call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", o.e)
		if s and math.abs(o.seat[2] - s[2]) > 1.5 then o.aft = s[2]
		elseif not s and o.wing and h[2] > 8 then o.aft, o.side = o.seat[2] - 2.4, -1 end
		if o.aft then y = o.aft elseif o.doors == 0 then o.open = true end
	end
	o.door = { c[1] + o.side * ((hull(o, y, o.seat[3] + 0.25) or math.max(wide, math.abs(mid) + 0.45)) + AWAY), y, o.seat[3] + 0.25 }
end

X.off = function(why)
	local o = X.o
	if not o then return end
	X.o = nil
	Hit.mine[o.e] = nil
	if o.nat and not rides(o.e) then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false) end
	if o.brakes and not X.foot and exists(o.e) then local d = driver(o.e); if d then call("TASK::CLEAR_PED_TASKS", "h,b,b->", d, false, false) end end
	if o.up then
		Hit.seen[o.e] = now() + 1
		local rest = o.up - o.done
		if rest > 0 and L.on and not ray(L.p, along(L.p, { 0, 0, 1 }, rest + 1), SOLID, o.e) then L.p = along(L.p, { 0, 0, 1 }, rest); place() end
	end
	if o.pilot then Hit.mine[o.pilot] = nil end
	if o.tied and exists(o.e) then
		if yes("ENTITY::IS_ENTITY_ATTACHED", o.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", o.e, true, true) end
		call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o.e, true, true, false)
		setVelocity(o.e, o.v)
	end
	if o.opened and X.into ~= o and exists(o.e) then call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", o.e, o.side < 0 and 0 or 1, false) end
	if X.into ~= o then say("%s after %.1f s, %s", type(why) == "string" and why or "off", now() - o.t0, o.t1 and "at the door" or "on the way") end
end
X.ask = function(cam, casting)
	if X.o then return true end
	if C.far <= 0 or not BTN.slam.hit or casting or L.has or BTN.gun or L.slam or L.sink or L.stun or L.flare or L.deep.on or L.eyes.o or L.clap or L.fight or L.pin.o or L.hero and (L.hero.strike or L.hero.wall) then return false end
	if not (Anim.of("cboard").ready and Anim.of("cboard2").ready) then return false end
	local o = whom(cam)
	if not o then return false end
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", o.e)
	local function is(w) return call(w, "u64->b", model) == true end
	o.wing, o.heli = is("VEHICLE::IS_THIS_MODEL_A_PLANE"), is("VEHICLE::IS_THIS_MODEL_A_HELI")
	o.open = not (o.wing or o.heli or is("VEHICLE::IS_THIS_MODEL_A_CAR"))
	seat(o)
	local sea = not o.flies and E.waterUnder({ o.p[1], o.p[2], o.p[3] + 1 })
	o.feet = not o.flies and not is("VEHICLE::IS_THIS_MODEL_A_BOAT") and not (sea and sea < 3 and sea < groundUnder(o.p, 4) - 0.3)
	if o.feet and o.stand then o.door[1], o.door[2] = o.stand[1], o.stand[2] end
	local way = L.chase.route(L.p, at(o, o.door), o.e)
	if not way then say("no way to a machine %.0f m away", len(minus(o.p, L.p))); return false end
	BTN.slam.hit = false
	local t = now()
	o.t0, o.v, o.v0 = t, velocity(o.e) or { 0, 0, 0 }, len(velocity(o.e) or { 0, 0, 0 })
	if L.hero then heroOff() end
	L.catch, L.toss, L.floorZ, L.ride, L.spinT, L.flare = nil, nil, nil, nil, 0, nil
	L.kick, L.kicked = math.min(L.kick or t, t), true
	X.o = o
	Hit.mine[o.e] = true
	L.chase.starts(o, way, scale(L.v, math.min(1, 160 / math.max(len(L.v), 1))))
	if Anim.of("frush").ready then act("frush", 0.12) end
	L.bend.pulse(-0.06, 0.05, 0.25)
	sound("whoosh", 0.7, L.p)
	rumble(0.05, 0.15)
	say("the door %s: %.1f m %s of the seat, on the %s, %.1f m out; %s doors, model %s", o.doorBy, math.abs(o.door[2] - o.seat[2]), o.door[2] < o.seat[2] and "behind" or "ahead", o.side < 0 and "left" or "right", math.abs(o.door[1] - o.heart[1]), tostring(o.doors or "?"), o.model)
	say("a %s %.0f m away at %.0f m/s, the seat %s, %s at the wheel", o.wing and "plane" or o.heli and "helicopter" or o.open and "saddle or boat" or "car", len(minus(o.p, L.p)), o.v0, o.by or "by its box", driver(o.e) and "somebody" or "nobody")
	return true
end

local function opens(o)
	if o.flies and sky ~= "no" and not o.tried then
		o.tried, o.t1, o.tied = true, now(), true
		o.v = velocity(o.e) or o.v
		o.q, o.fly, o.pilot = { o.p[1], o.p[2], o.p[3] }, nil, driver(o.e)
		call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o.e, false, false, false)
		Anim.body = nil
		o.nat = { t0 = now() }
		enters(o.e, JACK + WARP)
		return
	end
	o.nat = nil
	local t = now()
	o.t1, o.T = t, o.aft and AFT or o.open and OPEN or SHUT
	if not o.tied then o.v = velocity(o.e) or o.v end
	o.from = minus(L.p, at(o, o.door))
	o.pilot = driver(o.e)
	o.q, o.fly = { o.p[1], o.p[2], o.p[3] }, nil
	if o.flies then
		o.tied = true
		call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o.e, false, false, false)
	end
	act(o.open and not o.aft and "cboard2" or "cboard", 0.1, o.aft and AFT.from / Anim.of("cboard").s or nil, true)
	sound("touch", 1, L.p)
	rumble(0.08, 0.4)
end
local function hand(o, k)
	local a, b = COLLAR[1], COLLAR[2]
	if k > b[1] then a, b = b, COLLAR[3] end
	local q = clamp((k - a[1]) / (b[1] - a[1]), 0, 1)
	local f = unit(flat(scale(o.ax[1], -o.side)), L.f)
	local function at_(i) return a[i] + (b[i] - a[i]) * q end
	return along(along(along(L.p, { f[2], -f[1], 0 }, at_(2)), f, at_(3)), { 0, 0, 1 }, at_(4) - 0.45)
end
local function pulls(o, t)
	local d = o.pilot
	if not d or not exists(d) then return end
	local out = scale(o.ax[1], o.side)
	if not o.outT then
		if (o.tries or 0) == 0 or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d, false, false, true) == true then
			o.tries = (o.tries or 0) + 1
			if o.tries == 1 then
				Hit.mine[d] = true
				Tk.cry(d, "GENERIC_FRIGHTENED_HIGH")
				call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", d, false, false)
			elseif o.tries < 4 then call("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", d)
			elseif o.tries < 7 then call("PED::KNOCK_PED_OFF_VEHICLE", "h->", d) end
			return
		end
		o.outT = t
		setCoords(d, hand(o, 0))
	end
	local T, u = o.T, t - o.t1
	local limp = yes("PED::IS_PED_RAGDOLL", d)
	if not limp then
		o.flings = (o.flings or 0) + 1
		Tk.fling(d, o.flings, 3000, 5000)
	elseif not o.limpT then o.limpT = t; say("the driver is limp after %.2f s, at the %d. try", t - o.outT, o.flings or 0) end
	local function goes(v)
		setVelocity(d, v)
		local c = not limp and coords(d)
		if c then setCoords(d, along(c, v, math.max(S.dt or 0.016, 0.004))) end
	end
	if u < T.free then
		local c, dt = coords(d), math.max(S.dt or 0.016, 0.004)
		local way = c and minus(hand(o, clamp((u + dt - T.pull) / (T.free - T.pull), 0, 1)), c) or { 0, 0, 0 }
		goes(along(o.v, unit(way, { 0, 0, 1 }), math.min(len(way) / dt, 14)))
	elseif not o.freeT or t - o.freeT < (limp and t - (o.limpT or t) > 0.1 and 0.1 or 0.35) then
		if not o.freeT then o.freeT = t; sound("whoosh", 0.7, L.p); rumble(0.1, 0.5) end
		goes(along(along(along(o.v, out, 6), o.ax[2], -3), { 0, 0, 1 }, 2))
	elseif Hit.mine[d] then Hit.mine[d] = nil end
end
local function lies(lean, dt)
	spring(L.a, L.av, { lean, 0, 0 }, 220, 1, dt)
	L.at = { L.a[1], L.a[2], L.a[3] }
	L.turnOver(dt)
	place()
end
local function turns(to, dt, k)
	L.spinT = clamp(wrap(yawOf(to) - L.yaw) * k, -14, 14)
	face(L.yaw + L.spinT * dt)
end
local function rise(u) return u < 0.15 and 0 or u < 0.4 and 0.4 * ((u - 0.15) / 0.25) ^ 1.6 or 0.4 + 2.56 * (u - 0.4) + 9 * (u - 0.4) ^ 2 end
local function leaves(o, t, dt)
	if o.done < 1 and (not o.aside or (o.gone or 0) < 0.8 * o.aside) then o.v = velocity(o.e) or o.v; look(o) end
	local next_ = math.min(rise(t - o.t0 - (o.aside and 0.2 or 0)), o.done + math.sqrt(16 + 50 * math.max(o.up - o.done, 0)) * dt, o.up)
	local v = along(o.v, { 0, 0, 1 }, (next_ - o.done) / math.max(dt, 0.004))
	o.done = next_
	if o.aside then
		local u = t - o.t0
		local x = o.aside * smooth((u - 0.1) / 0.3)
		v = along(v, o.ax[1], o.side * (x - (o.gone or 0)) / math.max(dt, 0.004))
		o.gone = x
		if u > 0.08 and not o.full then o.full = true; call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", o.e, o.side < 0 and 0 or 1, false, true) end
	end
	local step = scale(v, dt)
	for z = 0, 0.6, 0.6 do
		local a = { L.p[1], L.p[2], L.p[3] + z }
		local q, n = Hit.ray(a, along(plus(a, step), unit(v), 0.5))
		if q and dot(n, v) < 0 then
			L.move.lead("board", along(v, n, -dot(v, n)))
			o.done = o.up
			X.off("something is in the way out")
			L.brakeT = t
			lies(0, dt)
			return
		end
	end
	L.move.lead("board", v); L.p = plus(L.p, step)
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.e, me(), true)
	lies(0, dt)
	if o.done >= o.up then X.off("over the roof") end
end
X.tick = function(cam, dt)
	local o, t = X.o, now()
	for _, n in ipairs({ "grab", "fire", "eyes", "hand", "clap", "slam" }) do BTN[n].hit = false end
	BTN.hand.spent = true
	if not exists(o.e) or yes("ENTITY::IS_ENTITY_DEAD", o.e) then o.done = o.up; X.off("it is gone, or a wreck"); L.brakeT = t; place(); return end
	if o.up then leaves(o, t, dt); return end
	if not o.t1 then
		look(o)
		o.v = velocity(o.e) or o.v
		if BTN.jump.hit or BTN.low.hit or BTN.fast.hit then X.off("they wanted something else"); L.brakeT = t; place(); return end
		local goal = at(o, o.door)
		if not o.flies then
			local g = ray({ goal[1], goal[2], goal[3] + 1 }, { goal[1], goal[2], goal[3] - (o.feet and 8 or 2) }, SOLID, o.e)
			if o.feet then goal[3] = (g and g[3] or o.stand and at(o, o.stand)[3] or goal[3] - 1.02) + 1.02
			elseif g then goal[3] = math.max(goal[3], g[3] + 1.02) end
		end
		local was = L.p
		local still = o.feet and halts(o, dt)
		local rest = L.chase.step(o, goal, o.v, dt)
		o.fly = scale(minus(L.p, was), 1 / math.max(dt, 0.004))
		L.move.lead("board", o.fly)
		if not rest then X.off("there is no way to it"); L.brakeT = t; place(); return end
		if o.feet then
			if rest < 1.5 and not o.calm then o.calm = true; act("hang1", 0.25) end
			if rest < 0.3 and still and math.abs(L.a[1]) < 0.08 then L.move.lead("board", { 0, 0, 0 }); L.p = goal; X.over_ = o
			elseif t - o.t0 > C.time then X.off("it does not stop"); L.brakeT = t; place(); return end
		elseif rest < 0.35 then opens(o)
		elseif t - o.t0 > C.time then X.off("it is too fast"); L.brakeT = t end
		if o.aft and rest < 7 and not o.feet and not o.opened then
			o.opened, o.wide = true, true
			call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", o.e, o.side < 0 and 0 or 1, false, false)
			sound("crunch", 0.5, goal)
		end
		turns(rest < 6 and scale(o.ax[1], -o.side) or unit(flat(o.fly), L.f), dt, 14)
		lies(o.feet and (rest < 2.5 and 0 or 0.4) or rest < 6 and 0.1 or 0.5, dt)
		return
	end
	local u, T = t - o.t1, o.T
	if o.nat then
		o.q = along(o.q, o.v, dt)
		o.p = o.q
		L.move.lead("board", o.v); L.p = at(o, o.door)
		place()
		if getting() then o.nat.seen = o.nat.seen or t end
		if rides(o.e) then
			X.over_ = o
		elseif not o.nat.seen and u > 0.35 or u > 8 then
			learns(false)
			say("in the air the game does not let them in (%s after %.1f s): with our own clips", o.nat.seen and "begun, but not seated" or "not begun", u)
			call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
			o.nat = nil
			E.hang()
			opens(o)
			L.awake()
		elseif ray(L.p, along(L.p, o.v, 0.8), SOLID, o.e) then
			X.off("something is in the way"); L.brakeT = t; E.hang(); place(); act("hang1", 0); L.awake()
		end
		return
	end
	if o.tied then
		o.q = along(o.q, o.v, dt)
		o.p = o.q
		local s = len(o.v)
		if ray(L.p, along(L.p, o.v, 0.5 + 6 / math.max(s, 1)), SOLID, o.e) then X.off("something is in the way"); L.brakeT = t; place(); return end
	else
		look(o)
		if u < T.pull then o.v = velocity(o.e) or o.v
		elseif len(o.v) > 3 then
			local real, c = velocity(o.e) or o.v, plus(o.p, o.mid)
			if len(real) < 0.5 * len(o.v) or ray(c, along(c, unit(o.v, L.f), math.max(o.half[1], o.half[2]) + 0.4 * len(o.v)), SOLID, o.e) then o.free = true end
			if o.free then o.v = real end
		end
		if u >= T.pull and not o.free and len(o.v) > 3 then
			local z = (velocity(o.e) or o.v)[3]
			local f = scale(unit(flat(o.ax[2]), L.f), len(flat(o.v)) * (dot(o.v, o.ax[2]) < 0 and -1 or 1))
			o.v = { f[1], f[2], z }
			setVelocity(o.e, o.v)
		end
		o.p = along(o.p, o.v, dt)
		call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.e, me(), true)
		if o.pilot and Hit.mine[o.pilot] and exists(o.pilot) then
			call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.pilot, o.e, true)
			call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.pilot, me(), true)
		end
	end
	if T.door and u >= T.door and not o.opened then
		o.opened = true
		call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", o.e, o.side < 0 and 0 or 1, false, false)
		sound("crunch", 0.5, L.p); shake(0.15); rumble(0.12, 0.6)
	end
	if o.opened and not o.wide and u >= T.door + 0.17 then
		o.wide = true
		call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", o.e, o.side < 0 and 0 or 1, false, true)
	end
	if u >= T.pull - 0.05 then pulls(o, t) end
	local k = smooth(clamp((u - T.out) / (T.last - T.out), 0, 1))
	local door = along(at(o, o.door), o.from, 1 - smooth(clamp(u / 0.2, 0, 1)))
	if o.aft then
		local hall = { o.heart[1] + 0.1 * o.side, o.aft, o.seat[3] + 0.1 }
		L.p = u < T.last and mix(door, at(o, hall), k) or mix(at(o, hall), at(o, o.seat), smooth(clamp((u - T.last) / T.walk, 0, 1)))
	else L.p = mix(door, at(o, o.seat), k) end
	L.move.lead("board", o.v)
	turns(u < T.turn and scale(o.ax[1], -o.side) or o.ax[2], dt, 20)
	lies(0, dt)
	if o.pilot and not o.outT and u > T.out + 0.1 then X.off("the pilot does not come out"); L.brakeT = t; return end
	if u >= T.last + (T.walk or 0) then
		local q = hips(me())
		o.sat = q and inside(o, along(q, o.v, dt))
		X.over_ = o
	end
end
X.glue = function(p, r, f, u)
	local o = X.o
	if not o or not o.tied or not exists(o.e) then return end
	local function of(v) return { dot(v, r), dot(v, f), dot(v, u) } end
	local d, x, y, z = of(minus(o.q, p)), E.angles(of(o.ax[1]), of(o.ax[2]), of(o.ax[3]))
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", o.e, E.carrier.e, -1, d[1], d[2], d[3], x, y, z, false, false, false, false, 2)
end

X.over = function()
	if X.o and X.o.nat and rides(X.o.e) then
		learns(true)
		say("in the air the game let them in by itself, %.1f s", now() - X.o.nat.t0)
		if call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", me(), E.carrier.e) == true then call("ENTITY::DETACH_ENTITY", "h,b,b->", me(), true, true) end
		L.carried = false
		X.over_ = X.o
	end
	local o = X.over_
	X.over_ = nil
	if not o or X.o ~= o then return nil end
	if o.feet then
		X.foot = { e = o.e, t0 = now(), n = 0, jack = driver(o.e) ~= nil }
		X.off("on their feet at the door")
		return "at the door"
	end
	X.into = o
	X.off("on the seat")
	return "aboard"
end
local function drives(o)
	call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", o.e, true, true, false)
	if o.heli then call("VEHICLE::SET_HELI_BLADES_FULL_SPEED", "h->", o.e) end
	setVelocity(o.e, o.v)
end
X.sits = function(yes_)
	local o = X.into
	if not yes_ then X.into = nil end
	if not yes_ then return end
	if not o or not exists(o.e) then X.into = nil; return end
	o.sitT = now()
	if not rides(o.e) then call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", me(), o.e, -1) end
	drives(o)
end
local function out(e, t)
	local v = velocity(e) or { 0, 0, 0 }
	local o = { e = e, p = coords(e) }
	if not o.p then return end
	local c = look(o)
	local top = 0
	for i = 1, 3 do top = top + o.half[i] * math.abs(o.ax[i][3]) end
	if ray({ c[1], c[2], c[3] + 0.5 * top }, { c[1], c[2], c[3] + top + 2.6 }, SOLID, e) then say("no way up out of it: a roof over it"); return end
	local q = hips(me())
	local s = q and inside(o, { q[1], q[2], q[3] + L.BELOW })
	if not s or not within(o, s) then s = { o.heart[1], o.heart[2], o.heart[3] } end
	X.exit = { e = e, t = t, v = v, seat = s, at = { c[1], c[2], c[3] + top + 1.15 }, rel = c[3] - o.p[3] + top + 1.15 }
	local hip = at(o, s)
	local _, _, _, over = ray({ hip[1], hip[2], hip[3] + 2.4 }, { hip[1], hip[2], hip[3] + 0.7 }, SOLID)
	local side = math.abs(s[1] - o.heart[1]) > 0.12 and (s[1] < o.heart[1] and -1 or 1) or -1
	local wide = math.min(o.half[1], 1.4) + 0.55 - side * (s[1] - o.heart[1])
	if over and Hit.whole(over) == e and not ray(hip, along(hip, o.ax[1], side * (wide + 0.5)), SOLID, e) then
		X.exit.aside, X.exit.side = wide, side
		call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", e, side < 0 and 0 or 1, false, false)
		sound("crunch", 0.4, hip)
	end
	call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me(), true, false)
	if Anim.of("cleave").ready then Anim.body = nil; act("cleave", 0, nil, true); L.awake() end
end
X.forget = function() X.foot = nil; X.into, X.mine, X.exit, X.tap, X.after, X.over_ = nil, nil, nil, nil, nil, nil end
X.rest = function(t, walking)
	if X.foot then return foot(t, walking) end
	local o, x = X.into, X.exit
	if o then
		if rides(o.e) then
			X.into, X.mine, X.tap = nil, o.e, nil
			drives(o)
			say("on the seat after %.2f s, at %.0f m/s, it was %.0f; the pilot %s", t - o.sitT, len(velocity(o.e) or o.v), o.v0, not o.pilot and "was nobody" or o.nat and "was thrown out by the game" or o.outT and "came out at the " .. o.tries .. ". try" or "is still there")
			Hit.seen[o.e] = t + 3
			X.after = { e = o.e, t = t + 1, o = o }
			if o.opened then call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", o.e, o.side < 0 and 0 or 1, false) end
			if L.safe then L.safe = nil; E.invincible(false) end
		elseif t - o.sitT > 0.5 then
			X.into = nil
			say("the game did not take them in")
			if walking and not L.on then E.toggle(); E.levitate() end
		else call("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", me(), o.e, -1); setVelocity(o.e, o.v) end
		return true
	end
	if X.after and t > X.after.t then
		local o = X.after.o
		X.after = nil
		local q = exists(o.e) and rides(o.e) and hips(me())
		if q then
			look(o)
			local s = inside(o, q)
			local off = o.sat and minus(s, o.sat) or { 0, 0, 0 }
			local new = o.sat and plus(o.seat, off) or { s[1], s[2], s[3] + L.BELOW }
			if within(o, new) then X.seats[o.model] = new end
			say("a second later %.0f m/s; the seat, %s, was off by %.2f m to the right, %.2f ahead, %.2f up", len(velocity(o.e) or { 0, 0, 0 }), o.by or "by its box", off[1], off[2], off[3])
		end
	end
	if x then
		if walking then
			X.exit, X.mine = nil, nil
			local o = { e = x.e, p = exists(x.e) and coords(x.e) or nil, t0 = x.t, v = x.v, done = 0, aside = x.aside, side = x.side }
			if o.p then look(o); o.q = at(o, x.seat) end
			local q = o.q or x.at
			setCoords(me(), { q[1], q[2], q[3] - L.BELOW })
			setVelocity(me(), along(x.v, { 0, 0, 1 }, 1))
			E.toggle(); E.levitate()
			L.limbs.o = nil; L.a, L.at, L.av = { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }
			if L.on then
				if o.q then
					o.up = o.aside and 1.5 or math.max(o.p[3] + x.rel - o.q[3], 0.5)
					X.o, Hit.mine[o.e], L.p = o, true, { q[1], q[2], q[3] }
					face(yawOf(o.ax[2]))
					L.from = { q[1], q[2], q[3] }
				else L.move.lead("board", along(x.v, { 0, 0, 1 }, 3)) end
				if Anim.of("cleave").ready then Anim.body = nil; act("cleave", 0, math.min((t - x.t) / Anim.of("cleave").s, 0.5), true); L.awake() end
				place()
				sound("whoosh", 0.7, L.p); rumble(0.12, 0.5)
			end
			say("out of it at %.0f m/s, the powers %s", len(x.v), L.on and "have them" or "did not come")
		elseif t - x.t > 0.6 then X.exit = nil; E.bodyStop(0.2); say("the game did not let them out")
		elseif t - x.t > 0.15 then call("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", me()) end
		return true
	end
	local e = X.mine
	if not e then return false end
	if walking or not exists(e) or not rides(e) then X.mine, X.tap = nil, nil; return false end
	if L.rights.away() ~= "in a vehicle" then X.tap = nil; return false end
	if Pad.tapped("K") then X.tap = nil; out(e, t); return true end
	local a, p = pad("A"), X.tap
	if a then X.tapSeen = t end
	if a then
		if not p then X.tap = { t = t, down = true, n = 1 }
		elseif not p.down then p.down, p.n, p.t = true, t - p.up < 0.35 and p.up - p.t < 0.3 and p.n + 1 or 1, t
		elseif p.n == 2 and t - p.t > C.hold then X.tap = nil; out(e, t); return true
		elseif p.n > 2 then p.n = 3 end
	elseif p and p.down and t - (X.tapSeen or 0) > 0.05 then p.down, p.up = false, t end
	return false
end
return X
end
