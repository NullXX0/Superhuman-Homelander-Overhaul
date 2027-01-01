-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local call, now = E.call, E.now
local dot, cross, len, unit, scale, along, plus, minus, mix, flat = E.dot, E.cross, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.flat
local clamp, smooth, ease, wrap, yawOf, drift, spring = E.clamp, E.smooth, E.ease, E.wrap, E.yawOf, E.drift, E.spring
local exists, coords, velocity, setCoords, setRotation, setVelocity, ray, knock = E.exists, E.coords, E.velocity, E.setCoords, E.setRotation, E.setVelocity, E.ray, E.knock
local CFG, CLIPS, Anim, L, Tk, Fx = E.CFG, E.CLIPS, E.Anim, E.L, E.Tk, E.Fx
local say = Tk.grip.say
local held = {}

local function yes(name, e) return call(name, "h->b", e) == true end

Tk.play = function(h, id, blend)
	local c = h.woman and CLIPS[id .. "_f"] or CLIPS[id]
	if not c or not c.ready then return false end
	E.rawPlay(c, blend, 0, h.e)
	h.c, h.t, h.seen = c, now(), now() + 0.35
	return true
end
Tk.insists = function(h, t)
	if not h.c or t <= h.seen then return true end
	if call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", h.e, h.c.dict, h.c.clip, 3) == true then
		h.seen, h.lost, h.miss = t + 0.05, nil, 0
		return true
	end
	h.miss, h.lost, h.lostT = (h.miss or 0) + 1, true, t
	local ends = (h.miss == 2 or h.miss == 4) and not yes("ENTITY::IS_ENTITY_DEAD", h.e)
	if h.miss >= 2 then say("hold", "they take no clip (%s), %d times in a row%s", h.c.id, h.miss, ends and ": what they were doing is ended" or "") end
	if h.miss > 6 then
		h.miss = 4
		Tk.play(h, h.c.id, 0.1)
		h.seen = t + 0.5
		return false
	end
	if ends then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", h.e, false, false) end
	Tk.play(h, h.c.id, ends and 0.03 or 0.1)
	h.seen = t + 0.16
	return true
end
local function pin(m, why)
	local h = m.hung
	if h.s then h.s.used = false; h.s = nil end
	if yes("ENTITY::IS_ENTITY_ATTACHED", h.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", h.e, true, false) end
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", h.e, false)
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h.e, false, false, false)
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h.e, true)
	h.pinned, h.off = true, nil
	say("hold", "the person is held by hand: %s", why)
end
local function body(m) return { e = m.e, woman = not yes("PED::IS_PED_MALE", m.e), yaw = call("ENTITY::GET_ENTITY_HEADING", "h->f32", m.e) or 0, a = { 0, 0, 0 }, av = { 0, 0, 0 }, t0 = now(), tries = 0 } end
local function hang(m)
	local e, s = m.e, nil
	if not (CLIPS.heldin.ready and CLIPS.heldin_f.ready and CLIPS.held1.ready and CLIPS.held1_f.ready) then return false end
	for _, x in ipairs(Tk.seats) do if x.phase == "ready" and not x.used and exists(x.e) then s = x; break end end
	local h = body(m)
	m.hung, held[e] = h, h
	if yes("ENTITY::IS_ENTITY_ATTACHED", e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", e, true, false) end
	call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", e, false, false)
	call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
	if s then
		s.used, h.s = true, s
		setCoords(s.e, m.p)
		setRotation(s.e, 0, 0, h.yaw)
		call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, false)
		call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", e, s.e, -1, 0, 0, 0, 0, 0, 0, false, false, false, false, 2)
	else pin(m, "no unseen thing is free") end
	Tk.play(h, "heldin", 0.12)
	Fx.after(0.2, function() if m.hung == h and exists(e) then Tk.cry(e) end end)
	h.cry = now() + 3 + 2 * math.random()
	return true
end
local quiet = {}
local function flop(m)
	local n = m.tries % 4
	if n == 3 and yes("ENTITY::IS_ENTITY_DEAD", m.e) then m.dead, n = true, 2 end
	if n == 3 then knock(m.e, 2) else Tk.fling(m.e, n, 3000, 5000) end
	m.soft = now()
end
Tk.calm = function(e)
	if quiet[e] and exists(e) then
		call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, false)
		call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", e, false)
	end
	quiet[e] = nil
