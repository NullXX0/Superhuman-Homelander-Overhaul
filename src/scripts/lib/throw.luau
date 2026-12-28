-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local Tk, newSlot, CARRIER_MODEL, log, J, call, note, now, exists = E.Tk, E.newSlot, E.CARRIER_MODEL, E.log, E.J, E.call, E.note, E.now, E.exists
local limp, Hit, L, me, coords, flying, begin, sizeOf, len, velocity = E.limp, E.Hit, E.L, E.me, E.coords, E.flying, E.begin, E.sizeOf, E.len, E.velocity
local gravity, minus, clamp, ray, dust, shake, rumble, along, unit = E.gravity, E.minus, E.clamp, E.ray, E.dust, E.shake, E.rumble, E.along, E.unit
local sound, Fx, drift, H, CFG, setVelocity, scale, plus, Anim, flat = E.sound, E.Fx, E.drift, E.H, E.CFG, E.setVelocity, E.scale, E.plus, E.Anim, E.flat
local dot, cross, Aim, crumbsFall, ring, Cam, made, SOLID, loose = E.dot, E.cross, E.Aim, E.crumbsFall, E.ring, E.Cam, E.made, E.SOLID, E.loose
local parkSlot, mix, ease, smooth, setCoords, setRotation, waterUnder = E.parkSlot, E.mix, E.ease, E.smooth, E.setCoords, E.setRotation, E.waterUnder

Tk.seats = {}
for i = 1, 4 do Tk.seats[i] = newSlot({ CARRIER_MODEL }, 1) end
Tk.woke = {}
Tk.words = buffer.create(0x80)
local function unfinished(name)
	local h = 0
	for i = 1, #name do
		h = (h + string.byte(name, i)) % 4294967296
		h = (h + bit32.lshift(h, 10)) % 4294967296
		h = bit32.bxor(h, bit32.rshift(h, 6))
	end
	return h
end
Tk.ears, Tk.said = {}, { { n = 0, yes = 0 }, { n = 0, yes = 0 } }
Tk.how = 1
Tk.heard = function(how, yes)
	local o = Tk.said[how]
	o.n, o.yes = o.n + 1, o.yes + (yes and 1 or 0)
	if o.n <= 6 or o.n % 25 == 0 then log(string.format("check: voices, names hashed in way %d: %d of %d were heard", how, o.yes, o.n)) end
	if how == Tk.how and o.yes == 0 and o.n >= 5 and Tk.said[3 - how].n == 0 then Tk.how = 3 - how; log("check: voices, the other way of hashing is tried") end
	if o.yes == 0 and Tk.said[3 - how].yes > 0 then Tk.how = 3 - how
	elseif o.yes == 0 and o.n >= 5 and Tk.said[3 - how].n >= 5 then Tk.how = 1 end
end
local function utter(e, what, v)
	local b, named = Tk.words, type(what) == "string"
	buffer.fill(b, 0, 0)
	buffer.writeu32(b, 0x10, not named and what or Tk.how == 1 and unfinished(string.lower(what)) or J(what))
	buffer.writei32(b, 0x18, v or -1)
	buffer.writeu32(b, 0x1C, 0xA7D938A5)
	for at, x in pairs({ [0x24] = 1, [0x28] = 2, [0x3C] = 2, [0x40] = 2, [0x44] = 0x010101, [0x48] = 1 }) do buffer.writei32(b, at, x) end
	local ok = call("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", e, b) == true
	Tk.cries = (Tk.cries or 0) + 1
	if Tk.cries <= 60 then note("a voice, " .. tostring(what) .. (v and " number " .. v or "") .. ": " .. (ok and "taken" or "not taken")) end
	return ok
end
local FEAR = { "GENERIC_FRIGHTENED_HIGH", "GENERIC_SHOCKED_HIGH", 0xA2BF3AD2, 0x7544FF0B, "GENERIC_CURSE_HIGH", "GENERIC_CURSE_MED" }
local AGAIN, MOST = 60, 6
local lines, no = {}, {}
local function memory(e, t)
	local o = lines[e]
	if o and t - o.t < 180 then o.t = t; return o end
	local n = 0
	for k, w in pairs(lines) do n = n + 1; if t - w.t > 180 then lines[k] = nil end end
	if n > 80 then lines = {} end
	o = { t = t, n = 0, last = 0, nextT = 0, of = {} }
	lines[e] = o
	return o
