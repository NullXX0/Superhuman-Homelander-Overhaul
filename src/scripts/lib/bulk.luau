-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local call, now, dot, len, unit, scale, along, plus, minus, flat, clamp, smooth, ease = E.call, E.now, E.dot, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.flat, E.clamp, E.smooth, E.ease
local mix, cross, wrap, drift, ray, coords, exists, loads, L, CFG = E.mix, E.cross, E.wrap, E.drift, E.ray, E.coords, E.exists, E.loads, E.L, E.CFG
local K = CFG.bulk
local BODY = 0.6
local X = {}

local function reach(m, n) return m.half[1] * math.abs(dot(m.ax[1], n)) + m.half[2] * math.abs(dot(m.ax[2], n)) + m.half[3] * math.abs(dot(m.ax[3], n)) end
local function turns(m)
	local x, y, z = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", m.e, 2)
	if x then
		local sx, cx, sy, cy, sz, cz = math.sin(x), math.cos(x), math.sin(y), math.cos(y), math.sin(z), math.cos(z)
		m.ax = { { cz * cy - sz * sx * sy, sz * cy + cz * sx * sy, -cx * sy }, { -sz * cx, cz * cx, sx }, { cz * sy + sz * sx * cy, sz * sy - cz * sx * cy, cx * cy } }
	end
end
local function look(m)
	if m.ball then return end
	turns(m)
	m.mid = along(along(scale(m.ax[1], m.heart[1]), m.ax[2], m.heart[2]), m.ax[3], m.heart[3])