end
local function writhe(m, t)
	if t < (m.jerk or 0) then return end
	m.jerk = t + 0.28 + 0.5 * math.random()
	local k = CFG.writhe * (0.6 + 0.8 * math.random())
	local a = 2 * math.pi * math.random()
	call("ENTITY::APPLY_FORCE_TO_ENTITY", "h,i32,v3,v3,i32,b,b,b,b,b->", m.e, 1, math.cos(a) * k, math.sin(a) * k, (math.random() - 0.4) * k, 0, 0, math.random() < 0.5 and 0.45 or -0.45, 0, false, true, true, false, true)
end
Tk.seize = function(m)
	local e = m.e
	m.dead, m.human = yes("ENTITY::IS_ENTITY_DEAD", e), yes("PED::IS_PED_HUMAN", e)
	m.tries, m.kick = 0, now()
	m.limp = yes("PED::IS_PED_RAGDOLL", e)
	if m.human and not m.dead then L.dread.held(e) end
	if m.human and not m.dead then
		if yes("ENTITY::IS_ENTITY_ATTACHED", e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", e, true, false) end
		if not m.limp then call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", e, false, false) end
		call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
		call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", e, true)
		quiet[e] = true
		m.cry = now() + 0.2
		flop(m)
	elseif not m.limp then knock(e, 0) end
end
local function release(h, collide)
	held[h.e] = nil
	if exists(h.e) and yes("ENTITY::IS_ENTITY_ATTACHED", h.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", h.e, true, true) end
	if h.s then
		h.s.used = false
		if exists(h.s.e) then setCoords(h.s.e, { L.p[1], L.p[2], L.p[3] - 12 }) end
	end
	if not exists(h.e) then return end
	if h.pinned then call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h.e, false) end
	if collide then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h.e, true, true, false) end
	call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h.e, false)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", h.e, true)
end
Tk.unhang = function(m, thrown, lies)
	local h = m.hung
	if not h then return end
	m.hung = nil
	release(h, true)
	if not exists(h.e) then return end
	if h.c and lies then
		local e, c = h.e, h.c
		h.c = nil
		Fx.after(0.25, function() if exists(e) and not held[e] then pcall(vise.anim.stop, e, c.dict, c.clip, 0.1) end end)
	elseif h.c then pcall(vise.anim.stop, h.e, h.c.dict, h.c.clip, thrown and 0.1 or 0.2); h.c = nil end
	if thrown and m.human and not m.dead then Tk.play(h, "thrown", 0.1) end
end
Tk.hang = hang
Tk.free = function()
	for _, h in pairs(held) do pcall(release, h, true) end
	for e in pairs(quiet) do pcall(Tk.calm, e) end