end
local function pick(o, bold, t)
	local best, group, number
	for g = 1, bold and #FEAR or 2 do
		local w = o.of[g]
		if not w then w = { said = {}, past = MOST + 1, from = math.random(3), no = 0 }; o.of[g] = w end
		if w.no < 3 and (no[g] or 0) < 8 then
			for i = 0, w.past - 2 do
				local v = (w.from + i - 1) % (w.past - 1) + 1
				local age = t - (w.said[v] or -999)
				if age > AGAIN then
					local k = (g == o.last and 100 or 0) + (g > 2 and 1.5 or 0) + (w.said[v] and 50 or 0) + 2 * math.random() + i * 0.1
					if not best or k < best then best, group, number = k, g, v end
				end
			end
		end
	end
	return group, number
end
Tk.cry = function(e, what, bold)
	local t = now()
	local o = memory(e, t)
	if t < o.nextT or (call("AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", e) or 0) ~= 0 then return false end
	if type(what) == "number" then o.nextT = t + 1; return utter(e, what) end
	for _ = 1, 2 do
		local g, v = pick(o, bold, t)
		if not g then return false end
		local w = o.of[g]
		if utter(e, FEAR[g], v) then
			w.said[v], w.no, no[g], o.last, o.n, o.nextT = t, 0, -999, g, o.n + 1, t + 1
			if #Tk.ears < 12 then Tk.ears[#Tk.ears + 1] = { e = e, t = t + 0.35, how = Tk.how, named = type(FEAR[g]) == "string", g = g, v = v, w = w, o = o, bold = bold } end
			return true
		end
		w.no, no[g], o.last = w.no + 1, (no[g] or 0) + 1, g
	end
	return false
end
Tk.spoke = function(a, yes)
	if a.named then Tk.heard(a.how, yes) end
	if yes or not exists(a.e) then return end
	if a.v == 1 then a.w.no = 3 else a.w.past = math.min(a.w.past, a.v) end
	a.o.n, a.o.nextT = a.o.n - 1, 0
	a.o.tries = (a.o.tries or 0) + 1
	if a.o.tries % 4 ~= 0 then Tk.cry(a.e, nil, a.bold) end
end
Tk.breath = function(e) local o = lines[e]; return 1 + math.min(o and o.n * 0.15 or 0, 1.5) end

Tk.fling = function(e, n, least, most)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, true)
	buffer.fill(limp, 0, 0)
	buffer.writeu32(limp, 0, ({ 0x1D381118, 0xE7A8CDF1, 0x4349E22B })[n % 3 + 1])
	buffer.writei32(limp, 4, least)
	buffer.writei32(limp, 8, most)
	if n % 3 == 1 then buffer.writeu32(limp, 12, 0xAEF795DB) end
	call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", e, limp)
