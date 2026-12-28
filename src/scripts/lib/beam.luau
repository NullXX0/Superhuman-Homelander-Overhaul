-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E, X)
local clamp, smooth, now, log, call, dot, len, minus, along, note = E.clamp, E.smooth, E.now, E.log, E.call, E.dot, E.len, E.minus, E.along, E.note
local unit, L, cross, mix, plus, scale = E.unit, E.L, E.cross, E.mix, E.plus, E.scale
local sees = X.sees
local CFG = E.CFG.laser
local Tube = X.Tube

local SPRITE, SPRITE_SIG = "0x9F47B86CD5A28148", "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local function paint(p)
	local n, f = p[2], p[3]
	local o = X.job
	if not o then o = { i = 0, b = buffer.create(n * n * 4) }; X.job = o end
	local last = math.min(o.i + 256, n * n) - 1
	for i = o.i, last do
		local r, g, b, a = f((i % n + 0.5) / n * 2 - 1, (math.floor(i / n) + 0.5) / n * 2 - 1)
		buffer.writeu8(o.b, i * 4, math.floor(clamp(r, 0, 1) * 255 + 0.5))
		buffer.writeu8(o.b, i * 4 + 1, math.floor(clamp(g, 0, 1) * 255 + 0.5))
		buffer.writeu8(o.b, i * 4 + 2, math.floor(clamp(b, 0, 1) * 255 + 0.5))
		buffer.writeu8(o.b, i * 4 + 3, math.floor(clamp(a, 0, 1) * 255 + 0.5))
	end
	o.i = last + 1
	if o.i < n * n then return nil end
	X.job = nil
	local name = "cpw_eyes_" .. p[1]
	local ok, key, why = pcall(vise.gameui.picture_rgba, name, n, n, o.b)
	if not ok or type(key) ~= "string" then return false, tostring(ok and why or key) end
	return { key = key, hash = vise.joaat(name) }
end
local function hotness(d)
	local w = 1 - smooth((d - 0.1) / 0.22)
	return 1, 0.1 + 0.9 * w + 0.22 * (1 - smooth((d - 0.2) / 0.35)) * (1 - w), 0.05 + 0.9 * w
end
local PICTURES = {
	{ "glow", 64, function(x, y)
		local d = math.sqrt(x * x + y * y)
		local r, g, b = hotness(d * 1.3)
		return r, g, b, d >= 1 and 0 or (1 - d) ^ 2.2
	end },
	{ "haze", 64, function(x, y)
		local d = math.sqrt(x * x + y * y)
		return 1, 0.16, 0.06, d >= 1 and 0 or (1 - d) ^ 2.4
	end },
	{ "soft", 48, function(x, y)
		local d = math.sqrt(x * x + y * y)
		return 1, 1, 1, d >= 1 and 0 or (1 - d) ^ 2.2
	end },
	{ "bar", 32, function(_, y) return 1, 1, 1, (1 - math.min(math.abs(y), 1)) ^ 2.2 end },
	{ "veil", 48, function(x, y) return 1, 1, 1, (1 - math.min(math.abs(y), 1)) ^ 2.2 * clamp((1 - math.abs(x)) * 1.5, 0, 1) end },
}
local function pictures()
	if X.ready or X.tries >= 8 or now() < X.picT then return end
	X.pic = X.pic or {}
	for _, p in ipairs(PICTURES) do
		if not X.pic[p[1]] then
			local o, why = paint(p)
			if o then X.pic[p[1]] = o end
			if o == false then
				X.tries, X.picT = X.tries + 1, now() + 3
				if X.tries == 8 then log("eyes: no pictures (" .. tostring(why) .. "), only light and sparks") end
			end
			return
		end
	end
	X.ready = true
	log("eyes: the pictures are there")
end

