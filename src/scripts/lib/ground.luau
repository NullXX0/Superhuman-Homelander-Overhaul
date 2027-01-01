local bundled_marks = (function()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local call, J, now, log = E.call, E.J, E.now, E.log
local dot, len, unit, scale, along, minus = E.dot, E.len, E.unit, E.scale, E.along, E.minus
local clamp, smooth, exists, ray, setCoords, setRotation, show, angles = E.clamp, E.smooth, E.exists, E.ray, E.setCoords, E.setRotation, E.show, E.angles
local Fx, Tk, L, CFG, slabs = E.Fx, E.Tk, E.L, E.CFG, E.slabs
local PI = math.pi

local K = E.CFG.marks

local KINDS = {
	hard   = { hard = true, dark = { 0.115, 0.105, 0.095 }, light = { 0.66, 0.64, 0.60 }, dust = { 0.50, 0.48, 0.45 }, print = 0.12, smear = 0.45, haze = 0.7 },
	unsure = { dark = { 0.20, 0.175, 0.145 }, light = { 0.62, 0.57, 0.49 }, dust = { 0.50, 0.46, 0.40 }, print = 0.24, smear = 0.45, haze = 0.8 },
	sand   = { soft = true, dark = { 0.33, 0.26, 0.18 }, light = { 0.86, 0.80, 0.68 }, dust = { 0.66, 0.59, 0.47 }, print = 0.50, smear = 0.45, haze = 1 },
	earth  = { soft = true, litter = true, dark = { 0.17, 0.125, 0.085 }, light = { 0.52, 0.43, 0.32 }, dust = { 0.45, 0.38, 0.30 }, print = 0.45, smear = 0.45, haze = 0.9 },
	grass  = { soft = true, litter = true, clods = true, burns = true, dark = { 0.13, 0.11, 0.06 }, light = { 0.40, 0.37, 0.22 }, dust = { 0.38, 0.34, 0.25 }, print = 0.35, smear = 0.40, haze = 0.45 },
	mud    = { soft = true, litter = true, clods = true, dark = { 0.12, 0.09, 0.065 }, light = { 0.36, 0.30, 0.23 }, dust = { 0.33, 0.28, 0.22 }, print = 0.55, smear = 0.50, haze = 0.25 },
	gravel = { soft = true, dark = { 0.22, 0.20, 0.175 }, light = { 0.66, 0.63, 0.57 }, dust = { 0.52, 0.49, 0.44 }, print = 0.30, smear = 0.40, haze = 1 },
	firm   = { firm = true, dark = { 0.16, 0.15, 0.135 }, light = { 0.6, 0.58, 0.54 }, dust = { 0.48, 0.46, 0.43 }, print = 0.10, smear = 0, haze = 0.5 },
	wet    = { wet = true, dark = { 0.12, 0.11, 0.10 }, light = { 0.4, 0.4, 0.4 }, dust = { 0.5, 0.5, 0.5 }, print = 0, smear = 0, haze = 0 },
}
local WHAT = {
	sand = "sand beach dune",
	earth = "dirt soil earth clay leaves mulch peat silt woodchips straw hay",
	grass = "grass lawn turf moss reeds sawgrass undergrowth",
	mud = "mud marsh swamp",
	gravel = "gravel shells pebbles shingle rubble",
	hard = "concrete asphalt tarmac cement stone rock limestone coral brick bricks cobblestone cobbles paving pavement paver pavers sidewalk tile tiles marble ceramic",
	firm = "wood boardwalk deck plank planks metal steel grate roof plastic rubber carpet linoleum glass",
}
local HOW = "compact loose wet dry deep wet_deep dry_deep soft hard dead long short mown small large slabs slab painted pothole dusty dirty cracked worn rough smooth solid mossy underwater track tile tiles 01 02"
local names, todo = {}, {}
for kind, list in pairs(WHAT) do for w in string.gmatch(list, "%S+") do todo[#todo + 1] = { kind, w } end end
names[0x1DEA481B] = "grass the_lawn_on_the_film_of_26.12"
local function learn()
	local x = table.remove(todo)
	for _, pre in ipairs({ "terrain_", "road_", "" }) do
		names[J(pre .. x[2])] = x[1] .. " " .. pre .. x[2]
		for h in string.gmatch(HOW, "%S+") do names[J(pre .. x[2] .. "_" .. h)] = x[1] .. " " .. pre .. x[2] .. "_" .. h end
	end
end
local X = { live = {}, marks = {}, look = 0, told = 0, lines = 0, seen = {}, n = 0 }
local M = { KINDS = KINDS }
local out = { buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16) }
local function material(p, n, flags)
	local a, b = along(p, n, 0.5), along(p, n, -0.5)
	local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", a[1], a[2], a[3], b[1], b[2], b[3], flags, E.me(), 4)
	if not id then return 0, false end
	for i = 1, 5 do buffer.fill(out[i], 0, 0) end
	call("SHAPETEST::GET_SHAPE_TEST_RESULT_INCLUDING_MATERIAL", "i32,buf,buf,buf,buf,buf->i32", id, out[1], out[2], out[3], out[4], out[5])
	local e = nil
	if flags ~= 1 then local _, _, _, x = ray(a, b, flags); e = x end
	return buffer.readu32(out[4], 0), e ~= nil and (call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) == true or call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", e) == true)
end
M.named = function(p, n)
	if #todo > 0 then return nil end
	local s = names[(material(p, n, 1))]
	return s and string.match(s, "^%a+")
end
M.pane = function(p, n)
	local h = material(p, n, 1)
	local s = names[h]
	return s ~= nil and (string.find(s, "glass") or string.find(s, "window")) ~= nil, s or string.format("0x%08X", h or 0)
end
local function water(x, y, z)
	buffer.fill(out[1], 0, 0)
	if call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, z, out[1]) ~= true then return nil end
	return buffer.readf32(out[1], 0)