end
local function sway(m, me, dt)
	local h, t = m.hung, now()
	if not m.dead and yes("ENTITY::IS_ENTITY_DEAD", h.e) then
		m.dead = true
		if not h.rigid then Tk.unhang(m); m.asked, m.lent, m.tries, m.kick = nil, nil, 0, t; knock(m.e, 0); return end
	end
	if not h.pinned and t - h.t0 > 0.1 then
		local p = coords(h.e)
		local off = not yes("ENTITY::IS_ENTITY_ATTACHED", h.e) or p and len(minus(p, m.was or m.p)) > 1.2 + 0.05 * len(m.v)
		h.off = off and (h.off or t) or nil
		if h.off and t - h.off > 0.12 then pin(m, "the unseen thing did not hold them") end
	end
	local turn = wrap(yawOf(unit(flat(minus(me, m.p)), { 0, 1, 0 })) + 0.35 * drift(t * 0.5, m.seed) - h.yaw)
	h.spin = (h.spin or 0) + (clamp(turn * 2.4, -2.6, 2.6) - (h.spin or 0)) * ease(4, dt)
	h.yaw = wrap(h.yaw + h.spin * dt)
	local f, r_ = { -math.sin(h.yaw), math.cos(h.yaw), 0 }, { math.cos(h.yaw), math.sin(h.yaw), 0 }
	local go = scale(minus(m.v, h.v or m.v), 1 / math.max(dt, 0.004))
	h.v = m.v
	if len(go) > 45 then go = scale(go, 45 / len(go)) end
	h.go = mix(h.go or { 0, 0, 0 }, go, ease(9, dt))
	go = along(scale(h.go, 0.011), minus(m.v, L.on and L.v or m.v), 0.018)
	local fast = m.lent and len(L.v) or 0
	if fast > 1 then go = along(go, L.v, math.min(0.013, 1.05 / fast)) end
	local lean = fast > 1 and 1.15 or 0.7
	local kick = m.phase == "wind" and 0.25 or 0
	spring(h.a, h.av, { clamp(-dot(go, f), -lean, lean) + 0.05 * drift(t * 1.5, m.seed + 2) - kick, clamp(dot(go, r_), -lean, lean) + 0.05 * drift(t * 1.2, m.seed + 5), 0 }, 34, 0.65, dt)
	local thing = h.pinned and h.e or h.s and h.s.e
	if thing and exists(thing) then setCoords(thing, m.p); setRotation(thing, h.a[1], h.a[2], h.yaw) elseif not h.pinned then pin(m, "the unseen thing is gone") end
	if h.rigid then return end
	if h.c and h.c.id == "heldin" and t - h.t > h.c.s - 0.1 or h.next and t > h.next then
		if Tk.play(h, h.next == nil and "held1" or Anim.pick("held1", "held2", "held3"), 0.3) then h.next = t + 3 + 3 * math.random() end
	end
	if t > (h.cry or 0) then h.cry = t + (4 + 4 * math.random()) * Tk.breath(h.e); Tk.cry(h.e, nil, true) end
	if h.c == nil or t > h.seen then
		h.seen = t + 0.3
		if h.c and call("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", h.e, h.c.dict, h.c.clip, 3) == true then
			if not h.told then h.told = true; say("hold", "the person hangs and moves%s", h.pinned and ", held by hand" or "") end
			h.tries = 0
		elseif h.tries < 5 then
			h.tries = h.tries + 1
			Tk.play(h, h.c and h.c.id or "heldin", 0.15)
			if h.tries == 5 then say("hold", "the person takes no clip: they are held all the same") end
		end
	end
end
local function round(m, want, dt)
	for _ = 1, 2 do
		local s = len(want)
		if s < 1 then break end
		local q, n, d = ray(m.p, along(m.p, want, (2 * s * math.max(dt, 0.016) + 1) / s), E.SOLID)
		local into = q and -dot(want, n) or 0
		if into <= 0 then break end
		local free = clamp((d * into / s - 0.7) * 8, 0, into)
		if free >= into then break end
		m.bent = now()
		want = along(want, n, into - free)
		if math.abs(n[3]) < 0.7 then want = along(want, unit({ -n[1] * n[3], -n[2] * n[3], 1 - n[3] * n[3] }), math.min(into - free, 6)) end
		if len(want) > 16 then want = scale(unit(want), 16) end
	end
	return want
end
local function drag(m, t)
	if t > (m.looked or 0) then m.looked = t + 0.25; m.dead = m.dead or yes("ENTITY::IS_ENTITY_DEAD", m.e) end
	local alive = m.human and not m.dead
	if yes("PED::IS_PED_RAGDOLL", m.e) then
		if not m.limp or m.tries > 0 then say("hold", "a %s is limp in the grip, try %d", alive and "living person" or "body", m.tries + 1) end
		m.limp, m.kick, m.tries = true, t, 0
		if alive then
			if t - (m.soft or 0) > 2.2 then flop(m) end
			writhe(m, t)
			if t > (m.cry or 0) then m.cry = t + (4 + 4 * math.random()) * Tk.breath(m.e); Tk.cry(m.e, nil, true) end
		end
	elseif alive and m.tries >= 6 and hang(m) then
		say("hold", "the person does not go limp: held with clips")
		return
	elseif t - m.kick > (alive and 0.1 or 0.22) then
		m.kick, m.tries = t, m.tries + 1
		if alive then flop(m) else knock(m.e, m.tries % 2) end
	end
	local p = coords(m.e)
	m.far = p and len(minus(p, m.was or m.q)) > 1.6 + 0.06 * len(m.v) and (m.far or t) or nil
	if m.far and t - m.far > (t - (m.bent or -9) < 0.2 and 1 or 0.45) then
		m.far = nil
		if m.human and not m.dead and hang(m) then return end
		m.hung = body(m)
		held[m.e], m.hung.rigid = m.hung, true
		pin(m, (m.human and (m.dead and "dead" or "limp") or "a beast") .. " and did not follow")
	end
end