end
Tk.wake = function(e, h, soft)
	for _, w in ipairs(Tk.woke) do if w.e == e then w.t0, w.h, w.n = now(), h or w.h, 0; return end end
	Tk.woke[#Tk.woke + 1] = { e = e, h = h, t0 = now(), next = 0, n = 0, soft = soft }
end
Tk.still = function(w)
	local c = w.h and w.h.c
	if c and exists(w.e) and not Hit.mine[w.e] then pcall(vise.anim.stop, w.e, c.dict, c.clip, 0.2) end
	w.h = nil
end
Hit.wake = Tk.wake
Tk.wakeTick = function(t)
	for i = #Tk.woke, 1, -1 do
		local w = Tk.woke[i]
		local e = w.e
		if not exists(e) or Hit.mine[e] or t - w.t0 > 20 then Tk.still(w); table.remove(Tk.woke, i)
		elseif t >= w.next then
			w.next = t + 0.06
			local limp_ = call("PED::IS_PED_RAGDOLL", "h->b", e) == true
			if limp_ then w.down = w.down or t end
			if w.h and w.h.c and (limp_ or t - w.t0 > 1.2) then
				pcall(vise.anim.stop, e, w.h.c.dict, w.h.c.clip, limp_ and 0.05 or 0.3)
				if Tk.told ~= true then Tk.told = true; note("the thrown person is " .. (limp_ and "limp after " .. math.floor((t - w.t0) * 1000) .. " ms, try " .. w.n or "not limp")) end
				w.h = nil
			elseif not limp_ and not w.down and t - w.t0 > 0.1 + 0.14 * w.n and w.n < 6 then w.n = w.n + 1; Tk.fling(e, w.n, w.soft and 700 or 2200, w.soft and 1800 or 4500) end
			if call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then
				if limp_ or not w.h then table.remove(Tk.woke, i) end
			elseif not limp_ and w.down and t - w.down > 0.5 and call("TASK::IS_PED_GETTING_UP", "h->b", e) ~= true and call("ENTITY::IS_ENTITY_IN_AIR", "h->b", e) ~= true then
				if not L.dread.has(e) then
					Tk.cry(e)
					call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", e, me(), 0, 0)
				end
				table.remove(Tk.woke, i)
			end
		end
	end
end
local function takeEntity(e, kind, body, i, away_)
	local loud = i <= 2
	local at = coords(e)
	if not at then return end
	for i = #flying, 1, -1 do if flying[i].e == e then table.remove(flying, i) end end
	local air = kind == "car" and (Hit.sort(e) or {}).air
	local m = begin(e, kind, sizeOf(e, kind), at, body)
	if kind == "car" and Tk.grip.train(e) then
		m.rail, m.pace = now(), len(velocity(e))
		call("VEHICLE::SET_TRAIN_SPEED", "h,f32->", e, 0)
	end
	m.k = i <= 2 and 1 or i <= 5 and 0.45 or 0.25
	if i > 1 then m.t0 = m.t0 + math.min(0.2, 0.006 * away_ + 0.06 * math.random()) * (L.hero and 0.15 or 1) end
	if kind == "ped" then
		Tk.seize(m)
		if loud then L.crowd.event("person", at, nil, e) end
	elseif loud then L.crowd.event("lift", at, m.heavy > 0.3 and 24 or 14, nil, kind == "car" and len(velocity(e)) < 2) end
	if not m.hung then
		call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, false)
		call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", e, true)
		call("PHYSICS::ACTIVATE_PHYSICS", "h->", e)
	end
	gravity(e, false)
	if kind ~= "ped" then
		local past = minus(velocity(e), L.on and L.v or { 0, 0, 0 })
		local l = len(past)
		if l > 8 then
			local s = clamp(1.6 * math.max(m.far0 - m.r, 0) / l, 0.04, 0.36)
			m.brake, m.t0 = { v = past, t = s }, now() + s
		end
	end
	local under = ray(at, { at[1], at[2], at[3] - m.r * 0.6 - 1.5 }, 1)
	local low = under and { under[1], under[2], under[3] + 0.05 } or { at[1], at[2], at[3] - m.r * 0.6 }
	dust(low, 0.8 + math.min(m.r, 4) * 0.5)
	if kind ~= "ped" then
		if L.eyes.heat[e] then L.eyes.heat[e] = nil; call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false) end
		if kind == "car" then
			Hit.spare(e, 4)
			Hit.hulk(e)
			local v = velocity(e)
			if len(v) > 8 and air then Tk.bulk.tie(m, "is flying") end
			if m.wild then shake(0.3); rumble(0.3, 0.9)
			elseif len(v) > 8 and not L.haul.o then
				local nose = along(at, unit(v), m.r * 0.8)
				Hit.wreck(e, nose, 6 + 0.35 * len(v), true)
				sound("crunch", 0.9, nose)
				dust({ nose[1], nose[2], nose[3] - 0.5 }, 2)
				shake(0.35)
				rumble(0.3, 0.9)
				note(string.format("a car stopped at %.0f m/s", len(v)))
			else
				Fx.after(0.35, function()
					if exists(e) and Hit.mine[e] and math.random() < 0.6 then
						call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", e, true)
						call("VEHICLE::START_VEHICLE_ALARM", "h->", e)
					end
				end)
			end
		end
		for i = 1, i <= 4 and 5 or 1 do Fx.after(0.16 * i, function()
			if Hit.mine[e] and m.p then dust({ m.p[1] + drift(i, 1) * m.r * 0.6, m.p[2] + drift(i, 4) * m.r * 0.6, m.p[3] - m.r * 0.6 }, 0.35 + 0.12 * math.min(m.r, 4), nil, 0.4 - 0.05 * i) end
		end) end
	end
	if loud then shake(0.08 + m.heavy * 0.15) end
	if i <= 5 then sound("grab", (0.9 + 0.3 * m.heavy) * (loud and 1 or 0.4), at) end
	if m.heavy > 0.35 and kind ~= "ped" and not H().strained then
		H().strained = true
		sound("strain", 0.7 + 0.4 * m.heavy, at)
		sound("groan", 0.6 + 0.3 * m.heavy, at)
		Fx.front({ low[1], low[2], low[3] + 0.5 }, 5, 0.35, true)
	end