local sx, sy, wide, tall = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
local function lens(cam, dt)
	local t = now()
	if t > (X.lensT or 0) then
		X.lensT = t + 2
		buffer.fill(wide, 0, 0)
		buffer.fill(tall, 0, 0)
		call("GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", wide, tall)
		local w, h = buffer.readi32(wide, 0), buffer.readi32(tall, 0)
		if w >= 320 and h >= 200 and w <= 16384 and h <= 16384 then X.aspect = w / h end
	end
	X.ty = math.tan(math.rad(clamp(cam.fov, 5, 130)) / 2)
	X.tx = X.ty * X.aspect
	local was = X.view
	X.view = { p = cam.p, f = cam.f }
	if was and dot(was.f, cam.f) > 0.9999995 and len(minus(was.p, cam.p)) < 0.02 and (X.seen or 0) < 40 then
		local q = along(along(along(cam.p, cam.f, 10), cam.r, 3), cam.u, 1.5)
		if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", q[1], q[2], q[3], sx, sy) == true then
			local x, y = buffer.readf32(sx, 0) - 0.5, 0.5 - buffer.readf32(sy, 0)
			if x > 0.02 and y > 0.02 then
				local kx, ky = 0.15 / x / X.tx, 0.075 / y / X.ty
				if kx > 0.5 and kx < 2 and ky > 0.5 and ky < 2 then
					X.seen = (X.seen or 0) + 1
					local e = 1 / X.seen
					X.kx, X.ky = X.kx + (kx - X.kx) * e, X.ky + (ky - X.ky) * e
					if X.seen == 40 then note(string.format("eyes: the lens is %.3f x %.3f of what was worked out, aspect %.2f", X.kx, X.ky, X.aspect)) end
				end
			end
		end
	end
end
local function at(cam, p)
	local d = minus(p, cam.p)
	local z = dot(d, cam.f)
	if z < 0.12 then return nil end
	return 0.5 * X.aspect * dot(d, cam.r) / (z * X.tx * X.kx), -0.5 * dot(d, cam.u) / (z * X.ty * X.ky), z, 0.5 / (z * X.ty * X.ky)
end
local function sprite(name, x, y, w, h, a, g, b, r)
	local p = X.ready and X.pic[name]
	if not p or a < 0.004 or X.count > 460 or math.abs(x) - 0.75 * w > 0.5 * X.aspect or math.abs(y) - 0.75 * h > 0.5 then return end
	X.count = X.count + 1
	call(SPRITE, SPRITE_SIG, p.key, p.hash, 0.5 + x / X.aspect, 0.5 + y, w / X.aspect, h, 0, math.floor(r or 255), math.floor(g or 255), math.floor(b or 255), math.floor(clamp(a, 0, 1) * 255 + 0.5), 0, 0, 1, 1)
end
local function strip(name, xa, ya, xb, yb, thick, a, g, b, r)
	local p = X.ready and X.pic[name]
	local dx, dy = xb - xa, yb - ya
	local l, w = math.sqrt(dx * dx + dy * dy), math.sqrt(dx * dx / X.aspect ^ 2 + dy * dy)
	if not p or a < 0.004 or l < 1e-5 or X.count > 460 or math.min(xa, xb) > 0.55 * X.aspect or math.max(xa, xb) < -0.55 * X.aspect or math.min(ya, yb) > 0.55 or math.max(ya, yb) < -0.55 then return end
	X.count = X.count + 1
	call(SPRITE, SPRITE_SIG, p.key, p.hash, 0.5 + (xa + xb) / 2 / X.aspect, 0.5 + (ya + yb) / 2, w, thick * w * l / (dx * dx / X.aspect + X.aspect * dy * dy), math.atan2(-dy, dx / X.aspect),
		math.floor(r or 255), math.floor(g or 255), math.floor(b or 255), math.floor(clamp(a, 0, 1) * 255 + 0.5), 0, 0, 1, 1)
end
local function light(p, r, g, b, range, power) call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", p[1], p[2], p[3], r, g, b, range, power) end