local function inside(p, cam, r)
	local d = minus(p, cam.p)
	local x, y, z, need = dot(d, cam.r), dot(d, cam.u), dot(d, cam.f), r + 0.25
	local ty = CFG.hang_edge * math.tan(math.rad(clamp(cam.fov, 5, 130)) / 2)
	local tx = ty * (L.eyes and L.eyes.aspect or 16 / 9)
	local far = z + math.min(math.max((math.abs(x) + r) / tx - z, (r + 0.3) / ty - z, 0), r)
	local X, Y = math.max(tx * far - r, 0), math.max(ty * far - r, 0)
	local v = clamp(y, -Y, Y)
	local free = math.sqrt(math.max(0, need * need - v * v))
	return along(along(along(p, cam.r, math.min(math.max(x, -X), -free) - x), cam.u, v - y), cam.f, far - z)
end
local function point(H, cam, me, r, dt)
	local chest, low = { me[1], me[2], me[3] + 0.4 }, math.min(L.ground or 99, L.water or 99)
	local p, d
	if L.hero then
		p = along(along(chest, cam.r, -(CFG.hang_side_fast + r)), unit(flat(cam.f), { 0, 1, 0 }), -0.3)
		p[3] = p[3] + math.max(0, r - low - 1.2)
		d = minus(p, cam.p)
		if dot(d, cam.f) > 0.5 then
			local x, y, need = dot(d, cam.r), dot(d, cam.u), r + 0.25
			if x * x + y * y < need * need then p = along(p, cam.r, -math.sqrt(math.max(0, need * need - y * y)) - x) end
		end
	else
		p = along(along(along(chest, cam.r, -(CFG.hang_side + r)), cam.f, CFG.hang_ahead + 0.55 * r), cam.u, math.max(CFG.hang_up + 0.3 * r, r - 1))
		p = inside(p, cam, r)
		p[3] = math.max(p[3], chest[3] + r - low - 1.2)
	end
	d = minus(p, chest)
	local l = len(d)
	local q, _, far = ray(chest, along(chest, d, 1 + r / l), 1)
	local k = q and math.max(0.9, far - 0.95 * r) / l or 1
	H.near = math.min(1, (H.near or k) + (k - (H.near or k)) * ease(k < (H.near or k) and 25 or 5, dt))
	return along(chest, d, H.near)