end
Tk.fallen = function(e, was, till)
	Fx.after(0.05, function()
		if not exists(e) or Hit.mine[e] or now() > till then return end
		local v = velocity(e)
		if was[3] < -10 and v[3] - was[3] > 0.6 * -was[3] then
			if -was[3] >= CFG.car_fall then Hit.blowUp(e, 0.1 + 0.2 * math.random()) end
			return
		end
		Tk.fallen(e, v, till)
	end)
end
local function putDown(m)
	Tk.bulk.tame(m)
	if not exists(m.e) then Tk.unhang(m)
	elseif L.combo.gentle(m) then if m.human and not m.dead then L.dread.free(m.e, "feet") end return
	else
		sound("letgo", 0.7 + 0.4 * m.heavy, m.p, m.e)
		rumble(0.07, 0.15 + 0.15 * m.heavy)
		local h = m.hung
		local function go(v) setVelocity(m.e, v); if m.kind == "car" then Tk.fallen(m.e, v, now() + 10) end end
		if h then Tk.unhang(m) end
		local real = m.phase == "pull" and velocity(m.e)
		gravity(m.e, true)
		if m.kind == "ped" then Tk.fling(m.e, 0, 700, 1800); if m.human and not m.dead then Tk.wake(m.e, h, true) end end
		local mine = L.on and L.v or velocity(me())
		if real then
			local most, l = 2 + len(mine), len(real)
			go(l > most and scale(real, most / l) or real)
			Tk.leave(m)
			if m.human and not m.dead then L.dread.free(m.e, "fall") end
			return
		end
		local own = minus(m.v, mine)
		local l = len(own)
		go(plus(mine, l > 0.6 and scale(own, 0.6 / l) or own))
	end
	Tk.leave(m)
	if m.human and not m.dead and exists(m.e) then L.dread.free(m.e, "fall") end