local HEADBONE = E.tag("SKEL_Head")
local function onHead(x, y)
	local a, b, c = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", E.me(), HEADBONE, x, y, 0)
	return a and { a, b, c }
end
local function eyes()
	local h, u, f = onHead(0, 0), onHead(0.1, 0), onHead(0, 0.1)
	if not h or not u or not f then return nil end
	local up, face = unit(minus(u, h), { 0, 0, 1 }), unit(minus(f, h), L.f)
	local r = cross(face, up)
	local a, b = L.bone("FB_L_Eyeball"), L.bone("FB_R_Eyeball")
	local good = false
	if a and b then
		local d = minus(mix(a, b, 0.5), h)
		good = math.abs(len(minus(a, b)) - 0.065) < 0.03 and dot(minus(b, a), r) > 0.03 and dot(d, face) > 0.03 and dot(d, face) < 0.16 and math.abs(dot(d, r)) < 0.03
	end
	if X.told ~= good then X.told = good; note(good and "eyes: the eyeballs were found" or "eyes: no eyeballs, taken from the head") end
	if not good then
		local mid = along(along(h, face, 0.076), up, 0.053)
		a, b = along(mid, r, -0.032), along(mid, r, 0.032)
	end
	local was, hip, now_ = X.was, L.bone("SKEL_Pelvis"), plus(L.p, L.shift or { 0, 0, 0 })
	local ax = { E.axes() }
	X.was = { p = now_, ax = ax }
	local d = was and minus(now_, was.p) or { 0, 0, 0 }
	local moved = len(d)
	if hip and was and moved < 0.02 then X.hip = X.hip and mix(X.hip, minus(hip, now_), 0.1) or minus(hip, now_)
	elseif hip and moved > 0.1 and moved < 40 then
		local q = minus(hip, X.hip or { 0, 0, 0 })
		X.vote = clamp((X.vote or 6) + (len(minus(q, was.p)) < len(minus(q, now_)) and 1 or -1), -6, 6)
		local lags = X.vote > 0
		if lags ~= X.lags then X.lags = lags; log("eyes: bones " .. (lags and "of the picture before" or "of this picture")) end
	end
	local late = was ~= nil and X.lags ~= false and moved < 40
	local function turned(v)
		local o = was.ax
		return along(along(scale(ax[1], dot(v, o[1])), ax[2], dot(v, o[2])), ax[3], dot(v, o[3]))
	end
	local function place(p) return late and plus(now_, turned(minus(p, was.p))) or p end
	if late then face, up, r = turned(face), turned(up), turned(r) end
	a, b = place(a), place(b)
	return { a = a, b = b, balls = { a, b }, mid = mix(a, b, 0.5), face = face, up = up, r = r, head = place(h), place = place }