end
Tk.hold = function(cam, me, dt)
	local t, H = now(), E.H()
	for i = #H.list, 1, -1 do
		local m = H.list[i]
		if not exists(m.e) and m.kind == "obj" and t - m.t0 < 0.5 then
			m.gone = true
			if (m.back or 0) >= 2 then
				Tk.grip.bolt(m, t - m.t0)
				Tk.lost = (Tk.lost or 0) + 1
				Tk.leave(m)
				if not E.H() then return end
			else for _, e in ipairs(E.near(m.from, 2, 3)) do
				if exists(e) and not E.mine()[e] and tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)) == m.model then
					E.mine()[m.e], E.mine()[e] = nil, true
					m.e, m.gone = e, nil
					m.back = (m.back or 0) + 1
					Tk.loose(m)
					if m.back == 1 then
						call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, false)
						call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", e, true)
						call("PHYSICS::ACTIVATE_PHYSICS", "h->", e)
					end
					E.gravity(e, false)
					local p = coords(e) or m.from
					say("hold", "a thing came back under another number, after %.2f s", t - m.t0)
					m.t0, m.from, m.p, m.q, m.was, m.v, m.stuck, m.moved = t, p, p, p, p, { 0, 0, 0 }, nil, nil
					m.rel, m.need, m.eye, m.along = nil, nil, nil, nil
					Tk.bulk.add(m)
					break
				end
			end end
		elseif not exists(m.e) then
			say("hold", "a %s is gone from the game", m.kind == "ped" and "person" or m.kind)
			if m.kind == "obj" and not m.broke then Tk.lost = (Tk.lost or 0) + 1 end
			Tk.unhang(m); Tk.leave(m)
			if not E.H() then return end
		else m.gone = nil end
	end
	if H.n ~= #H.list and not H.windT then
		H.n, H.r, H.heavy = #H.list, Tk.grip.pack(H.list), clamp(0.07 * (#H.list - 2), 0, 0.6)
		for _, m in ipairs(H.list) do H.heavy = math.max(H.heavy, m.heavy) end
	end
	H.size = (H.size or H.r) + (H.r - (H.size or H.r)) * ease(7, dt)
	if H.hum then H.hum.level = 0.45 + 0.4 * H.heavy end
	local by = L.singe.view(cam, me, H, dt)
	local f = unit(flat(by.f), { 0, 1, 0 })
	local big = Tk.bulk.main(H.list)
	local mid
	if big then
		local o = #H.list > 1 and big.off or { 0, 0, 0 }
		mid = along(along(along(Tk.bulk.point(H, big, by, me, dt), by.r, -o[1]), f, -o[2]), { 0, 0, 1 }, -o[3])
	else mid = point(H, by, me, H.size, dt) end
	mid = along(mid, by.r, drift(t * 0.7, H.a) * 0.06)
	mid[3] = mid[3] + drift(t * (1 - 0.5 * H.heavy), 2) * CFG.hang_sway
	H.p = mid
	H.v = L.on and L.v or velocity(E.me())
	local pace = L.on and len(L.v) or 0
	if pace > CFG.hang_quick then H.quick, H.slowT = true, nil
	elseif H.quick and pace < 0.5 * CFG.hang_quick then
		H.slowT = H.slowT or t
		if t - H.slowT > 0.4 then H.quick = nil end
	else H.slowT = nil end
	local go = scale(minus(H.v, H.was or H.v), 1 / math.max(dt, 0.004))
	H.was = H.v
	if len(go) > 70 then go = scale(unit(go), 70) end
	H.acc = mix(H.acc or { 0, 0, 0 }, go, ease(6, dt))
	for i = #H.list, 1, -1 do
		local m = H.list[i]
		local o = scale(m.off or { 0, 0, 0 }, L.crush.tight())
		local lag = scale(H.acc, -(0.006 + 0.02 * m.heavy))
		if len(lag) > 0.8 then lag = scale(unit(lag), 0.8) end
		local at = along(along(along(plus(mid, lag), by.r, o[1]), f, o[2]), { 0, 0, 1 }, o[3] + (#H.list > 1 and 0.06 * drift(t * 0.8, m.seed) or 0))
		for q = 1, i - 1 do
			if not (L.crush.freeImpact and L.crush.freeImpact(m) and L.crush.freeImpact(H.list[q])) and not m.hung and not H.list[q].hung and not m.gone and not H.list[q].gone then call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, H.list[q].e, true) end
		end
		if not m.gone then
			if L.crush.freeImpact and L.crush.freeImpact(m) then
				m.p = coords(m.e) or m.p
				call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, E.me(), true)
			else Tk.carry(cam, me, m, at, dt) end
		end
		if not E.H() then return end
	end
end

local function sure(m) return m.moved or m.kind == "car" or m.dynamic and not m.bolted end
local function brake(cam, m, age, dt)
	m.p = coords(m.e) or m.p
	Tk.bulk.astray(m, dt)
	local u = clamp(-age / m.brake.t, 0, 1)
	if u <= 0 then m.brake, m.from, m.q, m.was, m.behind = nil, m.p, m.p, m.p, m.behind and { 0, 0, 0 }; return false end
	local v = along(E.H().v, m.brake.v, u * u)
	v[3] = v[3] + 1.6 * math.sin(u * math.pi)
	m.v = v
	local w = scale(unit(cross(m.brake.v, { 0, 0, 1 }), cam.r), u > 0.5 and -1.5 or 1.1)
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, E.me(), true)
	if m.deaf or E.H().quick and sure(m) then
		m.p, m.at = along(m.p, v, dt), nil
		setCoords(m.e, m.p)
		setVelocity(m.e, { 0, 0, 0 })
		m.w = w
		if m.half and not m.ball then Tk.bulk.spin(m, dt) end
		return true
	end
	setVelocity(m.e, v)
	m.at, m.sent = m.p, v
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", m.e, w[1], w[2], w[3])
	return true