end
Tk.putDown = putDown
local function drop()
	local g = H()
	if g and L.on and not L.hero and not L.wall and g.heavy <= 0.35 and Anim.of("flet").ready then L.letT = now() end
	while H() do putDown(H().list[#H().list]) end
end

Tk.lob = function(to, speed, fall, top)
	if len(to) < 0.5 then return nil end
	local s = math.min(len(to) / speed, 7)
	for _ = 1, 8 do s = math.min((s + len({ to[1], to[2], to[3] - fall * s + 4.9 * s * s }) / speed) / 2, 7) end
	local u = unit({ to[1], to[2], to[3] - fall * s + 4.9 * s * s })
	local l = len(flat(u))
	if u[3] > top and top < 0.99 and l > 1e-3 then
		local k = math.sqrt(1 - top * top) / l
		u = { u[1] * k, u[2] * k, top }
	end
	return u
end
local function shoot(cam, body, m, way, more)
	local e, kind = m.e, m.kind
	local g = way and { f = way.dir, none = true } or H().goal or Tk.grip.aim(cam, body)
	local speed = (kind == "car" and CFG.throw_vehicle * clamp((2.5 / math.max(m.r, 0.5)) ^ CFG.throw_weight, 0.5, 1.15) or kind == "ped" and CFG.throw_ped or CFG.throw_object - CFG.throw_heavy * m.heavy)
	speed = speed * (way and way.k or 1) * (more or 1)
	local own = L.on and len(L.v) > 3 and L.v or { 0, 0, 0 }
	if not way and not g.e and (H().many or 1) == 1 and not L.force.row then
		local _, e = L.chase.guides(cam, m.p, speed, own, 0, "thrown", true)
		if e then g = { e = e, p = coords(e) or g.p, far = g.far, none = false, f = g.f } end
	end
	local hits = not way and g.e and exists(g.e) and coords(g.e)
	if hits then speed = L.chase.pace(len(minus(hits, m.p)), speed) end
	local goal, target
	if way then goal = along(m.p, way.dir, 60) else goal, target = Tk.grip.at(g, m.p, speed + math.max(dot(own, g.f), 0), m.r) end
	H().sent = (H().sent or 0) + 1
	local k = H().sent == 1 and 1 or H().sent <= 4 and 0.5 or 0.25
	if not target and not way and (H().many or 1) > 1 then
		local a, b = Fx.plane(g.n or scale(g.f, -1))
		local w = clamp(0.4 + 0.13 * H().many, 0.6, 2.2) / math.max(H().r, 0.5)
		local off = m.off or { 0, 0, 0 }
		goal = along(along(goal, a, off[1] * w), b, off[2] * w)
	end
	local dir = unit(minus(goal, m.p), cam.f)
	local behind = dot(dir, g.f) < -0.5
	if behind then dir, goal, target = g.f, along(m.p, g.f, 40), nil end
	local all = speed + math.max(dot(own, dir), 0)
	local far_ = len(minus(goal, m.p))
	local reach = not (g.none and not target) and far_ < 0.09 * all * all
	local top = math.max(dir[3], 0) + (reach and 0.3 or 0)
	if reach then dir = Tk.lob(minus(goal, m.p), all, 0, top) or dir elseif not way and far_ > 60 then dir = g.f end
	local push_ = scale(dir, speed)
	if reach then
		local on = dot(own, dir)
		local by = along(own, dir, -on)
		local w = len(by) / speed
		if w < 0.9 and on > -0.3 * speed then push_ = along(scale(by, -1), dir, speed * math.sqrt(1 - w * w)) end
	else goal, target = nil, nil end
	local sum = plus(own, push_)
	dir, speed = unit(sum, dir), math.max(len(sum), 1)
	if k == 1 then Tk.shots = (Tk.shots or 0) + 1 end
	if k == 1 and Tk.shots <= 40 then log(string.format("thrown: %d, first a %s at %s, %.0f m away, %.0f degrees off the look", H().many or 1, kind, target and "somebody" or g.none and "the sky" or "a place", far_, math.deg(math.acos(clamp(dot(unit(push_), g.f), -1, 1)))) .. string.format(", with %.0f m/s on top of %.0f", len(push_), len(own))) end
	flying[#flying + 1] = {
		e = e, kind = kind, k = k, r = m.r, rail = m.rail and true or nil, deaf = m.deaf, wild = m.wild, half = m.half, pace = m.pace, tries = m.tries, heavy = m.heavy, p = m.p, dir = dir, speed = speed, own = own, push = push_, target = target, wide = target and kind ~= "ped" and 0.4 * math.min((Hit.sort(target) or { r = 0 }).r, 8) or nil, goal = goal, top = top, fall = 0, calm = way and true, hush = way and true,
		t0 = now(), far = 0, life = 7,
		side = unit(cross(dir, { 0, 0, 1 }), { 1, 0, 0 }),
	}
	Tk.bulk.tame(m)
	Aim.shot[e] = now() + 0.8
	if kind == "ped" then
		local h = m.hung
		Tk.unhang(m, true)
		gravity(e, true)
		Tk.fling(e, 0, 2200, 4500)
		call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", e, 1800)
		if m.human and not m.dead then Tk.wake(e, h); Tk.cry(e) end
	end
	local last = #H().list == 1
	if last then crumbsFall(scale(dir, 7)) end
	dust(along(m.p, dir, -0.5), 0.6 + 0.3 * math.min(m.r, 4), nil, 0.4)
	if m.heavy > 0.35 and k >= 0.5 and not way then ring(along(m.p, dir, m.r * 0.5 + 0.4), dir, 0.6 + 0.35 * math.min(m.r, 4), 0.5 + 0.2 * math.min(m.r, 4), 9, 0.3) end
	if kind ~= "ped" and k >= 0.5 then Fx.bits(m.p, 1, 1.2, 0.8, L.p[3] - 1 - (L.on and math.min(L.ground, 40) or 0), scale(dir, 9)) end
	if H().sent <= 2 then Fx.front(m.p, 8, 0.35, true, dir) end
	Cam.kick = math.max(Cam.kick or 0, (3 + 4 * m.heavy) * k)
	if k >= 0.5 then sound("fling", (0.75 + 0.4 * m.heavy) * k, m.p, e) end
	sound("throw", (0.9 + 0.35 * m.heavy) * k, m.p)
	if m.heavy > 0.5 and k >= 0.5 then sound("shove", 0.6, m.p) end
	shake((0.22 + 0.25 * m.heavy) * k)
	rumble(0.2, (0.55 + 0.45 * m.heavy) * math.max(k, 0.5))
	if L.on and not L.hero then L.move.push("throw", along(L.v, dir, (-1.5 - 3 * m.heavy) * k)) end
	Tk.leave(m, true)
	if m.human and not m.dead then L.dread.free(m.e, "thrown") end
	return dir
end

local function impact(m, p, victim)
	local big = m.kind == "car" and clamp(m.r / 2.4, 0.6, 2) or clamp(m.r, 0.3, 1.2) * 0.7
	local force = clamp(m.speed / 45, 0.3, 1.4)
	local far, k = len(minus(p, L.p)), m.k or 1
	dust(p, 1 + 1.2 * big)
	for i = 1, k >= 0.5 and 2 or 0 do Fx.after(0.04 * i, function() dust({ p[1] + drift(i, m.t0) * big, p[2] + drift(i, m.t0 + 3) * big, p[3] + 0.3 * i }, 0.8 + 0.8 * big, nil, 0.6) end) end
	shake(clamp(1.1 - far / 90, 0, 1) * (0.4 + 0.5 * big) * k)
	if k >= 0.5 then rumble(0.2, clamp(0.9 - far / 80, 0, 0.9) * k) end
	victim = Hit.whole(victim)
	local other = victim and victim ~= me() and not made[victim] and exists(victim) and Hit.sort(victim) or nil
	local spared = other and (other.story or other.kind == "car" and Hit.saint(victim))
	local quiet = spared or m.hush or m.kind ~= "ped" and L.combo.theirs(p, 4)
	local back = scale(m.dir, -1)
	if k >= 0.5 and m.speed > 8 then L.crowd.event((m.kind == "ped" or other and other.kind == "ped" and not spared) and "kill" or "throw", p, nil, other and other.kind == "ped" and victim or nil) end
	if m.kind == "ped" then sound("body", k, p)
	elseif m.kind == "chunk" then
		sound("wall", 1, p)
		sound("burst", 0.8, p)
		local c = along(p, m.dir, -0.4)
		local under = ray(c, { c[1], c[2], c[3] - 30 }, 1)
		Fx.bits(c, 9, 4.2, 3.6, under and under[3] or c[3] - 30, scale(m.dir, -4.5))
		Fx.puff("ent_dst_concrete", along(p, m.dir, -0.2), 1.3, 1)
		for i, wait in ipairs({ 0.04, 0.12, 0.22 }) do Fx.after(wait, function() dust({ c[1] + drift(i, m.t0) * 0.8 * i, c[2] + drift(i, m.t0 + 5) * 0.8 * i, c[3] + 0.25 * i }, 1.3 + 0.5 * i, nil, 0.6 - 0.12 * i) end) end
		if not quiet then Hit.blast(along(p, m.dir, -0.2), 0.45) end
		Fx.after(0.5, function() sound("rubble", 0.7, p) end)
	elseif m.kind == "car" then
		sound("wreck", (0.9 + 0.2 * big) * k, p)
		if other == nil then Fx.after(0.05, function() sound("wall", 0.7 * k, p) end) end
		local _, side = ray(along(p, back, 0.8), along(p, m.dir, 1.6), SOLID, m.e)
		local hard = m.speed * clamp(math.sqrt(m.r / 2.4), 1, 1.5) * (other and (other.kind == "ped" and 0.2 or other.kind == "obj" and 0.5 or 1) or side and math.abs(dot(side, m.dir)) or 0.6)
		local bang, his = hard >= CFG.car_blast, other and other.kind == "car" and math.random() < 0.5
		if m.mass then
			local heat = 0.0005 * (m.speed * (other and 1 or side and math.abs(dot(side, m.dir)) or 0.6)) ^ 2 * (other and other.mass / (other.mass + m.mass) or 1)
			bang, his = heat > CFG.blow_energy, other and other.kind == "car" and heat * m.mass / other.mass > CFG.blow_energy
			if his and not (m.calm or spared) and not bang then Hit.blowUp(victim, 0.35 + 0.4 * math.random()) end
		end
		if m.calm or spared then bang, his = false, false end
		if exists(m.e) then Hit.wreck(m.e, p, m.speed, not bang) end
		if exists(m.e) and bang then
			Hit.blowUp(m.e, 0.12 + 0.25 * math.random())
			if his then Hit.blowUp(victim, 0.35 + 0.4 * math.random()) end
		end
	else
		if m.r > 0.7 then sound("crunch", 0.9 * k, p) else sound("body", 0.9 * k, p) end
		if not quiet then Hit.blast(p, 0.2) end
	end
	if not other then
		local q, up = ray(along(p, back, 0.8), along(p, m.dir, 1.6), 1)
		if q and m.kind ~= "ped" then
			if m.kind == "car" then Fx.crack(q, up, 0.35 + 0.35 * big, true) else Fx.smear(q, up, L.f, 1.1, 1.1, 14, 0.35) end
			if not quiet then Hit.blast(along(q, up, 0.3), 0.6 * math.min(1, big)) end
		end
	elseif not spared then
		local his = velocity(victim)
		local heavy = m.mass or m.kind == "car" and 1500 * big or m.kind == "ped" and 80 or 500 * big
		local v = along(his, m.dir, clamp((m.mass and 1 + CFG.ram_bounce or 1.35) * m.speed * heavy / (heavy + other.mass), 1.5, m.mass and other.kind == "car" and 90 or 42))
		v[3] = v[3] + 2 + 3 * force
		if other.kind == "ped" then
			call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", victim, m.kind == "car" and CFG.hit_by_car or m.kind == "ped" and CFG.hit_by_ped or CFG.hit_by_thing, 0, me(), false, J("WEAPON_UNARMED"))
		elseif other.kind == "car" then
			Hit.wreck(victim, p, m.speed * (m.kind == "car" and 1.1 or m.kind == "ped" and 0.12 or 0.45), m.hush)
			if other.air and not m.hush and m.kind ~= "ped" then Hit.blowUp(victim, 0.1) end
		end
		Hit.give(victim, other, v, scale(cross(minus(p, coords(victim) or p), m.dir), clamp(12 / math.max(other.r * other.r, 1), 0, 3)))
		Hit.hold[#Hit.hold + 1] = { e = victim, v = v, t = now() + 0.1 }
	end
	if m.kind == "car" or m.kind == "chunk" then Fx.front(along(p, back, 0.4), 4 + 5 * big, 0.2 + 0.2 * big * force) end
end
Tk.impact = impact
local function flight(m, dt)
	local age = now() - m.t0
	if not exists(m.e) then
		loose[m.e] = nil
		if m.slot then parkSlot(m.slot) end
		return true
	end
	local own = m.kind == "ped" and age >= 0.3
	if own then
	elseif m.target and CFG.homing > 0 then
		local g = exists(m.target) and coords(m.target) or nil
		if g then
			local d = minus(g, m.p)
			local l = len(d)
			g = along(g, velocity(m.target), l / m.speed)
			local to = m.top and Tk.lob(minus(g, m.p), m.speed, m.fall, m.top) or unit(minus(g, m.p), m.dir)
			if dot(unit(minus(g, m.p), m.dir), m.way or m.dir) > -0.3 then m.dir = unit(mix(m.dir, to, ease(CFG.homing * 2, dt)), m.dir) else m.target = nil end
		else m.target = nil end
	elseif m.goal then
		local d = minus(m.goal, m.p)
		if len(d) > 3 and dot(unit(d), m.way or m.dir) > 0.8 then m.dir = unit(mix(m.dir, m.top and Tk.lob(d, m.speed, m.fall, m.top) or unit(d), ease(8, dt)), m.dir) end
	end
	local begun = smooth(age / (0.1 + 0.14 * m.heavy))
	local first = m.push and begun < 1 and along(m.own, m.push, 0.45 + 0.55 * begun) or nil
	local speed = first and len(first) or m.push and m.speed or m.speed * (0.45 + 0.55 * begun)
	Hit.seen[m.e] = math.max(Hit.seen[m.e] or 0, now() + 0.6)
	local step = speed * dt
	m.far = m.far + step
	if m.kind == "chunk" then
		local p, _, _, e = ray(m.p, along(m.p, m.dir, step + 0.5), 31)
		if p and age > 0.02 and not (e and (e == me() or Hit.mine[e])) then impact(m, p, e); parkSlot(m.slot); return true end
		m.p = along(m.p, m.dir, step)
		setCoords(m.e, m.p)
		for i = 1, 3 do m.a[i] = m.a[i] + dt * (3 + i * 2) end
		setRotation(m.e, m.a[1], m.a[2], m.a[3])
		if m.far > CFG.aim_range then dust(m.p, 0.4); parkSlot(m.slot); return true end
		return false
	end
	m.p = coords(m.e) or m.p
	local v = velocity(m.e)
	m.fall = (m.fall or 0) - 9.8 * dt
	local go = along(first or scale(m.dir, speed), { 0, 0, 1 }, m.fall)
	local pace = len(go)
	m.way, step = unit(go, m.dir), pace * dt
	if own then
		pace = m.had or len(v)
		m.way, step, m.had = unit(v, m.way), len(v) * dt, len(v)
	end
	local sea = waterUnder(m.p)
	if sea and sea < -0.8 then gravity(m.e, true); return true end
	if m.deaf and age > (m.wild and 0.02 or 0.1) and len(v) > 2 then m.deaf = nil end
	local stopped = not m.rail and not m.deaf and age > 0.14 and pace > 5 and dot(v, m.way) < pace * (own and 0.6 or 0.45)
	local q, _, _, e = ray(m.p, along(m.p, m.way, math.min(m.r, 5) * 0.8 + step * 1.6), 31, m.e)
	if e and (e == me() or Hit.mine[e] or made[e] or (Aim.shot[e] or 0) > now()) then q, e = nil, nil end
	if H() and age < 0.4 then for _, x in ipairs(H().list) do if not x.hung then call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, x.e, true) end end end
	if age < 0.4 then for _, x in ipairs(flying) do if x ~= m and x.t0 <= m.t0 and exists(x.e) then call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, x.e, true) end end end
	local close = m.target and len(minus(coords(m.target) or m.p, m.p)) < math.min(m.r, 5) + 1.3 + (m.wide or 0)
	local near = close or (q ~= nil and age > 0.05)
	if stopped or near or age > (m.life or 1.1) then
		gravity(m.e, true)
		if stopped or near then
			if not e and close then e = m.target end
			m.dir, m.speed = m.way, pace
			impact(m, q or along(m.p, m.way, math.min(m.r, 5)), e)
		elseif m.kind == "car" and not m.hush then Tk.fallen(m.e, v, now() + 10) end
		return true
	end
	if not own then setVelocity(m.e, go) end
	if m.rail or m.deaf then setCoords(m.e, along(m.p, m.way, step)) end
	if m.kind ~= "ped" then
		local k = -7 * (1 - 0.6 * m.heavy)
		call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", m.e, m.side[1] * k, m.side[2] * k, 0.6)
		if m.deaf then m.w = { m.side[1] * k, m.side[2] * k, 0.6 }; Tk.bulk.spin(m, dt) end
	end
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, me(), true)
	return false
end

E.takeEntity, E.drop, E.shoot, E.flight = takeEntity, drop, shoot, flight
end
