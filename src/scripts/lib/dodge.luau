-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt





return function(E)
local CFG, along, scale, minus, L, cross, dot, len, clamp, unit = E.CFG, E.along, E.scale, E.minus, E.L, E.cross, E.dot, E.len, E.clamp, E.unit
local qrot, qvec, ray, Hit, SOLID, sound, rumble, log, BTN, now = E.qrot, E.qvec, E.ray, E.Hit, E.SOLID, E.sound, E.rumble, E.log, E.BTN, E.now
local plus, Wall, ease = E.plus, E.Wall, E.ease

local C = CFG.dodge
local SCAN, RAYS, SUMS, KEEP = 8, 26, 900, 40
local GAP, NOSE, TAIL = 0.2, 1.1, 0.9
local X = { said = 0, n = 0, pts = {}, k = 0, waitT = 0, bareT = 0, x = { 0, 0, 0 }, lean = 0, leanT = 0, saidT = -9, lookT = -9 }
local WAYS = {}
do
	for _, size in ipairs({ 0.35, 0.65, 1, 1.4, 1.9, 2.5, 3.2, 4, 5, 6.5, 8 }) do
		for _, w in ipairs({ { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1.12 }, { 0.71, 0.71, 1.08 }, { -0.71, 0.71, 1.08 }, { 0, -1, 1.4 }, { 0.71, -0.71, 1.3 }, { -0.71, -0.71, 1.3 } }) do
			WAYS[#WAYS + 1] = { x = size * w[1], y = size * w[2], cost = size * w[3], size = size }
		end
	end
	table.sort(WAYS, function(a, b) return a.cost < b.cost end)
end

local function shape(u)
	if u >= 1 then return 1, 0, 0 end
	local a = u * u * u
	return a * (10 - 15 * u + 6 * u * u), u - a * (6 - 8 * u + 3 * u * u), u * u * 0.5 - a * (1.5 - 1.5 * u + 0.5 * u * u)
end
local function thrust(u)
	if u >= 1 then return 0, 0, 0 end
	return 60 * u - 180 * u * u + 120 * u * u * u, -36 * u + 96 * u * u - 60 * u * u * u, 1 - 9 * u + 18 * u * u - 10 * u * u * u
end
local function at(o, age) local a, b, c = shape(age / o.T); return along(along(scale(o.d, a), o.v, b * o.T), o.a, c * o.T * o.T) end
local function pushed(o, age) local a, b, c = thrust(age / o.T); return along(along(scale(o.d, a / (o.T * o.T)), o.v, b / o.T), o.a, c) end
local function speed(o, age) return scale(minus(at(o, age + 0.005), at(o, age)), 200) end

local function wide(r, u)
	local b = { l = -0.45, r = 0.45, d = -0.5, u = 0.8, nose = NOSE }
	if L.seize.o then b.l, b.r, b.d, b.u, b.nose = -0.85, 0.85, -1, 1, 1.4 elseif L.has then b.l, b.r = -0.8, 0.8 end
	local o = L.haul.o
	local m = o and o.at == "hold" and o.c and o.m
	if m and m.half and m.ax then
		local c, dir = minus(o.c, L.p), cross(u, r)
		local function half(n) return m.half[1] * math.abs(dot(m.ax[1], n)) + m.half[2] * math.abs(dot(m.ax[2], n)) + m.half[3] * math.abs(dot(m.ax[3], n)) end
		if len(c) < 40 then
			local x, y, hx, hy = dot(c, r), dot(c, u), half(r), half(u)
			b.l, b.r, b.d, b.u = math.min(b.l, x - hx), math.max(b.r, x + hx), math.min(b.d, y - hy), math.max(b.u, y + hy)
			b.nose = math.max(NOSE, half(dir))
		end
	end
	return b
end
local function way(h, t)
	local s = h.speed * (h.boost or 1)
	local o = h.edge and not h.edge.small and h.edge
	local v, from = minus(L.v, X.x), L.p
	local base = len(v)
	if o or base < 0.7 * s or base > 1.4 * s or dot(v, h.dir) < 0.8 * base then v, base = scale(h.dir, s), s end
	if o then
		local u = clamp((t - o.t0) / o.s, 0, 1)
		from = along(from, o.way, o.off * (1 - u * u * (3 - 2 * u)))
	end
	local dir, w = scale(v, 1 / base), h.w or { 0, 0, 0 }
	local turn, far = len(w), C.ahead
	local n = 1
	if turn * base > 4 then
		local one = math.sqrt(2 / (turn * base))
		n = math.min(math.ceil(far / one), 4)
		far = math.min(far, n * one)
	end
	local r = unit(cross(dir, math.abs(dir[3]) > 0.95 and L.f or { 0, 0, 1 }), { 1, 0, 0 })
	local y = { s = base, far = far, dir = dir, r = r, u = cross(r, dir), one = far / n }
	for i = 1, n do
		local a = n > 1 and (1 - math.exp(-1.2 * (i - 0.5) * y.one)) / 1.2 or 0
		local d = a > 0 and qrot(qvec(scale(w, a)), dir) or dir
		y[i] = { p = from, d = d }
		from = along(from, d, base * y.one)
	end
	return y
end
local function seen(y, q)
	local best, tt, xx, yy
	for i = 1, #y do
		local o = y[i]
		local dx, dy, dz = q[1] - o.p[1], q[2] - o.p[2], q[3] - o.p[3]
		local l = dx * o.d[1] + dy * o.d[2] + dz * o.d[3]
		local out = math.max(-l, l - y.s * y.one, 0)
		if best == nil or out < best then
			dx, dy, dz = dx - o.d[1] * l, dy - o.d[2] * l, dz - o.d[3] * l
			best, tt = out, (i - 1) * y.one + l / y.s
			xx, yy = dx * y.r[1] + dy * y.r[2] + dz * y.r[3], dx * y.u[1] + dy * y.u[2] + dz * y.u[3]
		end
	end
	return tt, xx, yy
end

local rays, bare = 0, false
local function crown(a, b)
	if L.deep.on then return nil end
	rays = rays + 1
	local q, _, d, e = ray(a, b, -1)
	if not q or q[3] < L.p[3] - 1 - math.max(L.ground, 0) + C.leaves or L.water and q[3] < L.p[3] - L.water + 0.5 then return nil end
	if e then
		local k = not Hit.mine[e] and Hit.sort(Hit.whole(e))
		if Hit.mine[e] or k and k.kind ~= "obj" then return nil end
	end
	rays = rays + 1
	local _, _, hard = ray(a, along(q, unit(minus(b, a)), 0.6), 95)
	if hard and hard < d + 0.5 then return nil end
	return d, q
end
local function blocks(a, b, low)
	rays = rays + 1
	local q, n, d, e = ray(a, b, SOLID)
	local moves = false
	if q and e then
		local k = not Hit.mine[e] and Hit.sort(Hit.whole(e))
		if k and k.kind == "car" and (k.mass >= CFG.pierce_mass or Hit.saint(e)) then moves = true
		elseif Hit.mine[e] or k and k.kind ~= "obj" then
			rays = rays + 1
			q, n, d, e = ray(a, b, 1 + 16, e)
			if q and e and (Hit.mine[e] or Hit.mine[Hit.whole(e)]) then q, n, d = ray(a, b, 1) end
		end
	end
	if not q or n[3] > 0.6 and not low then return nil end
	return d, q, moves, n[3] > 0.6
end
local function keep(y, q, moves, t, soft)
	local tt, xx, yy = seen(y, q)
	for _, o in ipairs(X.pts) do
		if math.abs(o.t - tt) * y.s < 0.6 and math.abs(o.x - xx) < 0.1 and math.abs(o.y - yy) < 0.25 then o.q, o.t, o.x, o.y, o.till, o.soft = q, tt, xx, yy, t + (moves and 0.12 or 1.5), o.soft and soft; return o end
	end
	X.k = X.k % KEEP + 1
	local o = { q = q, t = tt, x = xx, y = yy, till = t + (moves and 0.12 or 1.5), soft = soft }
	if X.pts[X.k] then X.pts[X.k] = o else X.pts[#X.pts + 1] = o end
	return o
end
local sums = 0
local function meets(b, m, o, gap, s)
	if o.soft and bare then return false end
	sums = sums + 1
	if o.t * s < (m and -TAIL or 0.3) then return false end
	for i = 0, 1 do
		local x, y, air = o.x, o.y, gap
		if m then
			local p, q, r = shape(math.max(o.t + (i == 0 and -b.nose or TAIL) / s, 0) / m.T)
			q, r, air = q * m.T, r * m.T * m.T, gap * p
			x, y = x - m.x * p - m.vx * q - m.ax * r, y - m.y * p - m.vy * q - m.ay * r
		end
		if x > b.l - air and x < b.r + air and y > b.d - air and y < b.u + air then return true end
		if not m then return false end
	end
	return false
end
local function first(b, m, gap, s, last)
	local best
	for _, o in ipairs(X.pts) do
		if (not best or o.t < best.t) and (not last or o.t < last) and meets(b, m, o, gap, s) then best = o end
	end
	return best
end
local function hard(m)
	local most = 0
	for i = 0, 4 do
		local p, q, r = thrust(0.2 * i)
		p, q = p / (m.T * m.T), q / m.T
		local x, y = m.x * p + m.vx * q + m.ax * r, m.y * p + m.vy * q + m.ay * r
		most = math.max(most, x * x + y * y)
	end
	return math.sqrt(most)
end

local function limit(s) return C.pull * math.max(1, s / 150) * (X.tight and C.late or 1) end
local function over(h, y, b, m, hit, t)
	X.o = { d = along(scale(y.r, m.x), y.u, m.y), v = X.o and speed(X.o, X.o.age) or { 0, 0, 0 }, a = X.o and pushed(X.o, X.o.age) or { 0, 0, 0 }, T = m.T, age = 0, r = y.r }
	local late = X.tight and hard(m) > C.pull * math.max(1, y.s / 150)
	X.job, X.tight = nil, nil
	local size = math.sqrt(m.x * m.x + m.y * m.y)
	if t - X.saidT > 0.4 then
		sound("whoosh", clamp(0.3 + 0.25 * size, 0.3, 0.9), along(L.p, unit(X.o.d, y.r), -1))
		rumble(0.08, clamp(0.12 + 0.08 * size, 0.1, 0.4))
	end
	X.saidT = t
	X.said = X.said + 1
	if X.said <= 80 then
		log(string.format("check: dodged, %.2f m %s%sin %.2f s, seen %.0f m ahead at %.0f m/s, %.0f m/s2 at most, %d pieces%s", size, m.y > 0.3 * size and "over " or m.y < -0.3 * size and "under " or "",
			m.x > 0.3 * size and "to the right " or m.x < -0.3 * size and "to the left " or "", m.T, hit.t * y.s, y.s, hard(m), #y, (b.r > 0.5 and ", loaded" or "") .. (hit.soft and ", leaves" or "") .. (late and ", at the last moment" or "")))
	end
end
local function middle(y, b, m, hit, last)
	local at_ = clamp(hit.t + 0.15 / y.s, 0, y.far)
	local i = math.min(math.floor(at_ / y.one) + 1, #y)
	local p = along(along(along(y[i].p, y[i].d, (at_ - (i - 1) * y.one) * y.s), y.r, m.x), y.u, m.y)
	local gl, gr = blocks(p, along(p, y.r, b.l - 3)), blocks(p, along(p, y.r, b.r + 3))
	gl, gr = gl and gl + b.l, gr and gr - b.r
	local more = gl and gr and 0.5 * (gr - gl) or gl and math.max(0.55 - gl, 0) or gr and -math.max(0.55 - gr, 0) or 0
	if math.abs(more) < 0.05 then return m end
	local o = { T = m.T, x = m.x + more, y = m.y, vx = m.vx, vy = m.vy, ax = m.ax, ay = m.ay }
	if hard(o) > limit(y.s) or first(b, o, 0.05, y.s, last) then return m end
	return o
end
local function search(h, y, b, hit, t)
	local job = X.job
	if not job or t - job.t > 0.25 then job = { i = 1, k = 0, t = t }; X.job = job end
	job.t = t
	local o, zero = X.o, { 0, 0, 0 }
	local v, a = o and speed(o, o.age) or zero, o and pushed(o, o.age) or zero
	local rest = o and minus(o.d, at(o, o.age)) or zero
	local rx, ry, vx, vy, ax, ay = dot(rest, y.r), dot(rest, y.u), dot(v, y.r), dot(v, y.u), dot(a, y.r), dot(a, y.u)
	local T = clamp(hit.t - b.nose / y.s - 0.03, 0.08, C.time)
	local most, room = (h.vert ~= "climb" and (BTN.fast.down or BTN.jump.down) and math.min(C.most, 4) or C.most) + 0.5 * (b.r - b.l - 0.9), math.min(L.ground, L.water or 99)
	local gap = X.tight and 0.05 or GAP
	local last = math.min(hit.t + (X.tight and math.max(0.25, 12 / y.s) or math.max(0.4, 18 / y.s)), y.far)
	while job.i <= #WAYS do
		local w = WAYS[job.i]
		local m = { T = T, x = rx + w.x, y = ry + w.y, vx = vx, vy = vy, ax = ax, ay = ay }
		local low = w.y < 0
		local fits = m.x * m.x + m.y * m.y <= most * most and hard(m) <= limit(y.s) and (not low or room + b.d + m.y > 0.8) and not first(b, m, gap, y.s, last)
		while fits and job.k < 8 do
			if rays >= RAYS then return end
			local k = job.k
			job.k = k + 1
			local x = m.x + b.l + (b.r - b.l) * ((k % 4) + (k > 3 and 0.75 or 0.25)) / 4
			local z = m.y + b.d + (b.u - b.d) * (k % 2 == (k > 3 and 1 or 0) and 0.85 or 0.2)
			for i = 1, #y do
				if (i - 1) * y.one >= last then break end
				local p = along(along(y[i].p, y.r, x), y.u, z)
				local e = along(p, y[i].d, y.s * math.min(y.one, last - (i - 1) * y.one))
				local _, q, moves, floor
				if k % 2 == 0 and not bare then
					_, q = crown(p, e)
					if q and meets(b, m, keep(y, q, false, t, true), gap, y.s) then fits = false; break end
				end
				_, q, moves, floor = blocks(p, e, low)
				if floor then fits = false; break end
				if q and meets(b, m, keep(y, q, moves, t), gap, y.s) then fits = false; break end
				if q then
					p = along(q, y[i].d, 1.5)
					if dot(minus(e, p), y[i].d) > 0 then _, q, moves, floor = blocks(p, e, low) else q = nil end
					if q and floor then fits = false; break end
					if q and meets(b, m, keep(y, q, moves, t), gap, y.s) then fits = false; break end
				end
			end
		end
		if fits then over(h, y, b, middle(y, b, m, hit, last), hit, t); return end
		job.i, job.k = job.i + 1, 0
		if sums > SUMS then return end
	end
	X.tight = not X.tight
	if X.tight then job.i, job.k = 1, 0; return end
	if not bare then
		for _, p in ipairs(X.pts) do if p.soft then X.bareT, X.job = t + 0.5, nil; return end end
	end
	X.job, X.waitT = nil, t + 0.06
end
local function mark(h, t)
	local o = X.o
	if h.edge and not h.edge.small then return end
	if not o then h.edge = nil; return end
	local rest = minus(o.d, at(o, o.age))
	h.edge = { way = unit(rest, o.r), off = len(rest), t0 = t, s = 1e9, clip = t, small = true, played = true, felt = true }
end
X.look = function(h, dt)
	local t = now()
	local s = h.speed * (h.boost or 1)
	X.lookT = t
	if C.most <= 0 or t < h.burst or s < 20 or h.wall or h.strike or h.facade or h.tuck or L.flare then
		X.job, X.tight = nil, nil
		if #X.pts > 0 then X.pts, X.k = {}, 0 end
		if C.most <= 0 or h.wall or h.strike or h.facade or h.tuck or L.flare or X.h ~= h then X.o = nil; if h.edge and h.edge.small then h.edge = nil end end
		return
	end
	if X.h ~= h then X.h, X.o, X.pts, X.k, X.job, X.tight = h, nil, {}, 0, nil, nil end
	rays, sums, bare = 0, 0, t < X.bareT
	local y = way(h, t)
	local b = wide(y.r, y.u)
	for i = #X.pts, 1, -1 do
		local o = X.pts[i]
		o.t, o.x, o.y = seen(y, o.q)
		if t > o.till or o.t * y.s < -TAIL then X.pts[i] = X.pts[#X.pts]; X.pts[#X.pts] = nil; X.k = #X.pts end
	end
	local o = X.o
	local rest = o and minus(o.d, at(o, o.age)) or { 0, 0, 0 }
	for i = 1, SCAN do
		X.n = X.n + 1
		local p, k = y[X.n % #y + 1], math.floor(X.n / #y)
		local x, z = (0.5 + k * 0.7548777) % 1, (0.5 + k * 0.5698403) % 1
		local a = along(along(plus(p.p, rest), y.r, b.l + (b.r - b.l) * x), y.u, b.d + (b.u - b.d) * z)
		local _, q, moves = blocks(a, along(a, p.d, y.s * y.one))
		if q then keep(y, q, moves, t) end
		if i % 4 == 1 and not bare then
			_, q = crown(a, along(a, p.d, y.s * y.one))
			if q then keep(y, q, false, t, true) end
		end
	end
	local m
	if o and o.age < o.T then
		local v, a, left = speed(o, o.age), pushed(o, o.age), o.T - o.age
		m = { T = left, x = dot(rest, y.r), y = dot(rest, y.u), vx = dot(v, y.r), vy = dot(v, y.u), ax = dot(a, y.r), ay = dot(a, y.u) }
	end
	local hit = first(b, m, 0, y.s)
	if hit and h.rear and Wall.halts(h.rear, y.s) < hit.t * y.s - 2 then hit = nil end
	if not hit then X.job, X.tight = nil, nil elseif t >= X.waitT then search(h, y, b, hit, t) end
	mark(h, t)
end
X.flies = function(dt)
	local h, o = L.hero, X.o
	X.x = { 0, 0, 0 }
	if not h or not o then return end
	if X.h ~= h or now() - X.lookT > 0.1 then X.o = nil; mark(h, now()); return end
	dt = math.max(dt, 0.001)
	X.x = scale(minus(at(o, o.age + dt), at(o, o.age)), 1 / dt)
	X.x = along(X.x, h.dir, -dot(X.x, h.dir))
	o.age = o.age + dt
	L.move.turn("dodge", plus(L.v, X.x))
	if o.age >= o.T then X.o = nil end
	mark(h, now())
end
X.bank = function()
	local t, o = now(), X.o
	local want = o and L.hero == X.h and 0.6 * clamp(dot(pushed(o, o.age), o.r) / (0.6 * limit(X.h.speed)), -1, 1) or 0
	X.lean = X.lean + (want - X.lean) * ease(14, clamp(t - X.leanT, 0, 0.1))
	X.leanT = t
	return X.lean
end
L.dodge = X
end