end
local function turning(m, me, age, dt)
	local t = now()
	local go = scale(minus(m.v, m.v0 or m.v), 1 / math.max(dt, 0.004))
	m.v0 = m.v
	if len(go) > 30 then go = scale(go, 30 / len(go)) end
	m.go = mix(m.go or { 0, 0, 0 }, go, ease(7, dt))
	m.w = m.w or (m.kind == "car" and { 0, 0, 0 } or { math.random() * 2 - 1, math.random() * 2 - 1, math.random() - 0.5 })
	local slow = 1 - 0.45 * m.heavy
	local push = scale({ drift(t * 0.8, m.seed), drift(t * 0.7, m.seed + 1), drift(t * 0.5, m.seed + 2) }, (m.phase == "pull" and 1.2 or 0.45) * slow)
	if m.kind == "car" then
		local x, y, z = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", m.e, 2)
		if x then
			local to = m.phase == "pull" and age < 0.12 + 0.2 * m.heavy and unit(flat(minus(m.p, me))) or { 0, 0, 0 }
			local tilt = 0.45 * smooth(age / (0.08 + 0.14 * m.heavy))
			local a, b = { math.cos(y) * math.sin(x) * math.sin(z) + math.sin(y) * math.cos(z), math.sin(y) * math.sin(z) - math.cos(y) * math.sin(x) * math.cos(z), math.cos(x) * math.cos(y) }, unit({ m.go[1] * 0.024 + 0.06 * drift(t * 0.9, m.seed + 6) + tilt * to[1], m.go[2] * 0.024 + 0.06 * drift(t * 0.8, m.seed + 9) + tilt * to[2], 1 })
			push = along(push, cross(a, b), 9 * slow)
			if dot(a, b) < -0.6 then push = along(push, { -math.sin(z), math.cos(z), 0 }, 5) end
		end
	else push = along(push, { -m.go[2], m.go[1], 0 }, 0.22) end
	local shiver = L.crush.shivers(m)
	if shiver then push = plus(push, shiver) end
	m.w = scale(along(m.w, push, dt), math.exp(-(m.kind == "car" and 1.1 or 0.6) * dt))
	if len(m.w) > 3 then m.w = scale(m.w, 3 / len(m.w)) end
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", m.e, m.w[1], m.w[2], m.w[3])
end
local function up(m)
	m.phase = "hold"
	if m.k == 1 or m.heavy > 0.5 then
		E.shake(0.05 + 0.12 * m.heavy)
		E.rumble(0.1, 0.15 + 0.35 * m.heavy)
	end
	if m.k > 0.3 then E.sound("arrive", (0.6 + 0.5 * m.heavy) * m.k, m.p) end