end
X.look = look
X.add = function(m)
	if m.kind == "ped" then
		local h = 0.85 * m.r
		if m.r <= 0.8 or 2 * h < K.from then return end
		m.big, m.ball, m.half, m.heart, m.long, m.mid, m.ax = true, true, { h, h, h }, { 0, 0, 0 }, 2 * h, { 0, 0, 0 }, { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
		loads[m.e] = m
		return
	end
	local s = { e = m.e }
	E.middle(s)
	local long = 2 * math.max(s.half[1], s.half[2], s.half[3])
	local big = long >= K.from and long < 600
	if not big and (m.far0 < 10 or long > 600) then return end
	m.big, m.half, m.heart, m.long, m.ax = big, s.half, s.mid, long, { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
	look(m)
	loads[m.e] = m
end
X.main = function(list)
	local best
	for _, m in ipairs(list) do if m.big and not m.gone and (not best or m.long > best.long) then best = m end end
	return best
end
local function points(me, cam)
	local out = { { me[1], me[2], me[3] - 1, 0 }, { me[1], me[2], me[3], 0 }, { me[1], me[2], me[3] + 0.8, 0 } }
	if L.hero then
		local w = unit(L.v, L.f)
		for i = -1, 1, 2 do out[#out + 1] = { me[1] + w[1] * i, me[2] + w[2] * i, me[3] + w[3] * i, 0 } end
	end
	if cam and len(minus(cam.p, me)) < 30 then
		local h = mix(me, cam.p, 0.5)
		out[#out + 1] = { h[1], h[2], h[3], 1 }
		out[#out + 1] = { cam.p[1], cam.p[2], cam.p[3], 1 }
	end
	return out
end
local function side(m, p, c)
	local d, best, cost = minus(p, c), nil, nil
	for i = 1, 3 do
		for s = -1, 1, 2 do
			local go = m.half[i] - s * dot(d, m.ax[i])
			local down = m.ax[i][3] * s
			local w = go
			if down < -0.6 then w = 3 * go
			elseif down > 0.6 then
				local h = reach(m, { 0, 0, 1 })
				if ray(c, { c[1], c[2], c[3] - h - go - 2 }, 1) then w = 1e6 + go end
			end
			if not cost or w < cost then best, cost = { i = i, s = s }, w end
		end
	end
	return best
end
local function gap(m, p, c)
	local d, sum, way = minus(p, c), 0, { 0, 0, 0 }
	for i = 1, 3 do
		local l = dot(d, m.ax[i])
		local o = math.abs(l) - m.half[i]
		if o > 0 then sum = sum + o * o; way = along(way, m.ax[i], l > 0 and o or -o) end
	end
	if sum > 1e-8 then local l = math.sqrt(sum); return l, scale(way, 1 / l) end
	m.exit = m.exit or side(m, p, c)
	local x = m.exit
	return x.s * dot(d, m.ax[x.i]) - m.half[x.i], scale(m.ax[x.i], x.s)
end
local function nearest(m, all, c, who)
	local best = 1e9
	for _, p in ipairs(all) do if p[4] == who then best = math.min(best, (gap(m, p, c))) end end
	return best
end
local function clear(m, all, c, body, eye)
	for _ = 1, 3 do
		local most, way = 0.001, nil
		for _, p in ipairs(all) do
			local l, w = gap(m, p, c)
			local miss = (p[4] == 0 and body or eye) - l
			if miss > most then most, way = miss, w end
		end
		if not way then break end
		c = along(c, way, -most)
	end
	return c
end
local function grows(had, is, full, dt)
	if not had or is < math.min(had, 0) - 0.5 then had = math.min(full, is) end
	return math.min(full, had + K.leave * dt)
end
local function room(m, all, c, dt)
	local is, eye = nearest(m, all, c, 0), nearest(m, all, c, 1)
	m.need, m.eye = grows(m.need, is, K.rest + BODY, dt), grows(m.eye, eye, K.gap, dt)
	if math.min(is, eye) > 0.4 then m.exit = nil end
end
local function softly(m, all, c, move, dt)
	for _, p in ipairs(all) do
		local l, w = gap(m, p, c)
		local need = p[4] == 0 and (m.need or 0) or (m.eye or 0)
		local over = dot(move, w) - math.max(l - need, 0) * math.min(K.soft * dt, 1)
		if l > 0 and over > 0 then move = along(move, w, -over) end
	end
	return move
end
X.out = function(m, me, cam, at)
	local c, all = plus(at, m.mid), points(me, cam)
	if not m.need then room(m, all, c, 0) end
	local q = clear(m, all, c, math.min(K.gap + BODY, m.need), math.min(0.5 * K.gap, m.eye))
	return minus(q, m.mid), len(minus(q, c))
end

X.point = function(H, m, cam, me, dt)
	look(m)
	local chest = { me[1], me[2], me[3] + 0.4 }
	local hr, hu, hf, hz = reach(m, cam.r), reach(m, cam.u), reach(m, cam.f), reach(m, { 0, 0, 1 })
	local ty = CFG.hang_edge * math.tan(math.rad(clamp(cam.fov, 20, 130)) / 2)
	local tx = ty * (L.eyes and L.eyes.aspect or 16 / 9)
	local over = smooth((hr - 3.5) / 2.5)
	local left = CFG.hang_side + math.min(hr, 6)
	local d = minus(chest, cam.p)
	local back = math.max(dot(d, cam.f), 0)
	local first = back + hf + K.rest + BODY + 0.5
	local want = math.max((hf * ty + hu + over * hu + (1 - over) * (CFG.hang_up + 0.3 * hu)) / math.max(ty - over * K.free, 0.1), hf + (left + hr) / tx)
	local far = clamp(want, first, first + K.away * m.long)
	local high = over * (hu + K.free * far) + (1 - over) * (CFG.hang_up + 0.3 * hu)
	local p = along(along(along(cam.p, cam.f, far), cam.r, -left), cam.u, high)
	d = minus(p, chest)
	local l = len(d)
	local n = scale(d, 1 / l)
	local hd = reach(m, n)
	local q, _, wall = ray(chest, along(p, n, hd), 1)
	local free = q and math.max(wall - hd - 0.3, 0) / l or 1
	H.near = math.min(1, (H.near or free) + (free - (H.near or free)) * ease(free < (H.near or free) and 8 or 3, dt))
	local least = math.min((hd + K.rest + BODY) / l, 1)
	p = along(chest, d, math.max(H.near, least))
	if H.near < least then p = mix(p, { me[1], me[2], me[3] + 1 + K.rest + BODY + hz }, smooth(1.5 * (1 - H.near / least))) end
	local floor = me[3] - 1 - math.min(L.ground or 99, L.water or 99)
	local g = ray(p, { p[1], p[2], p[3] - hz - 1.5 }, 1)
	if g then floor = math.max(floor, g[3]) end
	local w = E.waterUnder(p)
	if w then floor = math.max(floor, p[3] - 1 - w) end
	p[3] = math.max(p[3], floor + hz + 0.8)
	return p
end

X.step = function(cam, me, m, hand, dt)
	local t, big = now(), math.max(m.long / 2, 2)
	local age = t - m.t0
	if not m.rel then
		m.rel = minus(plus(m.q, m.mid), me)
		m.rv = minus(m.v, E.H().v)
		m.hv = E.H().v
	end
	local fast, most = 4.5 * (3 / math.max(big, 3)) ^ 0.45, math.max(14 + 0.6 * big, 0.45 * m.far0)
	local jerk = minus(E.H().v, m.hv)
	m.rv = along(m.rv, jerk, -math.min(K.late, 1.5 * fast * fast * dt / math.max(len(jerk), 1e-3)))
	m.hv = E.H().v
	local slow = m.phase == "pull" and age < 0.05 + 0.14 * m.heavy
	local to = slow and m.rel or minus(hand, me)
	if m.phase == "wind" then fast = 1.6 * fast end
	if m.phase == "pull" and not slow then
		local u = smooth((age - 0.2) / 0.7)
		to = { m.rel[1] + (to[1] - m.rel[1]) * u, m.rel[2] + (to[2] - m.rel[2]) * u, to[3] }
	end
	local ro, rt = len(flat(m.rel)), len(flat(to))
	if ro > 2 and rt > 2 then
		local a = math.atan2(m.rel[2], m.rel[1])
		local turn = wrap(math.atan2(to[2], to[1]) - a)
		if math.abs(turn) > 2.5 and m.way then turn = m.way * math.abs(turn) end
		m.way = math.abs(turn) > 1 and (turn > 0 and 1 or -1) or nil
		if m.way then to = { math.cos(a + m.way) * rt, math.sin(a + m.way) * rt, to[3] } end
	end
	local x = minus(m.rel, to)
	local l = len(x)
	if l > 2 * most / fast then x = scale(x, 2 * most / fast / l); to = minus(m.rel, x) end
	local s = scale(along(m.rv, x, fast), dt)
	local e = math.exp(-fast * dt)
	m.rv = scale(along(m.rv, s, -fast), e)
	if len(m.rv) > 2 * most + len(E.H().v) then m.rv = scale(unit(m.rv), 2 * most + len(E.H().v)) end
	local all, was = points(me, cam), m.rel
	local move = minus(plus(to, scale(plus(x, s), e)), was)
	local eased = softly(m, all, plus(me, was), move, dt)
	m.rv = along(m.rv, minus(eased, move), 1 / math.max(dt, 0.004))
	m.rel = plus(was, eased)
	local c = plus(me, m.rel)
	room(m, all, c, dt)
	local q = clear(m, all, c, m.need, m.eye)
	local push = minus(q, c)
	local by = len(push)
	if by > 0.001 then
		local n = scale(push, 1 / by)
		m.rv = along(m.rv, n, math.max(0, -dot(m.rv, n)))
		m.rel = minus(q, me)
	end
	m.q = minus(q, m.mid)
	if m.phase == "pull" and age > 0.5 and (l < 1.5 + 0.1 * big or age > 3) then m.phase = "hold"; return true end
	return false
end

X.calm = function(m) return m.big and m.long >= K.calm end
X.turn = function(m, cam, dt)
	local t, big = now(), m.long / 2
	local own = m.half[1] > m.half[2] and m.ax[1] or m.ax[2]
	local most = K.turn * (3 / math.max(big, 3)) ^ 0.6
	local off = wrap(math.atan2(cam.r[2], cam.r[1]) - math.atan2(own[2], own[1]) + (m.ends or 0))
	if math.abs(off) > 1.75 then m.ends = (m.ends or 0) == 0 and math.pi or 0; off = wrap(off + math.pi) end
	local go = scale(minus(m.v, m.v0 or m.v), 1 / math.max(dt, 0.004))
	m.v0 = m.v
	if len(go) > 30 then go = scale(go, 30 / len(go)) end
	m.go = mix(m.go or { 0, 0, 0 }, go, ease(2.5, dt))
	local k = 0.02 * (3 / math.max(big, 3)) ^ 0.7
	local want = unit({ m.go[1] * k + 0.02 * drift(t * 0.4, m.seed), m.go[2] * k + 0.02 * drift(t * 0.35, m.seed + 4), 1 })
	local w = scale(cross(m.ax[3], want), 1.6)
	if dot(m.ax[3], want) < -0.6 then w = along(w, own, 1) end
	if len(w) > most then w = scale(w, most / len(w)) end
	w[3] = w[3] + clamp(0.9 * off, -most, most)
	m.w = mix(m.w or { 0, 0, 0 }, w, ease(2.5, dt))
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", m.e, m.w[1], m.w[2], m.w[3])
end

X.deafness = function(m, me)
	if not m.half or m.ball or m.wild or m.kind == "obj" and (m.bolted or not m.dynamic) then return end
	local far, t = len(minus(m.p, me)), now()
	if far < 10 then
		if m.deaf then call("PHYSICS::ACTIVATE_PHYSICS", "h->", m.e) end
		m.deaf, m.hush = nil, nil
	elseif not m.deaf then
		if far > 12 and (m.told or 0) > 1.5 and len(E.velocity(m.e)) < 0.15 then m.hush = m.hush or t else m.hush = nil end
		if m.hush and t - m.hush > 0.04 then
			m.deaf, m.behind, m.moved = t, minus(m.p, m.was), true
			if m.log then m.log.deaf = far end
		end
	end
end
X.tie = function(m, why)
	if m.wild or not m.half or m.ball or m.rail then return end
	local pace = len(E.velocity(m.e))
	m.wild, m.moved, m.at = true, true, nil
	m.deaf, m.behind = m.deaf or now(), minus(m.p, m.q)
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, true)
	local pilot = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", m.e, -1)
	pilot = pilot and exists(pilot) and pilot ~= E.me() and pilot or nil
	if pilot then call("TASK::CLEAR_PED_TASKS", "h,b,b->", pilot, false, false) end
	X.ties = (X.ties or 0) + 1
	if X.ties <= 20 then E.log(string.format("check: a %s of %.1f m %s: held fast, set by hand; %.0f m/s, %.0f m away, %s", m.kind, m.long, why, pace, m.far0, pilot and "with a pilot" or "nobody at the wheel")) end
end
X.tame = function(m)
	if not m.wild then return end
	m.wild = nil
	if not exists(m.e) then return end
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, false)
	call("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", m.e, true)
	call("PHYSICS::ACTIVATE_PHYSICS", "h->", m.e)
end
X.astray = function(m, dt)
	if m.kind ~= "car" or m.wild or m.rail or not m.at or not m.sent then return end
	local is = scale(minus(m.p, m.at), 1 / math.max(dt, 0.004))
	if len(is) > 5 and len(minus(is, m.sent)) > 10 + 0.5 * len(m.sent) then m.odd = (m.odd or 0) + dt else m.odd = math.max(0, (m.odd or 0) - dt) end
	if m.odd > 0.12 then X.tie(m, "goes its own way") end
end
X.spin = function(m, dt)
	turns(m)
	if not m.ax or not m.w then return end
	local f, u = unit(along(m.ax[2], cross(m.w, m.ax[2]), dt)), along(m.ax[3], cross(m.w, m.ax[3]), dt)
	local r = unit(cross(f, u))
	E.setRotation(m.e, E.angles(r, f, cross(r, f)))
end
X.set = function(m, me, cam, dt)
	m.behind = scale(m.behind, math.exp(-7 * dt))
	local to = plus(m.q, m.behind)
	if m.big then to = X.out(m, me, cam, to) end
	if ray(m.p, to, 1) then
		to = { m.p[1], m.p[2], m.p[3] + 12 * dt }
		m.behind, m.shut = minus(to, m.q), (m.shut or 0) + dt
		if m.shut > 2.5 then return false end
	else m.shut = nil end
	E.setCoords(m.e, to)
	E.setVelocity(m.e, { 0, 0, 0 })
	X.spin(m, dt)
	m.stuck, m.caught, m.lifted, m.told = nil, nil, nil, nil
	return true
end
local function falls(m, at, t, dt)
	if len(E.velocity(m.e)) > 0.3 then m.deaf = nil; return false end
	if t - m.free < 0.15 then return true end
	for _, o in ipairs(E.flying()) do if o.e == m.e then return true end end
	m.sink = (m.sink or 0) + 9.8 * dt
	local c, h, step = plus(at, m.mid), reach(m, { 0, 0, 1 }), m.sink * dt
	local q = ray(c, { c[1], c[2], c[3] - h - step }, E.SOLID)
	local w = E.waterUnder(c)
	if w and c[3] - 1 - w > c[3] - 0.5 * h - step or t - m.free > 12 then m.deaf = nil; return false end
	if q then step, m.deaf = c[3] - h - q[3], nil end
	E.setCoords(m.e, { at[1], at[2], at[3] - step })
	return m.deaf ~= nil
end

local BONES = { "SKEL_Head", "SKEL_Spine3", "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_L_Foot", "SKEL_R_Foot" }
local told = 0
local function measure(m, at, t, me)
	local o = m.log
	if not o then o = { near = 99, leap = 0, hits = 0, eye = 0, n = 0, t0 = t }; m.log = o end
	look(m)
	local c, exit, near = plus(at, m.mid), m.exit, 99
	for _, b in ipairs(BONES) do
		local p = L.bone(b)
		if p then near = math.min(near, (gap(m, p, c))) end
	end
	if o.n == 0 then o.from = near end
	if near >= K.gap then o.out = true end
	if (o.out or o.from >= K.gap) and near < o.near then o.near, o.nearT, o.pace, o.phase = near, t - o.t0, len(L.on and L.v or E.velocity(me)), m.brake and "stopping it" or m.phase end
	local x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
	if x and o.out and (gap(m, { x, y, z }, c)) <= 0 then o.eye = o.eye + 1 end
	m.exit = exit
	local hit = call("ENTITY::IS_ENTITY_TOUCHING_ENTITY", "h,h->b", me, m.e) == true or call("PED::IS_PED_RAGDOLL", "h->b", me) == true
	if hit and not o.hit then o.hits = o.hits + 1 end
	o.hit = hit
	local p = coords(me)
	local a, b = o.b, { t = t, w = c, r = minus(c, p) }
	if a and o.a and t - o.t0 > 1 then
		local g, h = a.t - o.a.t, t - a.t
		if g > 0 and g < 0.06 and h > 0 and h < 0.06 then
			local best = 99
			for _, k in ipairs({ "w", "r" }) do best = math.min(best, len(minus(b[k], along(a[k], minus(a[k], o.a[k]), h / g)))) end
			best = best * math.min(1, 0.034 / h) ^ 2
			if best > o.leap then o.leap, o.leapT, o.how = best, t - o.t0, m.deaf and "by hand" or m.glued and "fast" or m.phase end
		end
	end
	o.a, o.b, o.n = a, b, o.n + 1
end
local function tell(m, t)
	local o = m.log
	m.log = nil
	if not o or o.n < 5 or told >= 60 then return end
	told = told + 1
	local bad = (o.near < 1 and "NEAR " or "") .. (o.hits > 0 and "HIT " or "") .. (o.leap > 0.4 and "LEAP " or "") .. (o.eye > 0 and "EYE " or "")
	E.log(string.format("check: held %s%s of %.1f m, %.1f s: nearest %.2f m to the body (at %.1f s, %s, %.0f m/s), struck %d times, leap %.2f m (at %.1f s, %s), camera inside %d of %d pictures%s%s", bad == "" and "" or "BAD " .. bad, m.kind, m.long, t - o.t0,
		o.near, o.nearT or 0, o.phase or "-", o.pace or 0, o.hits, o.leap, o.leapT or 0, o.how or "-", o.eye, o.n,
		o.from < K.gap and string.format(", taken from inside (%.1f), %s", o.from, o.out and "came out" or "NEVER out") or "", (o.deaf and string.format(", did not listen %.0f m away: set by hand", o.deaf) or "") .. (m.kind == "obj" and string.format(", bolted %s, dynamic %s", tostring(m.bolted), tostring(m.dynamic)) or m.ball and ", a beast" or "")))
end

X.tick = function(dt)
	if next(loads) == nil then return end
	local t, me = now(), E.me()
	local p = L.on and L.p or coords(me)
	for e, m in pairs(loads) do
		local at = exists(e) and coords(e)
		if not at or not p then tell(m, t); loads[e] = nil
		else
			if E.mine()[e] then
				m.free = nil
				if m.big and E.H() and not E.H().haul and table.find(E.H().list, m) then measure(m, at, t, me) else tell(m, t) end
			else
				tell(m, t)
				m.free = m.free or t
				look(m)
				local on = m.deaf and falls(m, at, t, dt)
				local wide = nearest(m, points(p), plus(at, m.mid), 0)
				if not on and (wide > K.part or t - m.free > 5 and wide > 0.2 or t - m.free > 30) then loads[e] = nil end
			end
			if loads[e] then
				call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", e, me, true)
				call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", me, e, true)
			end
		end
	end
end
return X
end