end
local function guess(p, n)
	if (call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", E.me()) or 0) ~= 0 then return "firm", "inside a house" end
	if call("PATH::IS_POINT_ON_ROAD", "v3->b", p[1], p[2], p[3]) == true then return "hard", "on a road" end
	if n[3] < 0.7 then return "hard", "too steep for anything loose" end
	local wet = 0
	for i = 0, 15 do
		local w, r = i * PI / 8, i % 2 == 0 and 25 or 45
		local x, y = p[1] + math.cos(w) * r, p[2] + math.sin(w) * r
		local z = water(x, y, p[3])
		if z and p[3] - z > -0.3 and p[3] - z < 3.5 and not ray({ x, y, z + 40 }, { x, y, z + 0.1 }, 1) then wet = wet + 1 end
	end
	if wet >= 4 then return "sand", "low and by the sea, " .. wet .. " of 16 are water" end
	return "unsure", "nothing to go by"
end
M.ground = function(p, n, flags)
	flags = flags or 1
	local t, o = now(), X.last
	if o and o.flags == flags and t - o.t < 1 and len(minus(o.p, p)) < 1 and dot(o.n, n) > 0.9 then return o.g end
	local z = n[3] > 0.6 and water(p[1], p[2], p[3])
	local kind, why, h, thing = nil, nil, 0, false
	if z and z > p[3] + 0.04 then kind, why = "wet", "under water"
	else
		while #todo > 0 do learn() end
		h, thing = material(p, n, flags)
		if thing or h == 0 then kind, why = "firm", "not the map"
		elseif names[h] then kind, why = string.match(names[h], "^%a+"), string.match(names[h], "%S+$")
		else kind, why = guess(p, n) end
	end
	if h ~= 0 and not thing and not X.seen[h] and X.lines < 12 then
		X.seen[h], X.lines = true, X.lines + 1
		log(string.format("ground 0x%08X is %s: %s%s", h, kind, names[h] and "it is called " or "a guess, ", why))
	end
	X.last = { p = p, n = n, t = t, flags = flags, g = KINDS[kind], why = why }
	return KINDS[kind]
end
M.called = function() return X.last and X.last.why or "" end
local function sunNow()
	local h, m = call("CLOCK::GET_CLOCK_HOURS", "->i32"), call("CLOCK::GET_CLOCK_MINUTES", "->i32")
	local a, b = call("CLOCK::_GET_SUNRISE_TIME", "->f32") or 0, call("CLOCK::_GET_SUNSET_TIME", "->f32") or 0
	if a < 3 or a > 9 or b < 16 or b > 23 then a, b = 6.5, 19.5 end
	local u = ((h or 12) + (m or 0) / 60 - a) / (b - a)
	if not h or u < 0 or u > 1 then return { -0.5, -0.6, 0.6 } end
	return { math.cos(PI * u), -0.4, 0.15 + math.sin(PI * u) }
end

local function dice(seed)
	local x = (math.floor(seed) * 7919 + 17) % 2147483647
	local function r() x = x * 16807 % 2147483647; return x / 2147483647 end
	r()
	r()
	return r
end
local function sheet()
	local list = {}
	return list, function(x, y, dx, dy, wide, long, a, tone)
		if #list < K.most and a > 0.015 then
			list[#list + 1] = { x = x, y = y, dx = dx, dy = dy, w = wide * K.across, h = long * K.over, a = math.min(a, 1), tone = tone, far = math.sqrt(x * x + y * y) }
		end
	end
end
local function pencil(put, size, sun)
	local step = K.step * math.max(1, size / 1.3)
	local function piece(x0, y0, x1, y1, w0, w1, a0, a1)
		local dx, dy = x1 - x0, y1 - y0
		local l = math.sqrt(dx * dx + dy * dy)
		if l < 0.012 then return end
		dx, dy = dx / l, dy / l
		local n = math.ceil(l / step)
		for i = 1, n do
			local u = (i - 0.5) / n
			put(x0 + dx * l * u, y0 + dy * l * u, dx, dy, w0 + (w1 - w0) * u, l / n, a0 + (a1 - a0) * u, "dark")
		end
		local wide, nx, ny = (w0 + w1) / 2, -dy, dx
		local k = nx * sun[1] + ny * sun[2]
		if k > 0 then nx, ny = -nx, -ny end
		k = math.abs(k)
		if wide > 0.013 and k > 0.3 then
			put((x0 + x1) / 2 + nx * wide * 0.85, (y0 + y1) / 2 + ny * wide * 0.85, dx, dy, wide * 0.6, l * 0.9, K.edge * k * (a0 + a1) / 2, "light")
		end
	end
	local function crack(r, x, y, turn, reach, wide, a, sides)
		local dots, gone, w0 = { { x, y } }, 0, wide
		for _ = 1, 40 do
			if gone >= reach - 0.03 then break end
			local l, bend, jit, fork, side = 0.15 + 0.25 * r(), (r() - 0.5) * 1.35, 0.78 + 0.44 * r(), r(), r()
			l = math.min(l, reach - gone)
			turn = turn + (side - 0.5) * 0.3
			local x1, y1 = x + math.cos(turn + bend) * l, y + math.sin(turn + bend) * l
			local u0, u1 = gone / reach, (gone + l) / reach
			local w1 = math.max(K.tip, wide * math.max(0, 1 - u1) ^ 0.8 * jit)
			piece(x, y, x1, y1, w0, w1, a * (1 - K.thin * u0), a * (1 - K.thin * u1))
			if sides and fork < 0.4 and u1 > 0.25 and u1 < 0.8 then sides[#sides + 1] = { x1, y1, turn + (side < 0.5 and -1 or 1) * (0.6 + 0.5 * bend * bend), (reach - gone) * (0.25 + 0.3 * side), w1 * 0.7, a * (1 - K.thin * u1) } end
			x, y, w0, gone = x1, y1, w1, gone + l
			dots[#dots + 1] = { x, y }
		end
		return dots
	end
	return piece, crack
end
local function blots(put, r, count, spread, wide, a, tone)
	for i = 1, count do
		local w, far = i * 2 * PI / count + r() * 1.2, spread * (0.3 + 0.7 * r())
		local t = r() * PI
		put(math.cos(w) * far, math.sin(w) * far, math.cos(t), math.sin(t), wide * (0.6 + 0.5 * r()), wide * (0.5 + 0.4 * r()), a * (0.7 + 0.6 * r()), tone)
	end
end
local function web(seed, size, few, sun)
	local list, put = sheet()
	local piece, crack = pencil(put, size, sun)
	local r = dice(seed)
	local first, n, second = r() * 2 * PI, (few and 4 or 5) + math.floor(r() * (few and 1.99 or 2.99)), 3 + math.floor(r() * 1.99)
	local arms, sides = {}, {}
	if not few then blots(put, dice(seed + 5), 5, 0.42 * size, 0.42 * size, K.scuff, "dust") end
	for i = 1, n do
		local q = dice(seed + 100 * i)
		local w = first + (i + (q() - 0.5) * 0.6) * 2 * PI / n
		local share = i == 1 and 1 or i == second and 0.6 + 0.2 * q() or 0.2 + 0.26 * q()
		local from, off = (0.05 + 0.13 * q()) * size, w + (q() - 0.5) * 1.3
		local reach = K.long * size * share * (few and 0.6 or 1)
		local side = share > 0.4 and {} or nil
		arms[i] = { w = w, dots = crack(q, math.cos(off) * from, math.sin(off) * from, w, reach, (K.wide0 + (K.wide1 - K.wide0) * share) * (few and 0.75 or 1), K.dark, side) }
		for k, s in ipairs(side or {}) do
			if k <= (few and 1 or i == 1 and 3 or 1) then sides[#sides + 1] = s; s.seed = seed + 100 * i + 10 * k end
		end
	end
	for _, s in ipairs(sides) do crack(dice(s.seed), s[1], s[2], s[3], s[4], s[5], s[6], nil) end
	local function at(i, far)
		for _, d in ipairs(arms[i].dots) do
			if d[1] * d[1] + d[2] * d[2] >= far * far then return math.atan2(d[2], d[1]) end
		end
		return arms[i].w
	end
	local gaps = { math.floor(r() * n) + 1, r() < 0.5 and 1 or n, second, second - 1 }
	for k, far in ipairs(few and { 0.30 } or { 0.30, 0.52, 0.80, 0.44 }) do
		far = far * size * (0.9 + 0.2 * r())
		local i = gaps[k]
		local a, b, part = at(i, far), at(i % n + 1, far), 0.6 + 0.4 * r()
		local wide = (b - a) % (2 * PI)
		if wide < 2.6 then
			local count = math.max(2, math.ceil(wide * part * far / 0.24))
			local x, y, w0 = math.cos(a) * far, math.sin(a) * far, 0.021
			for c = 1, count do
				local w, f, w1 = a + wide * part * c / count, far * (0.93 + 0.14 * r()), 0.021 - 0.011 * c / count
				local x1, y1 = math.cos(w) * f, math.sin(w) * f
				piece(x, y, x1, y1, w0, w1, K.dark * 0.8, K.dark * (0.8 - 0.35 * c / count))
				x, y, w0 = x1, y1, w1
			end
		end
	end
	if not few then
		local q = dice(seed + 7)
		for i = 1, 7 do
			local w, far, t, l = i * 0.9 + q(), (0.06 + 0.2 * q()) * size, q() * PI, 0.07 + 0.09 * q()
			local x, y = math.cos(w) * far, math.sin(w) * far
			piece(x, y, x + math.cos(t) * l, y + math.sin(t) * l, 0.013, 0.008, 0.6, 0.4)
		end
	end
	return list
end
local function bowl(seed, size, small, sun)
	local list, put = sheet()
	local r = dice(seed)
	local R = K.bowl0 + K.bowl1 * size
	local k = small and 0.6 or 1
	local face = math.atan2(sun[2], sun[1])
	blots(put, r, 3, 0.3 * R, 0.9 * R, 0.10 * k, "dark")
	local s2, s3 = r() * 6, r() * 6
	local n = small and 9 or 13
	for i = 1, n do
		local w = (i + (r() - 0.5) * 0.5) * 2 * PI / n
		local to, far = math.cos(w - face), R * (0.96 + 0.11 * math.sin(2 * w + s2) + 0.07 * math.sin(3 * w + s3) + 0.10 * (r() - 0.5))
		local x, y, dx, dy, l = math.cos(w), math.sin(w), -math.sin(w), math.cos(w), 2 * PI * R / n
		put(x * far * 0.9, y * far * 0.9, dx, dy, R * 0.34, l * 1.1, (0.05 + K.shade * math.max(0, to)) * k, "dark")
		if to < 0.15 then put(x * far * 0.96, y * far * 0.96, dx, dy, R * 0.17, l * 0.9, (0.04 + K.rim * math.max(0, -to)) * k, "light")
		else put(x * far * 1.2, y * far * 1.2, dx, dy, R * 0.13, l * 0.8, K.rim * 0.7 * to * (0.5 + 0.6 * r()) * k, "light") end
		if to < -0.2 then put(x * far * 1.26, y * far * 1.26, dx, dy, R * 0.14, l * 0.8, -K.shade * 0.6 * to * (0.5 + 0.6 * r()) * k, "dark") end
	end
	local rays = small and 4 or 8 + math.floor(r() * 6.99)
	for i = 1, rays do
		local w, l = (i + (r() - 0.5) * 0.9) * 2 * PI / rays, (0.16 + 0.95 * r() ^ 2) * size * (small and 0.5 or 1)
		local a, wide, bend, tone = K.throw * (0.4 + 0.6 * r()) * k, 0.05 + 0.07 * r(), (r() - 0.5) * 0.5, r() < 0.55 and "light" or "dark"
		local from = R * (1.12 + 0.15 * r())
		local x, y = math.cos(w) * from, math.sin(w) * from
		for c = 0, 1 do
			local t, part = w + bend * c, c == 0 and 0.42 * l or 0.58 * l
			local dx, dy = math.cos(t), math.sin(t)
			put(x + dx * part * 0.5, y + dy * part * 0.5, dx, dy, wide * (c == 0 and 1 or 0.5), part * 0.8, a * (c == 0 and 1 or 0.6), tone)
			x, y = x + dx * part, y + dy * part
		end
	end
	for _ = 1, small and 5 or 15 do
		local w, far, s = r() * 2 * PI, R * (1.15 + 1.5 * r() ^ 1.5), 0.022 + 0.035 * r() ^ 2
		local x, y = math.cos(w) * far, math.sin(w) * far
		put(x - sun[1] * s * 0.75, y - sun[2] * s * 0.75, sun[1], sun[2], s, s * 1.15, 0.32 * k, "dark")
		put(x, y, sun[1], sun[2], s, s * 0.8, 0.5 * k, "light")
	end
	return list
end
local function faint(seed, size, small)
	local list, put = sheet()
	local r = dice(seed)
	blots(put, r, 4, 0.34 * size, 0.42 * size, K.scuff * (small and 1.4 or 0.8), "dust")
	blots(put, r, 3, 0.2 * size, 0.36 * size, 0.09, "dark")
	return list
end

local function put(p, up, dir, w, h, secs, a, rgb)
	local id = Fx.mark(Fx.SMUDGE, p, up, dir, w, h, secs + 1, a, rgb)
	if not id then return nil end
	local o = { id = id, die = now() + secs }
	X.live[#X.live + 1] = o
	return o
end
local function sunOn(up)
	local a, b = Fx.plane(up)
	local s = sunNow()
	local x, y = dot(s, a), dot(s, b)
	local l = math.sqrt(x * x + y * y)
	if l < 0.05 then return a, b, { 0.6, 0.8 } end
	return a, b, { x / l, y / l }
end
local function lay(what, c, up, size, g, draw, flag)
	local old = nil
	for i = #X.marks, 1, -1 do
		local m = X.marks[i]
		if not old and m.what == what and dot(m.up, up) > 0.9 and len(minus(m.c, c)) < 0.45 + 0.35 * size then old = m; table.remove(X.marks, i) end
	end
	if old then
		c, up, size = old.c, old.up, math.max(size, math.min(old.size * (what == "scuff" and 1 or 1.05), 2.4))
		for _, o in ipairs(old.old and old.old.made or {}) do old.made[#old.made + 1] = o end
	end
	local a, b, sun = sunOn(up)
	X.n = X.n + 1
	local m = { what = what, c = c, up = up, size = size, g = g, a = a, b = b, t0 = now(), i = 1, made = {}, old = old,
		seed = old and old.seed or X.n * 37 + math.floor(math.random() * 90000), sun = old and old.sun or sun }
	m.list = draw(m.seed, size, flag, m.sun)
	table.sort(m.list, function(x, y) return x.far < y.far end)
	m.light = what == "scuff" or what == "faint"
	X.marks[#X.marks + 1] = m
	local count, first = 0, nil
	for i, o in ipairs(X.marks) do if o.light == m.light then count, first = count + 1, first or i end end
	if count > (m.light and 3 or 5) then
		local o, t = table.remove(X.marks, first), now()
		for _, s in ipairs(o.made) do s.die = math.min(s.die, t + K.fade * math.random()) end
		for _, s in ipairs(o.old and o.old.made or {}) do s.die = t end
		if not o.light then
			for _, s in ipairs(slabs) do if s.mark and len(minus(s.mark.c, o.c)) < 1 then s.mark.life = math.min(s.mark.life, math.max(t - s.t0, 0.6)) end end
		end
	end
end
M.crack = function(c, up, size, few)
	if not CFG.crater then return end
	local wall = up[3] < 0.6
	local g = wall and KINDS.hard or M.ground(c, up, few and 1 or E.SOLID)
	if g.wet or g.firm then return end
	if g.soft then lay("bowl", c, up, size * (few and 0.8 or 1), g, bowl, false)
	elseif g.hard then lay(few and "few" or "web", c, up, size, g, web, few or wall)
	else lay("faint", c, up, size, g, faint, false) end
end
M.scuff = function(c, up, k)
	local g = M.ground(c, up, E.SOLID)
	if g.wet or g.firm or not CFG.crater then return end
	if g.soft then lay("scuff", c, up, 0.15 + 0.55 * k, g, bowl, true) else lay("scuff", c, up, 0.5 + 0.5 * k, g, faint, true) end
end
M.smear = function(p, up, dir, w, h, secs, a, tone)
	local g = up[3] < 0.6 and KINDS.hard or M.ground(p, up, E.SOLID)
	if g.smear > 0 then put(p, up, dir, w, h, secs, a * g.smear / 0.5, g[tone or "dark"]) end
end
M.put = put
M.dust = function(p, size, a, where)
	if not E.Near.lets(p, size) then return end
	local g = where
	if type(where) == "string" then g = KINDS[where] or KINDS.unsure
	elseif where == nil or where[1] then g = M.ground(where or p, { 0, 0, 1 }) end
	if g.haze <= 0 then return end
	local pack = J("ent_core")
	if call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", pack) ~= true then call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", pack); return end
	Fx.took()
	call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", pack)
	call("GRAPHICS::SET_PARTICLE_FX_NON_LOOPED_COLOUR", "f32,f32,f32->", g.dust[1], g.dust[2], g.dust[3])
	call("GRAPHICS::SET_PARTICLE_FX_NON_LOOPED_ALPHA", "f32->", a * g.haze)
	call("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", J("ent_col_dust_gen"), p[1], p[2], p[3], 0, 0, 0, size * CFG.dust_size, false, false, false, true, 0)
end
M.ring = function(c, g, reach, k)
	local turn = math.random() * 6
	for i = 0, 2 do
		Fx.after(0.05 * i, function()
			for j = 1, 7 + 2 * i do
				local w, r = turn + i * 0.4 + j * 2 * PI / (7 + 2 * i), reach * (0.4 + 0.3 * i) * (0.9 + 0.2 * math.random())
				M.dust({ c[1] + math.cos(w) * r, c[2] + math.sin(w) * r, c[3] + 0.06 }, (0.6 + 0.3 * i) * (0.6 + 0.4 * k), (0.6 - 0.14 * i) * (0.5 + 0.5 * k), g)
			end
		end)
	end
end

local LIMBS = {
	{ "SKEL_L_Foot", 0.20, 0.095, 0.13, "SKEL_L_Toe0" }, { "SKEL_R_Foot", 0.20, 0.095, 0.13, "SKEL_R_Toe0" },
	{ "SKEL_L_Calf", 0.17, 0.13, 0.15 }, { "SKEL_R_Calf", 0.17, 0.13, 0.15 }, { "SKEL_L_Hand", 0.17, 0.10, 0.11 }, { "SKEL_R_Hand", 0.17, 0.10, 0.11 },
}
M.prints = function(g, k, hard)
	if g.print <= 0 or not CFG.crater then return end
	X.steps = { g = g, k = k, stop = now() + (hard and 1.1 or 0.6), n = hard and 6 or 2, was = {}, done = {} }
end
local function stamp(o, i, p, q, up)
	local l, g = LIMBS[i], o.g
	local f, toe = L.f, l[5] and L.bone(l[5])
	if toe and (len(minus(toe, p)) < 0.05 or len(minus(toe, p)) > 0.3) then toe = nil end
	if toe then f = minus(toe, p) end
	local reach = toe and len(along(f, up, -dot(f, up))) or 0.12
	f = unit(along(f, up, -dot(f, up)), { 0, 1, 0 })
	local a, b, sun = sunOn(up)
	local away = along(scale(a, -sun[1]), b, -sun[2])
	local dense, secs, c = g.print * (0.6 + 0.4 * o.k), 26 + 6 * math.random(), l[5] and along(q, f, 0.12) or q
	local tip = l[5] and p[3] - q[3] > 0.13
	if tip then c = along(q, f, reach) end
	put(c, up, f, l[3] * K.across, (tip and 0.09 or l[4]) * K.over, secs, dense, g.dark)
	if l[5] and not tip then put(along(q, f, -0.02), up, f, l[3] * 0.8 * K.across, 0.08 * K.over, secs, dense, g.dark) end
	if g.soft then put(along(l[5] and not tip and along(q, f, 0.05) or c, away, l[3] * 0.75), up, f, 0.035 * K.across, (tip and 0.08 or l[5] and 0.2 or l[4]) * K.over, secs, dense * 0.7, g.light) end
end
local function stepsTick(t)
	local o = X.steps
	if not o then return end
	if t > o.stop then X.steps = nil; return end
	local dt = t - (o.t or t)
	o.t = t
	for i = 1, o.n do
		local p = not o.done[i] and L.bone(LIMBS[i][1])
		if p then
			local was = o.was[i]
			o.was[i] = p
			if was and dt > 0.001 and len(minus(p, was)) < 0.8 * dt then
				local q, up = ray({ p[1], p[2], p[3] + 0.25 }, { p[1], p[2], p[3] - 0.35 }, E.SOLID)
				if q and up[3] > 0.6 and p[3] - q[3] < LIMBS[i][2] then o.done[i] = true; stamp(o, i, p, q, up) end
			end
		end
	end
end

M.crater = function(c, size)
	if not CFG.crater then return end
	local q0, up0 = ray({ c[1], c[2], c[3] + 0.6 }, { c[1], c[2], c[3] - 0.6 }, 1)
	if not q0 or up0[3] < 0.6 or math.abs(q0[3] - c[3]) > 0.3 or not M.ground(q0, up0).hard then return end
	local near, free, far_ = {}, {}, {}
	for i, s in ipairs(slabs) do
		if i <= 10 and s.phase == "ready" and exists(s.e) then
			if not s.used then free[#free + 1] = s
			elseif s.mark then
				if len(minus(s.mark.at, c)) < 2.2 then near[#near + 1] = s else far_[#far_ + 1] = s end
			end
		end
	end
	for _, set in ipairs({ free, far_ }) do for _, s in ipairs(set) do near[#near + 1] = s end end
	local count, turn = math.floor(clamp(2.6 + 3 * size, 4, 8)), math.random() * 6
	for i = 1, math.min(count, #near) do
		local s = near[i]
		local w, far = turn + (i + 0.6 * (math.random() - 0.5)) * 2 * PI / count, 0.32 + (0.16 + 0.34 * math.random()) * size
		local dir = { math.cos(w), math.sin(w), 0 }
		local p = along(q0, dir, far)
		local q, up = ray({ p[1], p[2], p[3] + 0.6 }, { p[1], p[2], p[3] - 0.6 }, 1)
		if q and up[3] > 0.75 and math.abs(q[3] - q0[3]) < 0.3 then
			Tk.middle(s)
			local tilt = 0.18 + 0.4 * math.random()
			local b = Tk.axes(unit(along(scale(up, math.cos(tilt)), dir, -math.sin(tilt))), math.random() * 6)
			local tall = 0
			for k = 1, 3 do tall = tall + math.abs(dot(b[k], up)) * s.half[k] end
			s.used, s.t0, s.heave = true, now() + far / 26, nil
			s.mark = { at = q, c = c, n = up, mid = Tk.of(b, s.mid), tall = tall * 0.92, out = 0.03 + 0.09 * math.random(), life = CFG.crater_time - 4 * math.random() }
			local x, y, z = angles(b[1], b[2], b[3])
			setRotation(s.e, x, y, z)
			setCoords(s.e, minus(along(q, up, -0.05 - s.mark.tall), s.mark.mid))
			show(s, true)
		end
	end
end
local function platesTick(t)
	for _, s in ipairs(slabs) do
		local o = s.mark
		if o then
			local age = t - s.t0
			if not s.used or s.phase ~= "ready" then s.mark = nil
			elseif age > o.life + 2.5 then s.mark = nil; E.parkSlot(s)
			elseif age >= 0 and (age < 0.6 or age > o.life) then
				local k = (age < 0.5 and 1 - math.exp(-age * 30) * math.cos(age * 26) or 1) * (1 - smooth((age - o.life) / 2.5))
				setCoords(s.e, minus(along(o.at, o.n, (o.out + 0.05) * k - 0.05 - o.tall), o.mid))
			end
		end
	end
end

M.tick = function(t)
	if #todo > 0 then learn() end
	local left = 32
	for _, m in ipairs(X.marks) do
		while m.list and left > 0 do
			local s = m.list[m.i]
			if not s then
				X.told = X.told + 1
				if X.told <= 12 then log(string.format("mark on the ground: %s of the size %.1f, %d strokes lie there, %d were refused", m.what, m.size, #m.made, m.lost or 0)) end
				if m.old then for _, o in ipairs(m.old.made) do o.die = t end end
				m.list, m.old = nil, nil
			elseif s.far > (t - m.t0) * 26 + 0.3 then break
			else
				m.i, left = m.i + 1, left - 1
				local p, ok = along(along(m.c, m.a, s.x), m.b, s.y), true
				if s.far > 0.5 and m.up[3] > 0.6 then
					local q = ray({ p[1], p[2], p[3] + 0.6 }, { p[1], p[2], p[3] - 0.6 }, 1)
					ok = q ~= nil and math.abs(q[3] - p[3]) < 0.4
					if ok then p = q end
				end
				local two, dir = s.w > 0.2 and s.a > 0.1, along(scale(m.a, s.dx), m.b, s.dy)
				for i = 1, two and 2 or 1 do
					local secs = CFG.crater_time * (1 - 0.45 * clamp(s.far / (K.long * m.size), 0, 1)) - (two and (6 * i - 6 + 5 * math.random()) or math.random())
					if m.what == "scuff" then secs = secs * 0.5 end
					secs = math.max(secs, 1)
					local o = ok and put(p, m.up, dir, s.w, s.h, secs, two and 1 - math.sqrt(1 - s.a) or s.a, m.g[s.tone])
					if o then m.made[#m.made + 1] = o elseif ok then m.lost = (m.lost or 0) + 1 end
				end
				if two then left = left - 1 end
			end
		end
	end
	for i = #X.marks, 1, -1 do if not X.marks[i].list and t - X.marks[i].t0 > CFG.crater_time * 1.05 then table.remove(X.marks, i) end end
	for _ = 1, math.min(#X.live, 90) do
		X.look = X.look + 1
		if X.look > #X.live then X.look = 1 end
		local o = X.live[X.look]
		if t >= o.die then
			call("GRAPHICS::REMOVE_DECAL", "i32->", o.id)
			X.live[X.look] = X.live[#X.live]
			table.remove(X.live)
			if #X.live == 0 then break end
		end
	end
	stepsTick(t)
	platesTick(t)
end
M.off = function()
	for _, o in ipairs(X.live) do call("GRAPHICS::REMOVE_DECAL", "i32->", o.id) end
	for _, s in ipairs(slabs) do s.mark = nil end
	X.live, X.marks, X.steps, X.last, X.look = {}, {}, nil, nil, 0
end
return M
end

end)()
local bundled_surge = (function()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
	local CFG, Fx = E.CFG, E.Fx
	local now, note, clamp, along, ray, dust, ring = E.now, E.note, E.clamp, E.along, E.ray, E.dust, E.ring
	local PI, BEND, SLOTS = math.pi, 1.7, 16
	local X = { list = {}, told = {} }
	X.clock = function(reach, clap)
		return { t0 = now(), T = clap and 0.03 + reach / CFG.clap_speed or 0.12 + reach / CFG.surge_speed, bend = clap and 1.15 or BEND, near = 0.8, reach = math.max(reach, 1.5) }
	end
	X.at = function(o, t) return o.near + (o.reach - o.near) * (1 - (1 - clamp((t - o.t0) / o.T, 0, 1)) ^ o.bend) end
	X.due = function(o, d) return o.T * (1 - (1 - clamp((d - o.near) / (o.reach - o.near), 0, 1)) ^ (1 / o.bend)) end
	local function slot(a) return math.floor((a % (2 * PI)) / (2 * PI / SLOTS)) end
	local CRUSHED = { hard = true, dust = { 0.16, 0.145, 0.13 }, haze = 1 }
	local function puff(o, p, size, a)
		if o.stone then Fx.marks.dust(p, size * 1.15, a, CRUSHED); return end
		if o.g.wet then dust(p, size, 1, a) else Fx.marks.dust(p, size, a, o.g) end end
	local function rider(o, kind, a, size, secs, k)
		local s = Fx.source(kind, { o.c[1], o.c[2], o.c[3] + 0.15 }, size, secs, a - PI / 2)
		if X.told[kind] == nil then X.told[kind] = true; note("the wave asks for " .. kind .. ": " .. (s and "it runs" or "not there")) end
		if not s then return end
		s.turn = a - PI / 2
		s.path = function(t)
			local r = X.at(o, t) * k
			if o.shut[slot(a)] then r = math.min(r, o.shut[slot(a)]) end
			return { o.c[1] + math.cos(a) * r, o.c[2] + math.sin(a) * r, (o.z[slot(a)] or o.c[3]) + 0.2 }
		end
	end
	X.go = function(o)
		local c = X.clock(o.reach, o.clap)
		for n, x in pairs(c) do o[n] = x end
		o.stone = not o.dir and not o.clap and (o.g.hard or o.g.firm) or nil
		o.z, o.shut, o.met, o.next, o.turn = {}, {}, {}, 1.3, math.random() * PI
		o.mid, o.half = o.dir and math.atan2(o.dir[2], o.dir[1]) or 0, o.dir and 0.62 or PI
		if #X.list >= 3 then table.remove(X.list, 1) end
		X.list[#X.list + 1] = o
		if not o.g.wet and not o.dir then
			for i = 1, 5 do puff(o, { o.c[1] + 0.8 * math.cos(1.257 * i), o.c[2] + 0.8 * math.sin(1.257 * i), o.c[3] + 0.3 }, 1.5 + 1.1 * o.k, 0.5) end
		end
		local n = o.dir and 7 or 14
		for i = 1, n do
			local a = o.mid + o.half * (2 * (i - 0.5) / n - 1) + (math.random() - 0.5) * 0.2
			if not o.g.wet and (o.dir or not (o.g.hard or o.g.firm)) then rider(o, o.dir and "ent_amb_dust" or "wheel_disp_dirt_dry", a, (1.1 + 1.5 * o.k) * (0.8 + 0.4 * math.random()), o.T * 1.2, 0.9 + 0.1 * math.random()) end
			if o.g.wet and i % 2 == 0 then rider(o, "exp_grd_fire_hydrant_jet_mist", a, 0.6 + 0.8 * o.k, o.T, 0.95)
			elseif i % 4 == 1 and o.g.burns then rider(o, "ent_amb_wind_grass", a, 1, o.T + 0.9, 1)
			elseif i % 4 == 3 and o.g.litter then rider(o, "ent_amb_wind_leaves", a, 1, o.T + 0.9, 0.9) end
		end
		return o
	end
	local function band(o, r)
		local far = r / o.reach
		local size = (1 + 0.065 * r) * (0.75 + 0.45 * o.k)
		local n = math.floor(clamp(2 * o.half * r / (1.1 * size), 5, o.dir and 16 or 40))
		local alpha, asked = (o.stone and 1.35 or 1) * CFG.surge_dust * (1 - 0.6 * far) * (o.stone and 1 or 0.7 + 0.3 * o.k), {}
		o.turn = o.turn + 0.5
		for i = 1, n do
			local a = o.mid + o.half * (2 * ((i + (o.dir and -0.5 or o.turn)) % n) / n - 1)
			local s, q = slot(a), r + (math.random() - 0.5) * 0.7 * size
			local x, y = o.c[1] + math.cos(a) * q, o.c[2] + math.sin(a) * q
			if not asked[s] and not o.shut[s] then
				asked[s] = true
				local z = o.z[s] or o.c[3]
				local _, n_, wall = ray({ o.c[1], o.c[2], o.c[3] + 1 }, { x, y, z + 1.2 }, 1)
				if wall and n_[3] < 0.5 then
					o.met[s] = (o.met[s] or 0) + 1
					if o.met[s] > 1 then o.shut[s] = math.max(wall - 0.3, 0.5) end
				else o.met[s] = nil end
				if not o.g.wet then
					local f = ray({ x, y, z + 1.3 + 0.5 * size }, { x, y, z - 1.6 - 0.6 * size }, E.SOLID)
					o.z[s] = f and f[3] or nil
				else o.z[s] = z end
				if not o.shut[s] and not o.z[s] then o.shut[s] = r end
			end
			if not o.shut[s] then
				local z = o.z[s] or o.c[3]
				puff(o, { x, y, z + 0.12 }, size, alpha)
				if o.stone and i % math.max(math.floor(n / 6), 1) == 0 then Fx.puff("ent_dst_concrete", { x, y, z + 0.15 }, 0.7 + 0.6 * o.k, 0.9) end
				if i % 2 == 0 or o.stone and Fx.near.ease > 0.8 then puff(o, { x, y, z + 0.55 * size }, size * 0.85, alpha * 0.55) end
			end
		end
		o.next = r + 1.2 * size
	end
	local function hang(o)
		for i = 1, o.dir and 5 or 9 do
			local a, r = o.mid + o.half * (2 * math.random() - 1), o.reach * (0.4 + 0.55 * math.random())
			if not o.shut[slot(a)] then
				Fx.after(0.12 * i, function() if Fx.near.spare() then puff(o, { o.c[1] + math.cos(a) * r, o.c[2] + math.sin(a) * r, (o.z[slot(a)] or o.c[3]) + 0.5 }, 1.9 + 1.1 * o.k, 0.3) end end)
			end
		end
	end
	X.tick = function(t)
		for i = #X.list, 1, -1 do
			local o = X.list[i]
			local r, rows = X.at(o, t), 0
			while o.next <= r and rows < (o.clap and o.dir and 4 or 2) do band(o, o.next); rows = rows + 1 end
			if t - o.t0 >= o.T and o.next > r then hang(o); table.remove(X.list, i) end
		end
	end
	X.cone = function(o, from, dir, k)
		local d = 1.5
		while d < math.min(o.reach, 46) do
			local far, at = d / o.reach, along(from, dir, d)
			local wide = 0.3 + 0.42 * d
			Fx.after(X.due(o, d), function() ring(at, dir, wide, 0.5 + 0.1 * d, math.floor(clamp(2 * PI * wide / (0.7 + 0.1 * d), 8, 20)), (0.3 + 0.26 * k) * (1 - 0.6 * far)) end)
			d = d * 1.32 + 0.9
		end
	end
	X.off = function() X.list = {} end
	return X
end

end)()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local Fx, dot, call, unit, cross, ray, SOLID, L, J, now, log, len = E.Fx, E.dot, E.call, E.unit, E.cross, E.ray, E.SOLID, E.L, E.J, E.now, E.log, E.len
local scale, along, minus, clamp, smooth, angles, exists, setCoords = E.scale, E.along, E.minus, E.clamp, E.smooth, E.angles, E.exists, E.setCoords
local setRotation, show, parkSlot, slabs, Tk, CFG, me, Near, Voice = E.setRotation, E.show, E.parkSlot, E.slabs, E.Tk, E.CFG, E.me, E.Near, E.Voice
local note, dust, ring, PI, drift, bits, crumbs, plus, Guard = E.note, E.dust, E.ring, E.PI, E.drift, E.bits, E.crumbs, E.plus, E.Guard
local invincible, Hit, coords, flat, push, velocity, sound, someone = E.invincible, E.Hit, E.coords, E.flat, E.push, E.velocity, E.sound, E.someone
local Air = E.Air

Fx.SMUDGE = 0x22C8711D
Fx.mark = function(kind, p, up, dir, w, h, secs, alpha, rgb)
	rgb = rgb or { 0, 0, 0 }
	if math.abs(dot(up, dir)) > 0.7 then dir = Fx.plane(up) end
	local id = call("GRAPHICS::ADD_DECAL", "u32,v3,v3,v3,f32,f32,f32,f32,f32,f32,f32,f32,b,b,b,b,b->i32", kind,
		p[1], p[2], p[3], -up[1], -up[2], -up[3], dir[1], dir[2], dir[3], h, w, 1, rgb[1], rgb[2], rgb[3], alpha, secs, false, false, false, false, false)
	return id and id > 0 and id or nil
end
Fx.plane = function(up)
	local a = unit(cross(up, math.abs(up[3]) > 0.7 and { 0, 1, 0 } or { 0, 0, 1 }), { 1, 0, 0 })
	return a, cross(up, a)
end
Fx.under_ = function(p)
	local q, n = ray({ p[1], p[2], p[3] + 1.3 }, { p[1], p[2], p[3] - 1.6 }, SOLID, L.past())
	if q and n and n[3] > 0.4 then return q, unit(n, { 0, 0, 1 }) end
	return p, { 0, 0, 1 }
end
Fx.marks = bundled_marks({
	call = call, J = J, now = now, log = log, dot = dot, len = len, unit = unit, scale = scale, along = along, minus = minus, clamp = clamp, smooth = smooth, angles = angles,
	exists = exists, ray = ray, setCoords = setCoords, setRotation = setRotation, show = show, parkSlot = parkSlot, slabs = slabs, SOLID = SOLID, Fx = Fx, Tk = Tk, L = L, CFG = CFG,
	me = me, Near = Near,
})
Voice.L, Voice.me = L, me
Voice.ground = function(p)
	local q, n = ray({ p[1], p[2], p[3] + 0.4 }, { p[1], p[2], p[3] - 1.6 }, SOLID, L.past())
	if not q or not n or n[3] < 0.5 then return nil end
	local g = Fx.marks.ground(q, n, SOLID)
	if g.firm then local s = Fx.marks.called(); return (string.find(s, "wood") or string.find(s, "deck") or string.find(s, "plank")) and "wood" or "firm" end
	for name, x in pairs(Fx.marks.KINDS) do if x == g then return name end end
end
Fx.surge = bundled_surge({ CFG = CFG, Fx = Fx, now = now, note = note, clamp = clamp, along = along, ray = ray, dust = dust, ring = ring, SOLID = SOLID })
Fx.crack, Fx.crater, Fx.smear = Fx.marks.crack, Fx.marks.crater, Fx.marks.smear
Fx.roll = function(c, n, reach, size, secs, lift)
	local g = Fx.marks.ground(c, { 0, 0, 1 }, SOLID)
	if g.hard or g.firm then
		for j = 1, 3 do
			Fx.after(0.07 * j * secs, function()
				for i = 1, n do
					local a, r = (i + 0.5 * j) * 2 * PI / n + math.random() * 0.3, reach * (0.2 + 0.24 * j) * (0.85 + 0.3 * math.random())
					Fx.marks.dust({ c[1] + math.cos(a) * r, c[2] + math.sin(a) * r, c[3] + 0.12 + (lift or 0) * 0.3 * math.random() }, size * (1.1 + 0.25 * j), 0.62 - 0.14 * j, g)
				end
			end)
		end
		return
	end
	for i = 1, n do
		local a, r, up = i * 2 * PI / n + math.random() * 0.5, reach * (0.55 + 0.6 * math.random()), (lift or 0) * math.random()
		local o = Fx.source("wheel_disp_dirt_dry", { c[1], c[2], c[3] + 0.1 }, size, secs * (0.8 + 0.5 * math.random()))
		if not o then return end
		local t0 = now()
		o.path = function(t)
			local u = 1 - clamp((t - t0) / (secs * 1.6), 0, 1)
			local e = 1 - u * u * u
			return { c[1] + math.cos(a) * r * e, c[2] + math.sin(a) * r * e, c[3] + 0.12 + up * e }
		end
	end
end
Fx.gust = function(speed, secs) Fx.gale = { v = math.min(speed, 16), t = now() + secs, s = secs } end
Fx.breeze = function(s)
	local t = now()
	local v = clamp(3 + 0.12 * s, 3, 13)
	Fx.air_ = { v = v * (1 + 0.35 * drift(t * 1.4, 3)), t = t + 0.3 }
end
Fx.windTick = function(t)
	local v, g, a = 0, Fx.gale, Fx.air_
	if g then if t > g.t then Fx.gale = nil else v = g.v * math.min(1, (g.t - t) / (0.5 * g.s)) end end
	if a then if t > a.t then Fx.air_ = nil else v = math.max(v, a.v) end end
	if v > 0.2 then
		if t > (Fx.windAt or 0) then Fx.windAt, Fx.windy = t + 0.12, true; call("MISC::SET_WIND_SPEED", "f32->", v) end
	elseif Fx.windy then Fx.windy = nil; call("MISC::SET_WIND_SPEED", "f32->", -1) end
end
Fx.bits = function(c, count, out, high, floor, off)
	local free = 0
	for _, s in ipairs(bits) do if s.phase == "ready" and not s.used then free = free + 1 end end
	for i = 1, #crumbs do
		local o = crumbs[i]
		if free >= count or not o then break end
		if o.rest and not o.held and table.find(bits, o.s) then o.t0, free = -99, free + 1; o.s.used = false; o.gone = true end
	end
	for i = #crumbs, 1, -1 do if crumbs[i].gone then table.remove(crumbs, i) end end
	for _, s in ipairs(bits) do
		if count <= 0 then return end
		if s.phase == "ready" and not s.used then
			count = count - 1
			s.used = true
			local a, k = math.random() * 2 * PI, 0.55 + 0.75 * math.random()
			crumbs[#crumbs + 1] = {
				s = s, seed = a, t0 = now(), held = false, floor = (floor or c[3]) + 0.04, bounce = true,
				p = { c[1] + math.cos(a) * 0.5, c[2] + math.sin(a) * 0.5, c[3] + 0.1 },
				v = plus({ math.cos(a) * out * k, math.sin(a) * out * k, high * (0.6 + 0.6 * math.random()) }, scale(off or { 0, 0, 0 }, k)),
				a = { a, a * 2, a * 3 }, w = { math.random() * 16 - 8, math.random() * 16 - 8, math.random() * 10 - 5 },
			}
			setCoords(s.e, crumbs[#crumbs].p)
			show(s, true)
		end
	end
end
Fx.fronts = {}
Fx.front = function(c, reach, power, soft, dir, met, lift)
	Guard.t = math.max(Guard.t, now() + 1.5 + reach / 60)
	if not L.on and (L.safe or not Guard.keepFootForBlast("shockwave")) then
		if not L.safe then invincible(true) end
		L.safe = math.max(L.safe or 0, Guard.t)
	end
	local o = { c = c, reach = reach, power = power, soft = soft, dir = dir, lift = lift, t0 = now(), k = 1, i = 0, n = { car = 0, ped = 0, obj = 0 }, hit = met and { [met] = true } or {}, turn = math.random() * 6 }
	if #Fx.fronts >= 6 then
		local at, least = nil, power + (soft and 0 or 10)
		for i, x in ipairs(Fx.fronts) do local w = x.power + (x.soft and 0 or 10); if w <= least then at, least = i, w end end
		if not at then return o end
		table.remove(Fx.fronts, at)
	end
	Fx.fronts[#Fx.fronts + 1] = o
	return o
end
Fx.blown = function(o, e, k, open)
    if k.kind == "ped" and e == me() then return end
	local p = exists(e) and not Hit.mine[e] and coords(e)
	if not p or k.kind == "ped" and e == call("PLAYER::_GET_PARTNER_PED", "->h") then return end
	local d = minus(p, o.c)
	local l = len(d)
	local far = l / (o.reach + k.r)
	local g = (o.cool and clamp(1 - 0.7 * far * far, 0.06, 1) or clamp(1.12 - far, 0.06, 1)) * o.power * open
	local to = unit(d, { 0, 0, 1 })
	local side = len(flat(to)) > 0.15 and flat(to) or { math.cos(o.turn) * 0.15, math.sin(o.turn) * 0.15, 0 }
	if o.cool then call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false) end
	local dir = unit({ side[1], side[2], math.max(to[3], 0.26 + (o.lift or 0) * clamp(1 - 1.6 * l / o.reach, 0, 1)) })
	local t, v, w = now(), nil, nil
	if o.soft then
		if k.kind == "car" then push(e, { side[1] * 0.35 * g, side[2] * 0.35 * g, 0.5 * g })
		elseif k.kind == "obj" and k.mass < 30 and k.r < 1 then
			Hit.give(e, k, along(velocity(e), dir, 7 * g))
		end
		return
	end
	if o.dir then dir = unit(along(scale(dir, 0.7), o.dir, 1.6)); dir = unit({ dir[1], dir[2], math.max(dir[3], 0.16) }); side = unit(flat(dir), side) end
	if k.kind == "ped" then
		if g < 0.05 then return end
		v = along(scale(dir, 5 + CFG.wave_ped * g), { 0, 0, 1 }, 1 + 3 * g)
		local hurt = math.floor(CFG.wave_damage * (o.cool and 0.4 or 1) * (g - 0.1))
		if hurt > 3 then call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, hurt, 0, me(), false, J("WEAPON_UNARMED")) end
	else
		local m = k.kind == "car" and clamp(1900 / k.mass, 0.07, 1.3) or clamp(110 / k.mass, 0.2, 1.2)
		if o.cool then m = m ^ 0.65 end
		local s = (k.kind == "car" and CFG.wave_car or CFG.wave_thing) * g * m
		if k.kind == "car" and s < 2.2 then
			push(e, { side[1] * 0.5 * s, side[2] * 0.5 * s, 0.35 * s })
			if s > 0.5 and math.random() < 0.6 then
				call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", e, true)
				call("VEHICLE::START_VEHICLE_ALARM", "h->", e)
			end
			return
		end
		if k.air and s > 5 then s = s * 1.25 end
		v = along(velocity(e), dir, s)
		w = along(scale(cross({ 0, 0, 1 }, side), clamp(0.17 * s, 0, 4.5)), { 0, 0, 1 }, (math.random() * 2 - 1) * clamp(0.14 * s, 0, k.air and 5 or 3))
		if k.kind == "car" then
			Hit.wreck(e, along(p, to, -k.r * 0.8), 6 + 1.25 * s, o.cool or g < 0.3)
			if o.cool or o.run then for i = 0, 7 do if math.random() < 1.6 * g then Hit.glass(e, i) end end end
			if s > 6 then sound("crunch", clamp(0.3 + s / 30, 0.3, 1), p) end
			if k.air and s > 9 then
				Fx.after(1.5, function() if exists(e) then Hit.unspare(e); call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", e, 0.02) end end)
			end
		elseif Hit.gives[k.model] == nil then Hit.tests[#Hit.tests + 1] = { e = e, k = k, t = t + 0.12, p = p } end
	end
	if not o.seen and (Fx.told or 0) < 25 then
		o.seen, Fx.told = {}, (Fx.told or 0) + 1
		Fx.after(1.6, function()
			local n, went, wide, most = #o.seen, 0, 0, 0
			for _, x in ipairs(o.seen) do
				local q = exists(x.e) and coords(x.e)
				local m = q and len(minus(q, x.p)) or 0
				if m > 1.5 then went, wide, most = went + 1, math.max(wide, x.l), math.max(most, m) end
			end
			note(string.format("check: %s of %.0f m, strength %.2f: threw %d, of them %d moved, the furthest %.0f m away, thrown at most %.0f m in 1.6 s", o.cool and "clap" or "wave", o.reach, o.power, n, went, wide, most))
		end)
	end
	if o.seen and #o.seen < 60 then o.seen[#o.seen + 1] = { e = e, p = p, l = l } end
	Hit.give(e, k, v, w)
	Hit.hold[#Hit.hold + 1] = { e = e, v = v, w = w, t = t + (k.kind == "ped" and 0.18 or k.air and 0.5 or 0.1) }
	if k.kind == "car" then local d = L.p and len(minus(p, L.p)) or l; if d > 10 then Hit.far(e, k, v, w, d) end end
	if not L.hero then Hit.seen[e] = t + 0.5 end
end
Fx.MOST = { car = 45, ped = 30, obj = 40 }
Fx.frontTick = function(t)
	local left, lists = 55, 1
	for x = #Fx.fronts, 1, -1 do
		local o = Fx.fronts[x]
		local function take(e)
			if not e or o.hit[e] then return end
			o.hit[e] = true
			local k = Hit.sort(e)
			if not k or k.story or o.n[k.kind] >= Fx.MOST[k.kind] * (k.kind == "obj" and Near.ease or 1) or (k.kind == "obj" and (k.r > 3.5 or k.mass > 900)) then return end
			local p = coords(e)
			if not p then return end
			local far = len(minus(p, o.c))
			if far > o.reach + math.min(k.r, 6) or k.kind == "car" and not o.soft and Hit.saint(e) then return end
			if o.dir and far > 2 + k.r and dot(minus(p, o.c), o.dir) < far * 0.84 or o.dir and dot(minus(p, o.c), o.dir) < far * 0.3 then return end
			local _, _, wall = ray(o.c, { p[1], p[2], p[3] + 0.6 }, 1)
			local open = wall and wall < far - 1.2 - k.r and 0.25 or 1
			if open < 1 and far > 0.45 * o.reach then return end
			o.n[k.kind] = o.n[k.kind] + 1
			if far < 16 and k.kind == "car" and not o.soft then Hit.spare(e, o.cool and 7 or 1.5) end
			Fx.after(math.max(0, (o.run and Fx.surge.due(o.run, far) or far / 95) - (t - o.t0)), function() Fx.blown(o, e, k, open) end)
		end
		local more = o.cool and math.max(left, 130) or left
		for _ = 1, o.cool and 2 or 1 do
		if not o.list then
			local wide = o.reach > 22
			local n = #Near.kinds
			local kind = Near.kinds[wide and o.k > n and o.k - n or o.k]
			if kind ~= nil then
				if lists > 0 or o.cool then lists = 0; o.list, o.i = Near.list(o.c, wide and o.k <= n and o.reach * 0.32 or o.reach, kind), 0 end
			elseif o.i < 24 then
				for _ = 1, 8 do
					local a, r = o.turn + o.i * 2 * PI / 12, o.reach * (o.i < 12 and 0.25 or 0.62)
					o.i = o.i + 1
					buffer.fill(someone, 0, 0)
					if call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", o.c[1] + math.cos(a) * r, o.c[2] + math.sin(a) * r, o.c[3], math.max(3, o.reach * 0.22), true, true, someone, false, false, false, false) == true then
						take(buffer.readstring(someone, 0, 16))
					end
				end
			else
				table.remove(Fx.fronts, x); o.gone = true
				if o.reach > 20 then note(string.format("the " .. (o.soft and "soft " or o.dir and "aimed " or "") .. "wave of %.0f m found %d cars, %d people, %d things", o.reach, o.n.car, o.n.ped, o.n.obj)) end
			end
		end
		while o.list and more > 0 do
			o.i, more = o.i + 1, more - 1
			local e = o.list[o.i]
			if e then if o.hit[e] then more = more + 1 else take(e) end else o.list, o.i, o.k = nil, 0, o.k + 1 end
		end
		if o.gone or o.list then break end
		end
		left = math.min(more, left)
	end
end
Fx.tick = function()
	local t, run = now(), L.frame.run
	Near.clouds = 0
	for i = #Fx.later, 1, -1 do
		local x = Fx.later[i]
		if t >= x.t then table.remove(Fx.later, i); L.frame.try("something that was to come later", x.f) end
	end
	run("rings", Fx.airTick, t)
	run("surge", Fx.surge.tick, t)
	run("wind", Fx.windTick, t)
	for i = #Fx.winds, 1, -1 do
		local o = Fx.winds[i]
		if t > o.stop then Fx.calm(o); table.remove(Fx.winds, i) elseif o.path then Fx.move(o, o.path(t), o.turn) end
	end
	run("marks", Fx.marks.tick, t)
	run("waves", Fx.frontTick, t)
	run("far", Hit.farTick, t)
	run("people", Tk.wakeTick, t)
end
Fx.off = function()
	for _, o in ipairs(Fx.winds) do Fx.calm(o) end
	if Fx.windy then call("MISC::SET_WIND_SPEED", "f32->", -1) end
	Fx.winds, Fx.waves, Fx.later, Fx.fronts, Fx.gale, Fx.air_, Fx.windy = {}, {}, {}, {}, nil, nil, nil
	Air.wind, Air.wetT, Air.many = nil, nil, nil
	for i = 1, 6 do Air[i] = nil end
	Hit.farOff()
	Fx.marks.off()
	Fx.surge.off()
	for _, s in ipairs(slabs) do if s.used then parkSlot(s) end end
end
end