end
Tk.carry = function(cam, me, m, hand, dt)
	local t = now()
	local age = t - m.t0
	local function apart()
		if m.kind == "obj" and not m.moved and (m.bolted or not m.dynamic) then return end
		local to, by = Tk.bulk.out(m, me, cam, m.p)
		if by > 0.03 then setCoords(m.e, to); setVelocity(m.e, m.v); m.p, m.at = to, nil end
	end
	if m.brake and brake(cam, m, age, dt) then
		if m.big then Tk.bulk.look(m); apart() end
		return
	end
	m.was = m.q
	if m.phase == "wind" then hand = along(along(hand, cam.f, -(0.6 + 0.4 * m.heavy)), cam.u, 0.25) end
	if m.big then
		if m ~= Tk.bulk.main(E.H().list) then Tk.bulk.look(m) end
		if Tk.bulk.step(cam, me, m, hand, dt) then up(m) end
	elseif m.phase == "pull" then
		local wait = m.kind == "ped" and 0 or 0.05 + 0.14 * m.heavy
		local u = clamp((age - wait) / m.time, 0, 1)
		local lift = 0.3 * smooth(age / (0.12 + wait))
		m.along = along(m.along or { 0, 0, 0 }, E.H().v, dt * smooth(len(E.H().v) / CFG.hang_quick))
		local from = plus(m.from, m.along)
		from[3] = from[3] + lift
		local s = smooth(u ^ 0.85)
		m.q = mix(from, hand, s)
		m.q[3] = m.q[3] + clamp(0.03 * m.far0, 0.1, 1.4) * math.sin(math.pi * s)
		if u <= 0 and m.heavy > 0.2 then m.q = along(m.q, { math.sin(t * 61), math.cos(t * 53), 0 }, 0.03 * smooth(age / wait)) end
		if u >= 1 then up(m) end
	else
		m.rel, m.rv = m.rel or minus(m.q, me), m.rv or { 0, 0, 0 }
		spring(m.rel, m.rv, minus(hand, me), m.phase == "wind" and 190 * (1 - 0.6 * m.heavy) or 90 - 66 * m.heavy, m.phase == "wind" and 0.8 or 0.7, dt)
		m.q = plus(me, m.rel)
	end
	local chest = { me[1], me[2], me[3] + 0.3 }
	local d = minus(m.q, chest)
	local least = math.min(m.r, 2.5) + 0.5
	if not m.big and len(d) < least then m.q = along(chest, unit(d, cam.r), least); if m.rel then m.rel = minus(m.q, me) end end
	local v = scale(minus(m.q, m.was), 1 / math.max(dt, 0.004))
	local most = 90 + len(L.on and L.v or { 0, 0, 0 })
	if len(v) > most then v = scale(v, most / len(v)) end
	m.v = mix(m.v, v, ease(40, dt))
	if m.kind == "ped" then
		local quick = E.H().quick
		if quick and not m.hung and not m.asked and (m.phase == "hold" or age > 0.1) then
			m.asked = true
			if m.human and not m.dead then m.lent = hang(m)
			else
				m.hung = body(m)
				held[m.e], m.hung.rigid = m.hung, true
				pin(m, "a fast flight")
			end
		elseif not quick and m.asked and m.phase == "hold" then
			m.asked = nil
			if m.hung then
				Tk.unhang(m)
				m.lent, m.tries, m.kick, m.far, m.shove = nil, 0, t, nil, nil
				setVelocity(m.e, m.v)
				if m.human and not m.dead then
					call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.e, true)
					flop(m)
				else knock(m.e, 0) end
			end
		end
		if not m.hung then drag(m, t) end
	end
	if m.hung then
		m.p = m.q
		sway(m, me, dt)
		if m.hung then return end
	end
	m.p = coords(m.e) or m.p
	if m.ball and L.on then
		local to, by = Tk.bulk.out(m, me, cam, m.p)
		if by > 0.25 then setVelocity(m.e, round(m, along(m.v, minus(to, m.p), 8), dt)); call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, E.me(), true); return end
	end
	Tk.bulk.astray(m, dt)
	Tk.bulk.deafness(m, me)
	local miss = minus(m.was, m.p)
	local late = len(miss)
	if late > 6 then miss = scale(miss, 6 / late) end
	if m.kind == "ped" and m.limp then
		if m.heavyOn == nil then m.heavyOn = true; E.gravity(m.e, true) end
		local bent = m.bent
		local want, is = round(m, along(m.v, miss, 8), dt), velocity(m.e)
		local need = minus(want, is)
		m.slack = late > 0.8 and (m.slack or t) or nil
		if m.bent ~= bent then setVelocity(m.e, want)
		elseif m.slack and t - m.slack > 0.2 or len(need) > 14 then setVelocity(m.e, round(m, along(m.v, miss, 14), dt))
		else
			local was, g = m.shove, m.gain or 0.4
			if was and len(was) > 0.4 then g = dot(need, was) < -0.2 * dot(was, was) and math.max(0.04, g * 0.7) or math.min(0.4, g * 1.01) end
			m.shove, m.gain = need, g
			if g < 0.1 and not Tk.soft then Tk.soft = true; say("hold", "a limp body answers strongly: pushed softly") end
			E.push(m.e, { need[1] * g, need[2] * g, need[3] * g + 9.8 * dt * math.min(1, g / 0.25) })
		end
	else
		local want = along(m.v, miss, 14)
		setVelocity(m.e, m.kind == "ped" and round(m, want, dt) or want)
		m.told = len(want)
		m.at, m.sent = m.p, want
	end
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.e, E.me(), true)
	if m.kind == "ped" then return end
	if Tk.bulk.calm(m) then Tk.bulk.turn(m, cam, dt) else turning(m, me, age, dt) end
	if m.big and not m.deaf then apart() end
	local moved = len(minus(m.p, m.from))
	m.moved = m.moved or moved > 0.35
	m.stuck = not m.moved and len(minus(m.q, m.from)) > 0.35 and moved < 0.06 + 0.1 * age and (m.stuck or t) or nil
	m.caught = m.moved and late > 2.5 + 0.06 * len(m.v) and (m.caught or t) or nil
	if m.rail == nil then m.rail = m.kind == "car" and Tk.grip.train(m.e) and t or false end
	if E.H().quick and (m.phase ~= "pull" and m.moved or sure(m)) and (not m.loose or m.wild) then
		if not m.glued then m.glued, m.gap = t, minus(m.p, m.q) end
		if m.kind == "car" and t > (m.spareT or 0) then m.spareT = t + 1; E.spare(m.e, 3) end
		m.gap = scale(m.gap, math.exp(-7 * dt))
		local to = plus(m.q, m.gap)
		if m.big then to = Tk.bulk.out(m, me, cam, to) end
		if t - m.glued > 0.3 and m.put and len(minus(m.p, m.put)) > 4 then
			m.away = (m.away or 0) + 1
			if m.away > 8 and m.kind == "car" and m.half and not m.rail then Tk.bulk.tie(m, "does not stay where it is put"); m.away = 0
			elseif m.away > 8 then m.loose = true; say("hold", "a %s of radius %.1f does not stay where it is put: pushed again", m.kind, m.r) end
		else m.away = 0 end
		m.put, m.stuck, m.caught, m.lifted = to, nil, nil, m.rail and (m.lifted or t) or nil
		if m.rail and m.rail < 1e9 then m.rail = t end
		setCoords(m.e, to)
		setVelocity(m.e, { 0, 0, 0 })
		m.told, m.at = nil, nil
		if m.deaf then m.behind = m.gap; Tk.bulk.spin(m, dt) end
		if m.glued == t then say("hold", "a %s of radius %.1f flies with them now, %.1f m were missing", m.kind, m.r, len(m.gap)) end
		return
	end
	if m.glued then m.glued, m.put = nil, nil; setVelocity(m.e, m.v) end
	if m.deaf then m.at = nil end
	if m.deaf and not m.rail then
		if not Tk.bulk.set(m, me, cam, dt) then say("hold", "a car far away finds no way round a wall: let go"); E.putDown(m) end
		return
	end
	if m.rail then
		if not m.lifted then m.lifted, m.pace = t, m.pace or len(velocity(m.e)); call("VEHICLE::SET_TRAIN_SPEED", "h,f32->", m.e, 0) end
		local to = m.q
		if ray(m.p, to, 1) then to, m.shut = { m.p[1], m.p[2], m.p[3] + 1 }, (m.shut or 0) + 1 end
		if to == m.q or not ray(m.p, { to[1], to[2], to[3] + 1 }, 1) then setCoords(m.e, mix(m.p, to, ease(12, dt))) end
		if t - m.rail > 2 then
			local on = yes("ENTITY::_IS_ENTITY_ON_TRAIN_TRACK", m.e)
			say("hold", "a carriage of radius %.1f, try %d: %.1f m from its place, %.1f m from where it is to be, on the track %s, the way was shut in %d pictures", m.r, m.tries or 1, moved, late, tostring(on), m.shut or 0)
			m.rail = 1e9
			if late > 5 + 0.1 * len(m.v) then
				if m.tries then
					say("hold", "the carriage does not come: let go")
					E.putDown(m)
					return
				end
				m.tries, m.rail = 2, t
				call("VEHICLE::_SET_TRAIN_DESTRUCTION_ENABLED", "h,b->", m.e, true)
			end
		end
		return
	end
	if m.kind == "car" then
		if m.stuck and t - m.stuck > 0.06 and t > (m.shake or 0) then
			m.shake = t + 0.08
			if yes("ENTITY::IS_ENTITY_ATTACHED", m.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", m.e, true, true) end
			call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, false)
			call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", m.e, true)
			call("PHYSICS::ACTIVATE_PHYSICS", "h->", m.e)
			E.push(m.e, { 0, 0, 3 })
		end
		if m.stuck and t - m.stuck > 0.25 or m.caught and t - m.caught > 0.6 then
			if not m.lifted then say("hold", "a car of radius %.1f %s: lifted by hand", m.r, m.stuck and "sleeps" or "got caught") end
			m.lifted = t
		end
		if m.lifted and t - m.lifted < 0.3 then
			local to = m.q
			if ray(m.p, to, 1) then to = { m.p[1], m.p[2], m.p[3] + 1 } end
			if not ray(m.p, { to[1], to[2], to[3] + 0.5 * m.r }, 1) then m.at = nil; setCoords(m.e, mix(m.p, to, ease(12, dt)))
			elseif m.caught and t - m.caught > 1.5 then say("hold", "a car is caught behind a wall: let go"); E.putDown(m) end
		end
		return
	end
	if m.stuck and t - m.stuck > (m.kind == "obj" and 0.14 or 0.25) then
		Tk.grip.bolt(m, age)
		E.shot[m.e] = t + 30
		Tk.lost = (Tk.lost or 0) + 1
		E.putDown(m)
	elseif m.caught and t - m.caught > 1 then
		say("hold", "a %s got caught on the way, %.0f m from the hand", m.kind == "car" and "car" or "thing", late)
		E.putDown(m)
	end
end
return true
end