end
local ROD = {
	{ "SKEL_L_UpperArm", "SKEL_L_Forearm", 0.078 }, { "SKEL_R_UpperArm", "SKEL_R_Forearm", 0.078 }, { "SKEL_L_Forearm", "SKEL_L_Hand", 0.058 }, { "SKEL_R_Forearm", "SKEL_R_Hand", 0.058 },
	{ "SKEL_L_UpperArm", "SKEL_R_UpperArm", 0.075 }, { "SKEL_L_UpperArm", "SKEL_L_Thigh", 0.115 }, { "SKEL_R_UpperArm", "SKEL_R_Thigh", 0.115 }, { "SKEL_Spine2", "SKEL_Pelvis", 0.15 },
	{ "SKEL_L_UpperArm", "SKEL_Neck0", 0.06 }, { "SKEL_R_UpperArm", "SKEL_Neck0", 0.06 }, { "SKEL_Neck0", "SKEL_Head", 0.078 },
	{ "SKEL_L_Thigh", "SKEL_L_Calf", 0.105 }, { "SKEL_R_Thigh", "SKEL_R_Calf", 0.105 }, { "SKEL_L_Calf", "SKEL_L_Foot", 0.075 }, { "SKEL_R_Calf", "SKEL_R_Foot", 0.075 },
	{ "SKEL_L_Foot", "SKEL_L_Toe0", 0.06, 0.07 }, { "SKEL_R_Foot", "SKEL_R_Toe0", 0.06, 0.07 }, { "SKEL_L_Forearm", "SKEL_L_Hand", 0.055, 0.13 }, { "SKEL_R_Forearm", "SKEL_R_Hand", 0.055, 0.13 },
}
local function outline(cam, eye)
	local list, known = {}, {}
	local function bone(n)
		if known[n] == nil then
			local p = L.bone(n)
			known[n] = p and eye.place(p) or false
		end
		return known[n]
	end
	local function rod(a, b, r)
		if not a or not b then return end
		local u, v = dot(minus(a, cam.p), cam.f), dot(minus(b, cam.p), cam.f)
		if math.max(u, v) < 0.14 then return end
		if u < 0.13 then a = mix(a, b, (0.13 - u) / (v - u)) elseif v < 0.13 then b = mix(b, a, (0.13 - v) / (u - v)) end
		a, b = { at(cam, a) }, { at(cam, b) }
		if a[1] and b[1] then list[#list + 1] = { a[1], a[2], a[3], b[1], b[2], b[3], r * math.max(a[4], b[4]), math.max(a[4], b[4]) } end
	end
	for _, o in ipairs(ROD) do
		local a, b = bone(o[1]), bone(o[2])
		if a and b and o[4] and len(minus(b, a)) < 0.6 then a, b = b, along(b, unit(minus(b, a)), o[4]) end
		rod(a, b, o[3])
	end
	local mid, n = along(eye.mid, eye.face, -0.075), #list
	rod(along(mid, eye.up, -0.04), along(mid, eye.up, 0.04), 0.085)
	for i = n + 1, #list do list[i].head = true end
	return list
end
local HEAD = {
	{ 0, -0.068, 0.0315, 0.0796, 0.0954, 0.0786 }, { 0, -0.016, 0.0201, 0.0633, 0.0464, 0.0312 }, { 0, -0.0267, -0.0317, 0.0226, 0.0746, 0.0379 }, { 0, -0.009, -0.0628, 0.0424, 0.0416, 0.0557 },
	{ 0, -0.0807, -0.0818, 0.0528, 0.0544, 0.13 }, { 0, -0.0353, -0.0325, 0.0665, 0.0589, 0.0855 }, { 0, -0.0724, 0.009, 0.0788, 0.0891, 0.1011 },
	{ 0.081, -0.0849, -0.0173, 0.005, 0.0125, 0.0291 }, { -0.081, -0.0849, -0.0173, 0.005, 0.0125, 0.0291 },
}
local function shaded(cam, eye, from, d, far, less)
	local out = {}
	local function own(v) return { dot(v, eye.r), dot(v, eye.face), dot(v, eye.up) } end
	local C, A, D = own(minus(cam.p, eye.mid)), own(minus(from, eye.mid)), own(d)
	for _, o in ipairs(HEAD) do
		local c0, v0, w, a0 = {}, {}, {}, {}
		for i = 1, 3 do
			local r = math.max(o[i + 3] - less, 0.003)
			c0[i], v0[i], w[i], a0[i] = (C[i] - o[i]) / r, (A[i] - C[i]) / r, D[i] / r, (A[i] - o[i]) / r
		end
		local K = dot(c0, c0) - 1
		if K > 0 then
			local cuts, cw, cv = { 0, far }, dot(c0, w), dot(c0, v0)
			local function roots(a, b, c)
				local q = b * b - a * c
				if math.abs(a) < 1e-9 or q <= 0 then return end
				q = math.sqrt(q)
				for i = -1, 1, 2 do local s = (-b + i * q) / a; if s > 0 and s < far then cuts[#cuts + 1] = s end end
			end
			roots(cw * cw - K * dot(w, w), cv * cw - K * dot(v0, w), cv * cv - K * dot(v0, v0))
			roots(dot(w, w), dot(a0, w), dot(a0, a0) - 1)
			table.sort(cuts)
			for i = 1, #cuts - 1 do
				local x, y = cuts[i], cuts[i + 1]
				if y - x > 1e-6 then
					local v = along(v0, w, y < far and (x + y) / 2 or x + math.min(0.05, (y - x) / 2))
					local c, vv = dot(c0, v), dot(v, v)
					local q = c * c - vv * K
					if q > 0 and c < 0 and (-c - math.sqrt(q)) / vv < 1 then out[#out + 1] = { x, y } end
				end
			end
		end
	end
	return out
end
local function covered(cam, p, more)
	local x, y, z = at(cam, p)
	if not x then return true end
	for _, o in ipairs(X.rods) do
		local ex, ey = o[4] - o[1], o[5] - o[2]
		local u = clamp(((x - o[1]) * ex + (y - o[2]) * ey) / math.max(ex * ex + ey * ey, 1e-9), 0, 1)
		local r = o[7] + more
		if o[3] + (o[6] - o[3]) * u < z and (x - o[1] - ex * u) ^ 2 + (y - o[2] - ey * u) ^ 2 < r * r then return true end
	end
	return false
end

local SKINS = {
	{ 4.2, 0.09 }, { 2.7, 0.16 }, { 1.7, 0.32 }, { 1, 0.8 }, { 0.55, 0.38, true }, { 0.3, 1, true },
}
local function tube(p, o, k, wild)
	local d = minus(o.p, p)
	local far = len(d)
	if far < 0.1 then return end
	d = scale(d, 1 / far)
	local w, near = CFG.tube * wild * (X.swell or 1), math.min(far, CFG.tube_near)
	local from = near * 0.4
	local wide, back, home = math.max(w, far * CFG.tube_far), far > near and far - from or far * 0.97, scale(d, -1)
	for i, s in ipairs(SKINS) do
		local colour = s[3] and Tube.WHITE or Tube.RED
		if i > 2 then Tube.put(p, d, near, w * s[1], colour, k * s[2])
		elseif not Tube.short() then Tube.put(along(p, d, 0.035), d, near, w * s[1], colour, k * s[2]) end
		if i == 4 and far > near then Tube.put(along(p, d, from), d, far - from, w, colour, k) end
		if (i == 4 or i == 6) and not o.none then Tube.put(o.p, home, back, wide * s[1], colour, k * s[2]) end
	end
end
local STEPS = 20
local function veil(cam, eye, o, t, look)
	local far, z0 = math.min(o.far, 120), dot(minus(eye.mid, cam.p), cam.f)
	local zd = dot(o.dir, cam.f)
	if zd < 0 then far = math.min(far, (z0 - 1.2) / -zd) end
	if z0 < 0.5 or far < 0.5 then X.veil = nil; return end
	local function place(u)
		local z1 = z0 + zd * far
		return clamp(u * z0 * far / math.max(z1 + u * (z0 - z1), 0.05), 0, far)
	end
	local v = X.veil or {}
	X.veil = v
	local x0, y0, _, m0 = at(cam, eye.mid)
	local x1, y1 = at(cam, along(eye.mid, o.dir, far))
	if not x0 or not x1 then X.veil = nil; return end
	local hair = 0.012 + 0.04 * (m0 or 0)
	local part = 1
	for _, q in ipairs({ { x0, x1, 0.5 * X.aspect + 0.1 }, { y0, y1, 0.6 } }) do
		if math.abs(q[2]) > q[3] and math.abs(q[2] - q[1]) > 1e-4 then part = math.min(part, clamp(((q[2] > 0 and q[3] or -q[3]) - q[1]) / (q[2] - q[1]), 0, 1)) end
	end
	if part < 0.02 then X.veil = nil; return end
	if look then
		v.shut, v.turn = v.shut or {}, ((v.turn or 0) + 1) % 4
		for i = 1, STEPS do
			local p = along(eye.mid, o.dir, place(part * i / STEPS))
			local _, _, _, m = at(cam, p)
			local free = m and not covered(cam, p, CFG.veil * m * 0.75 + hair)
			if free and i % 4 == v.turn then
				local _, _, l = sees(cam.p, p, X.THROUGH + 256)
				v.shut[i] = l and l < len(minus(p, cam.p)) - 0.5 or false
			end
			v[i] = clamp((v[i] or 0) + (free and v.shut[i] == false and not v.shut[i - 1] and not v.shut[i + 1] and 0.2 or -0.6), 0, 1)
		end
	end
	if not v[1] then return end
	local long = part * math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
	local s, n = 0, 0
	while s < long and n < 60 do
		n = n + 1
		local u = s / long
		local j = u * STEPS
		local a, b = v[math.floor(j)] or 0, v[math.min(math.floor(j) + 1, STEPS)]
		local p = along(eye.mid, o.dir, place(part * u))
		local x, y, _, m = at(cam, p)
		local r = math.max(CFG.veil * (m or 0), 0.011)
		local w = math.min(a, b) + (math.min(b, v[math.min(math.floor(j) + 2, STEPS)]) - math.min(a, b)) * (j % 1)
		if x and w > 0.02 then
			local run = 1 + 0.16 * math.sin(u * 34 - t * 27) + 0.1 * math.sin(u * 71 - t * 43)
			sprite("haze", x, y, r * 2, r * 2, CFG.veil_light * X.k * w * run)
		end
		s = s + math.max(r * 0.42, long / 58)
	end
end
local function draw(cam, eye, t)
	local real = Tube.able() and not Tube.dead
	local own = L.views.first
	if own then
		local function from(side) return along(along(along(cam.p, cam.r, 0.13 * side), cam.u, -0.11), cam.f, 0.06) end
		eye = { mid = eye.mid, face = eye.face, r = eye.r, up = eye.up, a = eye.a, b = eye.b, balls = { from(-1), from(1) } }
	end
	local fl = 0.86 + 0.14 * math.sin(t * 47) * math.sin(t * 31 + 1)
	if X.lit > 0.01 then
		local more = X.gather or 0
		light(along(eye.mid, eye.face, 0.22), 255, 46, 22, 0.75 + 0.75 * more, (60 + 90 * X.k + 160 * more) * X.lit * fl)
		for i, p in ipairs(own and {} or { eye.a, eye.b }) do
			p = along(p, eye.face, CFG.pupil)
			local way = minus(cam.p, p)
			local x, y, _, m = at(cam, p)
			if real then
				Tube.put(along(eye.balls[i], eye.face, CFG.ball - 0.003), eye.face, 0.005, CFG.ball * (0.8 + 0.5 * X.lit), Tube.RED, X.lit)
				light(along(p, eye.face, 0.012), 255, 40, 16, 0.09, CFG.eye_light * X.lit * fl)
			end
			local seen = x and smooth((dot(unit(way), eye.face) - (real and 0.75 or -0.05)) / (real and 0.2 or 0.35)) or 0
			if seen > 0 then
				for _, h in ipairs(shaded(cam, eye, along(p, eye.face, 0.004), eye.face, 0.02, 0.004)) do if h[1] < 0.001 then seen = 0 end end
			end
			if seen > 0 then
				local r = (0.05 + 0.03 * X.k) * m * (0.7 + 0.3 * X.lit) * (0.93 + 0.07 * math.sin(t * 53 + i * 2))
				if real then r = r * 0.4 end
				sprite("haze", x, y, r * 4.2, r * 4.2, 0.5 * X.lit * seen)
				sprite("glow", x, y, r, r, X.lit * seen)
				if not real then sprite("haze", x, y, r * 11, r * 0.7, 0.3 * X.lit * X.k * seen) end
			end
		end
	end
	local o = X.last
	if o and o.face and (X.gather or 0) > 0 then light(along(o.face, o.dir, -0.15), 255, 38, 18, 0.7, 150 * X.gather ^ 1.5 * fl) end
	if X.k > 0.01 and o then
		local surge = X.o and X.o.on and math.exp(-9 * (t - X.o.on)) or 0
		for i, p in ipairs(real and eye.balls or {}) do
			tube(p, o, X.k * (0.93 + 0.04 * math.sin(t * 61 + i) + 0.03 * math.sin(t * 97)), (0.55 + 0.45 * X.k) * (1 + 0.5 * surge + 0.04 * math.sin(t * (39 + 7 * i))))
		end
		local look = t > (X.eyeT or 0)
		if look then X.eyeT, X.rods = t + 0.05, own and {} or outline(cam, eye) end
		if real then veil(cam, eye, o, t, look) end
		light(along(eye.mid, o.dir, math.min(3, o.far * 0.5)), 255, 60, 30, 4.5, CFG.bright_eyes * X.k * fl)
		if o.face then
			local q = along(o.face, o.dir, -0.05)
			light(along(o.face, o.dir, -0.16), 255, 80, 36, 1.5 + 0.6 * (X.swell or 1), 0.35 * CFG.bright * X.k * fl * (X.swell or 1))
			local x, y, _, m = at(cam, q)
			if look then X.open = x and not covered(cam, q, 0.05 * m) end
			if x and X.open then
				local r = math.max(0.07 * m, 0.006) * (0.85 + 0.3 * math.random()) * (0.7 + 0.5 * (X.swell or 1)) * (1 + surge)
				sprite("haze", x, y, r * 4.5, r * 4.5, 0.55 * X.k)
				sprite("glow", x, y, r * 1.5, r * 1.5, X.k)
			end
		end
		if not o.none then
			light(along(o.p, o.n or { 0, 0, 1 }, 0.35), 255, 96, 48, 6 + 0.03 * o.far, CFG.bright * X.k * fl)
			local x, y, _, m = at(cam, along(o.p, o.n or { 0, 0, 1 }, 0.02))
			if x then
				if look then
					local _, _, l = sees(cam.p, o.p)
					local _, _, _, near = at(cam, eye.mid)
					local big, hair_ = math.max(0.17 * m, 0.016) * (1 + surge), 0.04 * (near or 0)
					X.open = (not l or l > len(minus(o.p, cam.p)) - 0.6) and not covered(cam, o.p, big * 0.87 + hair_)
					local free = X.open and not covered(cam, o.p, big * 3.2 + hair_)
					X.halo = clamp((X.halo or (free and 1 or 0)) + (free and 0.34 or -0.5), 0, 1)
				end
				if X.open then
					local r = math.max(0.17 * m, 0.016) * (0.85 + 0.3 * math.random()) * (1 + surge)
					if (X.halo or 0) > 0 then sprite("haze", x, y, r * 5.5, r * 5.5, 0.6 * X.k * X.halo) end
					sprite("glow", x, y, r * 1.5, r * 1.5, X.k)
				end
			end
		end
	end
	Tube.next()
	local last, some = nil, 0
	for i = #X.hot, 1, -1 do
		local q = X.hot[i]
		local u = (t - q.t) / (1.3 * q.s)
		if u >= 1 then table.remove(X.hot, i)
		elseif some < 3 and (not last or len(minus(last, q.p)) > 0.7) then
			last, some = q.p, some + 1
			light(q.p, 255, 92, 30, 1.3, 34 * q.s * (1 - u) ^ 2)
		end
	end
end
return { pictures = pictures, lens = lens, eyes = eyes, draw = draw, sprite = sprite, strip = strip, at = at }
end
