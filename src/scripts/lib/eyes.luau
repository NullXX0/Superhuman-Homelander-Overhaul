local bundled_tube = (function()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt






return function(E)
local call, log, clamp = E.call, E.log, E.clamp
local KIND, WHERE = 0x29EB2A7, 0x10
local RED, WHITE, CYLINDER = 0x333FC632, 0x067FA8F3, 0x94FDAE17
local MOST = 24

local function new()
local T = { here = {}, before = {}, RED = RED, WHITE = WHITE }
T.able = function()
	if T.ok ~= nil then return T.ok end
	T.ok = false
	local base = tonumber(call("VISE::_GAME_IMAGE_BASE", "->u64"))
	local fine, d = pcall(vise.memory.read, base and base + KIND or 0, 24)
	if not (base and fine and d and buffer.readu32(d, WHERE) == 0x474B79D6 and buffer.readu32(d, WHERE + 4) == 0x5BEAAD65) then
		log("tube: another build of the game: no beam, only its light and what it burns")
		return false
	end
	local at = base + KIND
	local s = buffer.create(0x60)
	buffer.writeu32(s, 0, at % 4294967296)
	buffer.writeu32(s, 4, math.floor(at / 4294967296))
	buffer.writeu32(s, 8, CYLINDER)
	T.s, T.ok = s, true
	return true
end
local function drop(list)
	for i = #list, 1, -1 do
		if call("GRAPHICS::_REMOVE_MARKER", "i32->i32", list[i]) == nil and not T.dead then T.dead, T.made = true, nil; log("tube: they cannot be taken away: no more of them") end
		list[i] = nil
	end
end
T.put = function(a, d, l, w, colour, solid)
	if not T.able() or T.dead or #T.here >= MOST or solid < 0.01 or l < 0.001 then return false end
	local s = T.s
	buffer.writef32(s, 0x18, a[1]); buffer.writef32(s, 0x1C, a[2]); buffer.writef32(s, 0x20, a[3])
	buffer.writeu32(s, 0x28, colour)
	buffer.writef32(s, 0x38, math.acos(clamp(d[3], -1, 1)))
	buffer.writef32(s, 0x3C, 0)
	buffer.writef32(s, 0x40, math.atan2(d[1], -d[2]))
	buffer.writef32(s, 0x48, w); buffer.writef32(s, 0x4C, w); buffer.writef32(s, 0x50, l); buffer.writef32(s, 0x54, 1)
	buffer.writef32(s, 0x58, clamp(solid, 0, 1))
	local h = call("GRAPHICS::_CREATE_MARKER", "sbuf->i32", s)
	if not h or h == 0 or h == -1 then
		T.fullT = E.now()
		T.miss = (T.miss or 0) + 1
		if T.miss == 1 then log("tube: the game made no cylinder (" .. tostring(h) .. ")") end
		if T.miss == 30 then T.dead = true; log("tube: " .. (T.made and "no room for more now" or "it never does") .. ": no beam, only its light") end
		return false
	end
	T.miss = 0
	if not T.made then T.made = true; log(string.format("tube: the first cylinder is number %d, %.2f m long, %.3f m wide", h, l, w)) end
	T.here[#T.here + 1] = h
	return true
end
T.short = function() return T.fullT ~= nil and E.now() - T.fullT < 60 end
T.next = function()
	drop(T.before)
	T.here, T.before = T.before, T.here
end
T.off = function()
	drop(T.here); drop(T.before)
	if T.made then T.dead, T.miss = nil, 0 end
end
return T
end
local T = new()
T.new = new
return T
end

end)()
local bundled_beam = (function()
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
-- Fitted skin eye centres in the moving head basis, metres. Keep other models native.
local function fittedEyes(h,up,face,r)
 local a=along(along(along(h,up,.07516),face,.08308),r,-.03223)
 local b=along(along(along(h,up,.07593),face,.07897),r,.03143)
 return a,b
end
local function onHead(x, y)
	local a, b, c = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", E.me(), HEADBONE, x, y, 0)
	return a and { a, b, c }
end
-- Sample the root with the head. A carried ped can expose last frame's skeleton.
-- Only transform a lagged sample. Do not add velocity to a current pose.
local function identity(p) return p end
local function align(frame,h)
 local e,t=E.me(),now()
 local fly=L.on and L.carried or false
 local carrier=fly and L.eyeCarrier
 local p,ax
 if fly then
  if not carrier or carrier.ped~=e or t-carrier.t>.1 then X.was=nil;return identity,identity end
  p,ax=carrier.p,carrier.ax
 else
  p=E.coords(e)
 end
 if not p then X.was=nil;return identity,identity end
 local root=L.bone("SKEL_ROOT")
 local old=X.was
 if not old or old.frame~=frame or not frame or old.fly~=fly or old.ped~=e then
  X.was={frame=frame,p=p,ax=ax,fly=fly,ped=e,t=t,previous=nil}
  if old and old.fly==fly and old.ped==e and t-old.t<=.12 and (not frame or not old.frame or frame==old.frame+1) then
   X.was.previous={p=old.p,ax=old.ax}
  end
 end
 local prev=X.was.previous
 if not root or len(minus(root,h))>1.65 then return identity,identity end
 local delta=minus(p,root)
 local gap=len(delta)
 local step=prev and minus(p,prev.p)
 local travel=step and len(step) or 0
 local lag=prev and travel>.006 and travel<(fly and 40 or 1.25)
  and gap>travel*.55 and len(minus(root,prev.p))<math.min(gap*.72,.045+travel*.15)
 if not lag and fly and not prev and gap>.35 and gap<20 and L.v then
  local speed=len(L.v)
  lag=speed>4 and gap<speed*.09 and dot(delta,L.v)>.94*gap*speed
 end
 if t>=(X.diagT or 0) and (gap>.02 or travel>.02) then
  X.diagT=t+1.5
  log(string.format("eyes5: %s root gap %.3f, step %.3f, corrected %s",fly and "flight" or "foot",gap,travel,tostring(lag==true)))
 end
 if not lag then return identity,identity end
 local function turn(v)
  if not fly or not prev then return v end
  local a=prev.ax
  return along(along(scale(ax[1],dot(v,a[1])),ax[2],dot(v,a[2])),ax[3],dot(v,a[3]))
 end
 local from=prev and prev.p or root
 return function(v)return plus(p,turn(minus(v,from)))end,turn
end
local function eyes(frame)
	local h, u, f = onHead(0, 0), onHead(0.1, 0), onHead(0, 0.1)
	if not h or not u or not f then return nil end
	local up, face = unit(minus(u, h), { 0, 0, 1 }), unit(minus(f, h), L.f)
	local r = cross(face, up)
	local custom=tostring(call("ENTITY::GET_ENTITY_MODEL","h->u64",E.me()))=="0xFBF1DAE41545B75D"
 local a,b
 if not custom then a,b=L.bone("FB_L_Eyeball"),L.bone("FB_R_Eyeball") end
	local good = false
	if a and b then
		local d = minus(mix(a, b, 0.5), h)
		good = math.abs(len(minus(a, b)) - 0.065) < 0.03 and dot(minus(b, a), r) > 0.03 and dot(d, face) > 0.03 and dot(d, face) < 0.16 and math.abs(dot(d, r)) < 0.03
	end
	local source=custom and "fitted eye centres" or good and "eyeballs" or "head fallback"
 if X.told~=source then X.told=source;note("eyes: "..source) end
 if custom then a,b=fittedEyes(h,up,face,r)
 elseif not good then
		local mid = along(along(h, face, 0.076), up, 0.053)
		a, b = along(mid, r, -0.032), along(mid, r, 0.032)
	end
	local place,turn=align(frame,h)
	a,b=place(a),place(b)
	return { a=a,b=b,balls={a,b},mid=mix(a,b,0.5),face=turn(face),up=turn(up),r=turn(r),head=place(h),place=place }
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
	local wide, back, home = math.max(w, far * CFG.tube_far * math.sqrt(X.swell or 1)), far > near and far - from or far * 0.97, scale(d, -1)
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
		local r = math.max(CFG.veil * (m or 0) * math.sqrt(X.swell or 1), 0.011)
		local w = math.min(a, b) + (math.min(b, v[math.min(math.floor(j) + 2, STEPS)]) - math.min(a, b)) * (j % 1)
		if x and w > 0.02 then
			local run = 1 + 0.16 * math.sin(u * 34 - t * 27) + 0.1 * math.sin(u * 71 - t * 43)
			sprite("haze", x, y, r * 2, r * 2, CFG.veil_light * X.k * w * run * (X.bloom or 1))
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
		local pupils = { along(eye.a, eye.face, CFG.pupil), along(eye.b, eye.face, CFG.pupil) }
		for i, p in ipairs(own and {} or pupils) do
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
		for i, p in ipairs(real and {
			along(eye.a, eye.face, CFG.ball - 0.003),
			along(eye.b, eye.face, CFG.ball - 0.003)
		} or {}) do
			tube(p, o, X.k * (0.93 + 0.04 * math.sin(t * 61 + i) + 0.03 * math.sin(t * 97)), (0.55 + 0.45 * X.k) * (1 + 0.5 * surge + 0.04 * math.sin(t * (39 + 7 * i))))
		end
		local look = t > (X.eyeT or 0)
		if look then X.eyeT, X.rods = t + 0.05, own and {} or outline(cam, eye) end
		if real then veil(cam, eye, o, t, look) end
		light(along(eye.mid, o.dir, math.min(3, o.far * 0.5)), 255, 60, 30, 4.5, CFG.bright_eyes * X.k * fl * (X.bloom or 1))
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
			light(along(o.p, o.n or { 0, 0, 1 }, 0.35), 255, 96, 48, 6 + 0.03 * o.far, CFG.bright * X.k * fl * (X.bloom or 1))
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
					local r = math.max(0.17 * m, 0.016) * math.sqrt(X.bloom or 1) * (0.85 + 0.3 * math.random()) * (1 + surge)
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

end)()
local bundled_burn = (function()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E, X)
local call, J, log, coords, len, minus, mix, unit, L, plus, flat = E.call, E.J, E.log, E.coords, E.len, E.minus, E.mix, E.unit, E.L, E.plus, E.flat
local along, Tk, Hit, scale, Fx, exists, sound, now, velocity = E.along, E.Tk, E.Hit, E.scale, E.Fx, E.exists, E.sound, E.now, E.velocity
local clamp, cross, dot, dust, ray = E.clamp, E.cross, E.dot, E.dust, E.ray
local THROUGH, owner = X.THROUGH, X.owner
local CFG = E.CFG.laser

X.bang = function(p, force, wait, e) Hit.blast(p, force, wait, e) end
local FULL = {}
X.full = function(e) return FULL[tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e))] == true end
local function hurt(e, points) call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, points, 0, E.me(), false, J("WEAPON_UNARMED")) end
X.say = function(...) X.said = (X.said or 0) + 1; if X.said <= 60 then log("eyes: " .. string.format(...)) end end
local PARTS = {
	{ "SKEL_L_Forearm", "SKEL_L_Hand" }, { "SKEL_R_Forearm", "SKEL_R_Hand" }, { "SKEL_L_UpperArm", "SKEL_L_Forearm", 1 }, { "SKEL_R_UpperArm", "SKEL_R_Forearm", 2 },
	{ "SKEL_L_Calf", "SKEL_L_Foot" }, { "SKEL_R_Calf", "SKEL_R_Foot" }, { "SKEL_L_Thigh", "SKEL_L_Calf", 5 }, { "SKEL_R_Thigh", "SKEL_R_Calf", 6 }, { "SKEL_Head", "SKEL_Head" },
}
local function takesHead(mid, c)
	local you = unit(minus(L.p, mid), { 0, 0, 1 })
	local out = unit(plus(unit(flat(minus(mid, c)), { 0, 0, 0 }), { you[1], you[2], 0 }), { 1, 0, 0 })
	local a, b = along(mid, out, 0.5), along(mid, out, -0.2)
	call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", a[1], a[2], a[3], b[1], b[2], b[3], 1000, true, 0xF6F083A9, E.me(), false, 300, true)
	for i = 1, 4 do Fx.after(0.02 * i, function() call("GRAPHICS::REMOVE_PARTICLE_FX_IN_RANGE", "v3,f32->", mid[1], mid[2], mid[3], 1.2) end) end
end
X.behead = function(e, p)
	takesHead(p, coords(e) or p)
	call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("SCR_Torture"), 0, 1)
	X.say("a head is gone, in the hand")
end
local NAMES = { "the left forearm", "the right forearm", "the left arm", "the right arm", "the left shin", "the right shin", "the left leg", "the right leg" }
local function sever(h, e, p, dir)
	local c = coords(e)
	if not c then return end
	h.off = h.off or {}
	local best, i, mid, from, to = 9, nil, nil, nil, nil
	for j, o in ipairs(PARTS) do
		if not h.off[j] then
			local a, b = E.bone(e, o[1]), E.bone(e, o[2])
			if a and b and (j == 9 or len(minus(b, a)) > 0.08) and len(minus(a, c)) > 0.01 and len(minus(a, c)) < 2.5 and len(minus(b, c)) < 2.5 then
				local m = mix(a, b, 0.5)
				local d = len(minus(m, p)) - 0.08
				if j < 9 then
					local way = minus(b, a)
					d = len(minus(p, along(a, way, E.clamp(dot(minus(p, a), way) / math.max(dot(way, way), 1e-4), 0, 1))))
				end
				if d < best then best, i, mid, from, to = d, j, m, a, b end
			end
		end
	end
	if not i or best > (i == 9 and 0.34 or E.CFG.sever.reach_beam) then return end
	if i < 9 then
		if (h.no or 0) >= 3 then return end
		local with = PARTS[i][3]
		local less = with and h.off[with]
		h.off[i] = true
		if with then h.off[with] = true end
		local function back() h.off[i] = nil; if with then h.off[with] = less end end
		if not L.sever.off(e, from, to, NAMES[i], dir, "beam", function(ok)
			if ok then call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("SCR_Torture"), 0, 1)
			else h.no = (h.no or 0) + 1; back() end
		end) then back(); return false end
		return true
	end
	h.off[i] = true
	takesHead(mid, c)
	call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("SCR_Torture"), 0, 1)
	return true
end
X.lits = {}
local function ignite(e, much)
	X.lits[e] = true
	call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", e, much, 0, 0)
end
X.ignite = ignite
local function onPed(h, o, dt, t)
	local e = o.e
	-- Resolve the exact hit before the lethal impulse moves the skeleton.
	if h.s >= CFG.ped and t > (h.cutT or 0) and t > (X.cutT or 0) then
		if sever(h,e,o.p,o.dir) then
			h.cutT, X.cutT = t + CFG.limb, t + 0.1
		else
			h.cutT=t+.05
		end
	end
	if not h.lit then
		h.lit = true
		ignite(e, 1)
		call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("BigHitByVehicle"), 0, 1)
		if not h.dead then Tk.cry(e); L.crowd.event("kill", o.p, nil, e) end
	end
	if not h.dead and t > (h.next or 0) then
		h.next = t + 0.1
		hurt(e, math.floor(CFG.damage * (o.load and 1 or math.min(1,X.power or 1)) + .5))
	end
	if not h.dead and h.s >= CFG.ped then
		h.dead = true
		hurt(e, 1000)
		if not o.load then Hit.give(e, h.k, scale(o.dir, 1.2)) end
		Fx.after(0.25, function()
			if exists(e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true then call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", e, 0, E.me(), false, false) end
		end)
		Fx.after(0.9, function() if exists(e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then call("GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED", "h->", e) end end)
		sound("body", 0.45, o.p)
		X.say("a person fell after %.2f s", h.s)
	end

end
local function onCar(h, o, dt, t)
	local e, c = o.e, coords(o.e)
	if not c then return end
	local yaw = call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
	local d = minus(o.p, c)
	local ahead, right = (d[2] * math.cos(yaw) - d[1] * math.sin(yaw)) / math.max(h.k.r, 1), d[1] * math.cos(yaw) + d[2] * math.sin(yaw)
	local s = right > 0 and 1 or 0
	if not h.k.air then
		local part = ahead > 0.55 and 4 or ahead < -0.55 and 5 or ahead > 0 and s or 2 + s
		h.cut = h.cut or {}
		h.cut[part] = (h.cut[part] or 0) + dt
		if h.cut[part] > CFG.cut and h.cut[part] < 90 then
			h.cut[part] = 99
			call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", e, part, false)
			sound("crunch", 0.6, o.p)
		end
	end
	local u = L.combo.midair(e, h) or h.s / h.need
	if o.load then h.held = true elseif not h.lit then h.lit = true; ignite(e, 25) end
	if not h.dies then Hit.spare(e, 0.6) end
	if t > (h.next or 0) then
		h.next = t + 0.12
		if not h.k.air then
			Hit.glass(e, ahead > 0.5 and 6 or ahead < -0.55 and 7 or ahead > 0 and s or 2 + s)
			if d[3] < 0.1 and math.abs(ahead) > 0.3 then call("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", e, (ahead > 0 and 0 or 4) + s, true, 1000) end
		end
		h.dents = (h.dents or 0) + 1
		if h.dents % 3 == 1 and not o.load then X.bang(along(o.p, o.dir, -0.2), 0.16, 0, e) end
		local body = Hit.saved[e] and Hit.saved[e].body or call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", e)
		if body and body > 0.15 then Hit.wears(e, math.max(0.15, body - 0.12)) end
	end
	if u > 0.3 and not h.smokes then
		h.smokes = true
		if Hit.saved[e] then Hit.saved[e].engine = 0.3 end
		call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", e, 0.3)
	end
	if o.load then return end
	if u > 0.4 and h.s > CFG.least + 0.1 and not h.dies then
		h.dies = true
		Hit.unspare(e)
		call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", e, 0.02)
		Fx.after(1.2 * (1 - u) * h.need + 0.5, function() if not h.dead then X.boom(h, e) end end)
	end
	if u >= 1 and t - X.boomT > 0.2 then X.boom(h, e) end
end
X.boom = function(h, e)
	local c = coords(e)
	if h.dead or not c or not exists(e) or Hit.mine[e] then return end
	h.dead, X.boomT = true, now()
	Hit.blowUp(e, 0)
	Fx.after(0.05, function() Fx.front(along(c, { 0, 0, 1 }, 0.5), 11, 0.55, true) end)
	Fx.after(0.35, function()
		if Hit.mine[e] then return end
		local stood = exists(e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true
		X.say("a car of %.0f kg, %.0f m away, blew up after %.2f s%s", h.k.mass, len(minus(c, L.p)), h.s, stood and " - no, it stood: once more" or "")
		if not stood then return end
		call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", e, 0)
		call("VEHICLE::SET_VEHICLE_PETROL_TANK_HEALTH", "h,f32->", e, 0)
		Hit.blast(c, 1, 0, e)
		Hit.blowUp(e, 0.12)
	end)
end
local function onWreck(h, o, t)
	if t < (h.next or 0) then return end
	h.next = t + 0.45
	if not h.lit then h.lit = true; ignite(o.e, 25) end
	X.bang(along(o.p, o.dir, -0.2), 0.5, 0, o.e)
end
for w in string.gmatch("barrel_exp_01a barrel_exp_01b barrel_exp_01c fuel_can_01a jerrycan_01a marina_gaspump_01a marina_gastank_01a tank_fuel_04a tank_fuel_06a tank_gas_01a tank_gas_02c tank_gas_03a tank_gas_03b tank_gas_03c tank_gas_03d tank_gas_03e tank_gas_04a tank_gas_04b tank_gas_05b tank_gas_06a tank_gas_06b tank_gas_cage_01a tank_gas_cage_02a shelf_1m_gas_01a", "%S+") do FULL[tostring(vise.mm3_64("prop_am_" .. w))] = true end
local function onThing(h, o, dt, t)
	if h.full == nil then h.full = FULL[tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", o.e))] == true end
	if h.full and o.load then h.held = true elseif not h.lit then h.lit = true; ignite(o.e, 25) end
	if t > (h.next or 0) then
		h.next = t + 0.1
		if not (h.full and o.load) then X.shot(o, math.floor(CFG.shot*(o.load and 1 or X.power or 1)+.5)) end
		if h.full and not o.load and h.s > 0.2 and t > (h.bangT or 0) then h.bangT = t + 0.6; X.bang(along(o.p, o.dir, -0.3), 1) end
		if h.k.mass < 60 and not o.load then Hit.give(o.e, h.k, along(along(velocity(o.e), o.dir, clamp(12 / math.max(h.k.mass, 6), 0.2, 1.2)), { 0, 0, 1 }, 0.15)) end
	end
end
X.shot = function(o, points)
	local a, b = along(o.p, o.dir, -0.5), along(o.p, o.dir, 0.4)
	call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", a[1], a[2], a[3], b[1], b[2], b[3], points or 4, true, J("WEAPON_PISTOL"), E.me(), false, 500, true)
end
local function douse(before)
	for i = #X.fires, 1, -1 do
		if X.fires[i].t < before then
			local p = table.remove(X.fires, i).p
			call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", p[1], p[2], p[3], 0.5)
		end
	end
end
local function fire(p, t, secs)
	local far = len(minus(p, L.p))
	if t < (X.fireT or 0) or far > 120 or far < 3 then return end
	for i, x in ipairs(X.fires) do
		if len(minus(x.p, p)) < CFG.fire_gap then
			x.t = math.max(x.t, t + secs - 14)
			table.remove(X.fires, i); X.fires[#X.fires + 1] = x
			return
		end
	end
	if #X.fires >= CFG.fires then
		local q = table.remove(X.fires, 1).p
		call("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", q[1], q[2], q[3], 0.5)
	end
	X.fireT = t + 0.04
	X.fires[#X.fires + 1] = { p = p, t = t + secs - 14 }
	call("FIRE::START_SCRIPT_FIRE", "v3,f32,u64,f32,i32->i32", p[1], p[2], p[3], 25, 0, 1, 0)
end
local HOTTER = { { { 1, 0.80, 0.42 }, 0.22, 0.45 }, { { 0.95, 0.36, 0.07 }, 0.9, 0.62 }, { { 0.42, 0.055, 0.02 }, 2.6, 0.75 } }
local function lay(p, n, dir, wide, long, secs, a, rgb)
	local o = Fx.marks.put(p, n, dir, wide * 2.1, long * 2.3, secs, a, rgb)
	if o and secs > 5 then
		X.scars[#X.scars + 1] = o
		if #X.scars > 480 then table.remove(X.scars, 1).die = 0 end
	end
end
local function seam(p, n, dir, long, g, far, round)
	local soft, r = g.soft or not g.hard and not g.firm, 0.85 + 0.3 * math.random()
	local wide = (soft and CFG.char or CFG.groove) * r * (round or 1) + 0.0009 * far
	if soft then p = along(p, cross(n, dir), wide * 0.5 * (math.random() - 0.5)) end
	lay(p, n, dir, wide * 2.6, long + wide, CFG.scar, soft and 0.34 or 0.26, X.burnt)
	lay(p, n, dir, wide, long, CFG.scar * (0.85 + 0.15 * math.random()), soft and 0.72 or 0.85, { 0.03, 0.026, 0.024 })
	for i = 3, soft and 2 or 1, -1 do
		local q = HOTTER[i]
		lay(p, n, dir, wide * q[3] * (soft and 0.55 or 1), long, q[2] * (soft and 0.5 or 1) * (0.85 + 0.3 * math.random()), soft and 0.6 or 0.95, q[1])
	end
	X.hot[#X.hot + 1] = { p = along(p, n, 0.12), t = now(), s = soft and 0.45 or 1 }
	while #X.hot > 40 do table.remove(X.hot, 1) end
end
local function scorch(o, t)
	local m, p, n = X.mark, o.p, o.n
	if o.far > 140 then X.mark = nil; return end
	if not X.ground or t > (X.groundT or 0) or len(minus(p, X.groundP)) > 2.5 then
		X.groundT, X.groundP = t + 0.3, p
		X.ground = n[3] < 0.6 and { hard = true } or Fx.marks.ground(p, n)
	end
	local g = X.ground
	if g.wet then X.mark = nil; return end
	fire(p, t, g.burns and 12 or 6)
	if n[3] < 0.6 and t > (X.shotT or 0) and (not X.shotP or len(minus(p, X.shotP)) > 1.2) then
		X.shotT, X.shotP = t + 0.2, p
		if L.panes.pane(along(p, o.dir, -0.5), along(p, o.dir, 0.4)) then X.shot(o) end
	end
	if not m or dot(m.n, n) < 0.8 or len(minus(p, m.p)) > 7 then X.mark = { p = p, n = n, t = t, rest = 0, run = 0 }; return end
	local d = minus(p, m.p)
	local h = dot(d, n)
	if math.abs(h) > 0.4 + 0.1 * len(d) then X.mark = { p = p, n = n, t = t, rest = 0, run = 0 }; return end
	d, m.p = along(d, n, -h), along(m.p, n, h)
	local l = len(d)
	local step = 0.14 + 0.008 * o.far
	if l < step then
		if t - m.t > 0.3 and m.rest < 4 then
			m.t, m.rest = t, m.rest + 1
			local a = math.random() * 6.28
			local u, v = Fx.plane(n)
			seam(p, n, along(scale(u, math.cos(a)), v, math.sin(a)), 0.05 + 0.03 * m.rest, g, o.far, 1 + 0.35 * m.rest)
		end
		return
	end
	if t < (m.next or 0) then return end
	m.next = t + 0.04
	d = scale(d, 1 / l)
	local s = l < 2.4 and l or l / math.ceil(l / 2.4)
	for _ = 1, 3 do
		if l < s * 0.99 then break end
		seam(along(m.p, d, s * 0.5), n, d, s, g, o.far)
		m.p = along(m.p, d, s)
		fire(m.p, t, g.burns and 12 or 6)
		l, m.run = l - s, m.run + s
	end
	if m.run > 0.7 and o.far < 90 then
		m.run = 0
		local at_ = m.p
		for i = 1, 3 do Fx.after(0.3 * i, function() dust(along(at_, n, 0.08 + 0.1 * i), 0.26 + 0.06 * i, 0.18, 0.2 - 0.04 * i) end) end
	end
	m.n, m.t, m.rest = n, t, 0
end
X.burn = function(o, dt, t)
	local e = o.e
	if e == E.me() or Hit.mine[e] and not o.load or E.made[e] or not exists(e) then return end
	local k = Hit.sort(e, o.load) or { kind = "obj", mass = 4000, r = 2, firm = true }
	local h = X.heat[e]
	if not h then
		h = { s = 0, k = k, need = k.kind == "car" and CFG.car * clamp(math.sqrt(k.mass / 1500), 0.7, 1.8) * (k.air and 0.7 or 1) or CFG.ped, dead = k.kind ~= "obj" and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true }
		X.heat[e] = h
		X.hits = (X.hits or 0) + 1
		if X.hits <= 24 then X.say("on a %s of %.0f kg, %.0f m away%s", k.kind, k.mass, o.far, h.dead and ", dead already" or "") end
	end
	h.t = t
	if o.load then
		if h.his == nil then h.his = k.kind == "ped" and not Hit.street(e) or k.kind == "car" and Hit.saint(e) end
		if h.his then return end
	end
	if o.soft and k.kind ~= "ped" then
		if not h.lit then h.lit = true; ignite(e, 25) end
		return
	end
	-- Only heat accumulation and cut depth scale. Keep physical time,
	-- grab combos and the order of precision hits independent of power.
	if not o.load and not o.held then dt *= X.power or 1 end
	h.s = h.s + dt
	if k.kind == "ped" then onPed(h, o, dt, t)
	elseif k.kind == "car" then if h.dead then onWreck(h, o, t) else onCar(h, o, dt, t) end
	else onThing(h, o, dt, t) end
end
local function strike(o, dt)
	local t = now()
	X.last = o
	local what = o.wet and "wet" or o.none and "none" or o.e and Hit.sort(o.e, o.load) and (Hit.sort(o.e, o.load).kind) or "map"
	X.what = what
	X.burns = what ~= "none" and what ~= "wet"
	if what ~= "map" and what ~= "ped" then X.mark = nil end
	if what == "none" then return end
	local near = o.far < 130
	if near and t > (X.smokeT or 0) then
		if o.wet then
			X.smokeT = t + 0.05
			dust(along(o.p, { 0, 0, 1 }, 0.2), 1 + 0.7 * math.random(), 1, 0.5)
			if math.random() < 0.08 then Fx.puff("exp_grd_fire_hydrant_jet_mist", o.p, 0.35, 0.5) end
		else
			X.smokeT = t + 0.075
			dust(along(o.p, o.n, 0.12), 0.32 + 0.25 * math.random() + 0.004 * o.far, 0.13, 0.3)
		end
	end
	if what == "map" and not o.e then scorch(o, t) end
	if o.before then X.burn(o.before, dt, t) end
	if o.e then
		X.burn(o, dt, t)
		if what == "map" and not o.load then scorch(o, t) end
		if what == "ped" then
			local a = along(o.p, o.dir, 0.05)
			local q, n, _, e = ray(a, along(a, o.dir, 60), THROUGH, o.e)
			e = owner(e)
			local b = q and { p = q, n = unit(n, { 0, 0, 1 }), dir = o.dir, e = e, far = len(minus(q, L.p)), soft = true }
			if o.load then X.mark = nil elseif b and e and e ~= o.e and e ~= E.me() then X.burn(b, dt, t); X.mark = nil elseif b then scorch(b, t) else X.mark = nil end
		end
	end
	if t > (X.scareT or 0) then X.scareT = t + 1.4; L.crowd.event("burn", o.p); L.crowd.event("glow", L.p) end
end
return { strike = strike, douse = douse }
end

end)()
-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local ray, Hit, len, minus, call, exists, Near, along, coords, dot = E.ray, E.Hit, E.len, E.minus, E.call, E.exists, E.Near, E.along, E.coords, E.dot
local scale, clamp, now, unit, L, loopStop, sound, log, S = E.scale, E.clamp, E.now, E.unit, E.L, E.loopStop, E.sound, E.log, E.S
local loopStart, rumble, mix, ease, smooth, Cam, cross = E.loopStart, E.rumble, E.mix, E.ease, E.smooth, E.Cam, E.cross
local note, BTN, shake = E.note, E.BTN, E.shake

local CFG = E.CFG.laser
local Tube = bundled_tube(E)
local X = { burnt = { 0.05, 0.035, 0.028 }, lit = 0, k = 0, heat = {}, hot = {}, scars = {}, fires = {}, kx = 1, ky = 1, aspect = 16 / 9, boomT = -9, outT = -9, picT = 0, tries = 0, near = {}, deaf = {}, saints = {} }

local THROUGH = 95
local function sees(a, b, flags)
	flags = flags or THROUGH
	local q, n, far, e = ray(a, b, flags)
	for _ = 1, 3 do
		if not (q and e and (E.made[e] or Hit.mine[e] and not (X.open and L.singe.has(e)) or e == E.me())) then break end
		q, n, far, e = ray(a, b, flags, e)
	end
	return q, n, q and len(minus(q, a)) or nil, e
end
local function owner(e)
	if not e or call("ENTITY::IS_ENTITY_A_PED", "h->b", e) ~= true or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) ~= true then return e end
	local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", e, false)
	return car and exists(car) and car or e
end
X.sees, X.owner, X.THROUGH, X.Tube = sees, owner, THROUGH, Tube
local beam, burn = bundled_beam(E, X), bundled_burn(E, X)
local pictures, lens, eyes, draw = beam.pictures, beam.lens, beam.eyes, beam.draw
local strike, douse = burn.strike, burn.douse
X.pictures, X.lens, X.spot, X.strip, X.at = pictures, lens, beam.sprite, beam.strip, beam.at
local sx = buffer.create(16)

local LOOK = { { 1, 30, 34 }, { 2, 60, 70 }, { 1, 90, 36 }, { 2, 170, 70 }, { 1, 155, 40 }, { 1, 250, 60 }, { 2, 310, 80 }, { 1, 0, 24 }, { 2, 0, 32 } }
local function around(cam, t, foot)
	if X.scanFoot ~= foot then
		X.scanFoot,X.near,X.nearT,X.turn = foot,{},nil,nil
	end
	if t < (X.nearT or 0) then return end
	X.nearT, X.turn = t + 0.03, (X.turn or 0) % #LOOK + 1
	local q, o = LOOK[X.turn], X.last
	if q[2] == 0 and (not o or o.none) then X.near[X.turn] = nil; return end
	local list = {}
	for _, e in ipairs(Near.list(q[2] == 0 and o.p or along(cam.p, cam.f, q[2]), q[3], q[1])) do
		local k = Hit.sort(e)
		local p = k and k.kind ~= "obj" and coords(e)
		if p then
			local d = minus(p, cam.p)
			local z = dot(d, cam.f)
			if z > 0 then list[#list + 1] = { len(minus(d, scale(cam.f, z))) / math.max(z, 1), e } end
		end
	end
	table.sort(list, function(u, v) return u[1] < v[1] end)
	local near = {}
	for i = 1, math.min(#list, foot and 8 or 24) do near[i] = list[i][2] end
	X.near[X.turn] = near
end
local function pick(cam, a, far)
	local best, who, where, z_, off_ = nil, nil, nil, nil, nil
	local seen = {}
	for i = 1, #LOOK do
		for _, e in ipairs(X.near[i] or {}) do
			local k, p = not seen[e] and Hit.sort(e), nil
			seen[e] = true
			if k then p = coords(e) end
			if p then
				local dead = k.kind == "ped" and X.heat[e] and X.heat[e].dead
				local d = minus(p, a)
				local z = dot(d, cam.f)
				if z > 1 and z < CFG.range then
					local his = k.story or k.kind == "car" and Hit.saint(e)
					local w = minus(d, scale(cam.f, z))
					local off, on
					local small = k.kind == "ped" and k.mass < 15
					if dead then on, off = p, len(w) - 0.35
					elseif k.kind == "ped" then
						local up, r = clamp(-w[3], small and -0.15 or -0.75, small and 0.15 or 0.68), small and 0.15 or 0.24
						local x = { -w[1], -w[2], -w[3] - up }
						on = along({ p[1], p[2], p[3] + up }, x, math.min(1, r / math.max(len(x), 0.01)))
						off = len(x) - r
					else
						local r = 0.55 * math.min(k.r, 6)
						on = along(p, w, -math.min(1, r / math.max(len(w), 0.01)))
						off = len({ w[1], w[2], w[3] * 1.7 }) - r
					end
					off = math.deg(math.atan2(math.max(0, off), z))
					if off <= 0 then on = along(a, cam.f, z) end
					if off < ((dead or his) and 0.001 or small and 0.35 or X.lock == e and CFG.lose or CFG.grip) and z < far + (k.kind == "ped" and 1 or k.r) then
						local s = off * 40 + z * (off > 0 and 0.05 or 1) + (off > 0 and 400 or 0) - (X.lock == e and 3 or 0)
						if not best or s < best then best, who, where, z_, off_ = s, e, on, z, off end
					end
				end
			end
		end
	end
	return who, where, z_, off_
end
-- Foot aim has no flight lock or smoothing. Recover a missed collider only
-- along the current reticle, using live poses even between population scans.
local body = {
	{"SKEL_Pelvis","SKEL_Neck0",.22}, {"SKEL_Head","SKEL_Head",.145},
	{"SKEL_L_UpperArm","SKEL_L_Forearm",.105}, {"SKEL_R_UpperArm","SKEL_R_Forearm",.105},
	{"SKEL_L_Forearm","SKEL_L_Hand",.09}, {"SKEL_R_Forearm","SKEL_R_Hand",.09},
	{"SKEL_L_Thigh","SKEL_L_Calf",.13}, {"SKEL_R_Thigh","SKEL_R_Calf",.13},
	{"SKEL_L_Calf","SKEL_L_Foot",.105}, {"SKEL_R_Calf","SKEL_R_Foot",.105},
}
local function pedDepth(e, p, a, f)
	local bones, best = {}, nil
	for _, part in ipairs(body) do
		local i, j, radius = part[1], part[2], part[3]
		bones[i] = bones[i] or E.bone(e,i)
		bones[j] = bones[j] or E.bone(e,j)
		local u, v = bones[i], bones[j]
		if u and v and len(minus(u,p)) < 2 and len(minus(v,p)) < 2 and (i == j or len(minus(u,v)) > .04) then
			local d, w = minus(v,u), minus(u,a)
			local side = along(d,f,-dot(d,f))
			local s = clamp(-dot(w,side)/math.max(1e-8,dot(side,side)),0,1)
			local delta = along(w,d,s)
			local z = dot(delta,f)
			local b = along(delta,f,-z)
			local r2 = radius*radius - dot(b,b)
			if r2 >= 0 then best = math.min(best or math.huge,z-math.sqrt(r2)) end
		end
	end
	return best
end
local function carDepth(e,k,a,f)
	if not k.lo or not k.hi then return end
	local b = along(a,f,10)
	local u = {call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS","h,v3->v3",e,a[1],a[2],a[3])}
	local v = {call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS","h,v3->v3",e,b[1],b[2],b[3])}
	local enter, leave = 0, CFG.range
	for i=1,3 do
		if not u[i] or not v[i] then return end
		local d = (v[i]-u[i])*.1
		-- Trim the outer envelope to avoid locking onto empty corners.
		local margin = (k.hi[i]-k.lo[i])*(i==3 and .10 or .055)
		local lo,hi = k.lo[i]+margin,k.hi[i]-margin
		if math.abs(d)<1e-6 then
			if u[i]<lo or u[i]>hi then return end
		else
			local x,y = (lo-u[i])/d,(hi-u[i])/d
			enter,leave = math.max(enter,math.min(x,y)),math.min(leave,math.max(x,y))
			if enter>leave then return end
		end
	end
	return enter
end
local function footProbe(a,f,limit,first,t)
	around({p=a,f=f},t,true)
	local seen, best, target, kind = {},limit,nil,nil
	for i=1,#LOOK do
		for _,e in ipairs(X.near[i] or {}) do
			if e == first or seen[e] then continue end
			seen[e] = true
			local k = Hit.sort(e)
			if not k or k.story or (k.kind~="ped" and k.kind~="car") or not exists(e) then continue end
			local p = coords(e)
			if not p then continue end
			local delta = minus(p,a)
			local z = dot(delta,f)
			local r = k.kind=="ped" and 1.45 or k.r+0.6
			if z<5 or z-r>=best or len(along(delta,f,-z))>r then continue end
			local depth
			if k.kind=="ped" then
				depth = pedDepth(e,p,a,f)
			elseif not Hit.saint(e) then
				depth = carDepth(e,k,a,f)
			end
			if depth and depth>0 and depth<best then best,target,kind = depth,e,k.kind end
		end
	end
	if not target then return end
	-- A shorter probe can return the real surface even if the long ray
	-- missed. Never extend the test past the first solid hit.
	local start = math.max(0,best-4)
	local q,n,d,e = sees(along(a,f,start),along(a,f,math.min(limit,best+3)))
	e = owner(e)
	if q and e==target then return q,n,start+d,e,kind,"probe" end
	if q and start+d<=best then return end
	return along(a,f,best),scale(f,-1),best,target,kind,"shape"
end

local function aim(cam, eye, dt, face)
	local t = now()
	local v = L.seize.face(cam)
	if not v and L.footCast and L.seize.o then
		X.off_=0; local p=along(eye,face,.1)
		return {p=p,dir=face,far=.1,want=p,none=true}
	end
	if v then
		local dir = unit(minus(v.p, eye), face)
		X.off_, X.lock, X.glide = math.deg(math.acos(clamp(dot(face, dir), -1, 1))), nil, nil
		local p = v.through and along(v.p, dir, v.through) or v.p
		return { p = p, n = scale(dir, -1), dir = dir, far = len(minus(p, eye)), want = v.p, none = true, held = true, face = v.p }
	end
	-- The reticle chooses the destination on foot. Never let an ambient glance
	-- steer it, even while the neck is still catching up to a mouse flick.
	local free = L.footCast and not L.on
	if not free then
		around(cam, t)
	end
	local anchor = free and {L.p[1],L.p[2],eye[3]} or eye
	-- When the camera is in front, its forward vector points through the player. Use the outward ray.
	local frontView = free and dot(minus(cam.p, L.p), L.f) > 0
	local view = frontView and scale(cam.f, -1) or cam.f
	local a = along(cam.p, view, math.max(0, dot(minus(anchor, cam.p), view)) + (free and 0.05 or 0.35))
	X.open = E.H() ~= nil
	local q, n, far, e = sees(a, along(a, view, CFG.range))
	e = owner(e)
	if X.open and not L.singe.has(e) then
		local who, where, z = L.singe.meets(a, view)
		if who and z < (far or 1e9) then q, n, far, e = where, scale(view, -1), z, who else X.open = false end
	end
	local recovered, method
	if free and not X.open and (not far or far>5) then
		local rp,rn,rd,re,kind,via = footProbe(a,view,far or CFG.range,e,t)
		if re then
			q,n,far,e = rp,rn,rd,re
			recovered,method = kind,via
		end
	end
	local p = q or along(a, view, CFG.range)
	far = far or CFG.range
	if not free and not X.open and not (e and Hit.sort(e) and Hit.sort(e).kind ~= "obj") then
		local who, where, z, off = pick(cam, a, far)
		if who and off > 0 then
			local _, _, l, on = sees(a, where)
			if l and not on and l < len(minus(where, a)) - 1.5 then who = nil end
		end
		if who and (off == 0 or not e or z < far) then p, n, e = where, scale(view, -1), who end
	end
	if not free and len(minus(p, eye)) < 1.2 then p = along(eye, view, 1.2) end
	local dir = unit(minus(p, eye), view)
	local want, aimed = p, e
	if free then
		X.glide, X.softT, X.lock = nil, nil, nil
		X.off_ = math.deg(math.acos(clamp(dot(face, dir), -1, 1)))
	else
		local x, y, g = dot(dir, cam.r), dot(dir, cam.u), X.glide
		if (aimed or 0) ~= (X.lock or 0) then X.softT = t end
		local soft = 1 - smooth(clamp((t - (X.softT or -9) - 0.3) / 0.3, 0, 1))
		if not g or dot(dir, cam.f) < 0.2 then g = { x, y, 0, 0 }; X.glide = g end
		local w = CFG.glide + (CFG.glide_soft - CFG.glide) * soft
		local e0 = math.exp(-w * dt)
		for i, goal in ipairs({ x, y }) do
			local d = g[i] - goal
			local s = (g[i + 2] + w * d) * dt
			g[i + 2], g[i] = (g[i + 2] - w * s) * e0, goal + (d + s) * e0
		end
		dir = unit(along(along(scale(cam.f, math.sqrt(math.max(0.04, 1 - g[1] ^ 2 - g[2] ^ 2))), cam.r, g[1]), cam.u, g[2]))
		if (g[1] - x) ^ 2 + (g[2] - y) ^ 2 < 0.004 ^ 2 then X.softT = nil; p = along(eye, dir, dot(minus(p, eye), dir))
		else
			local b = along(eye, dir, 0.2)
			q, n, far, e = sees(b, along(b, dir, CFG.range))
			e = owner(e)
			p = q or along(b, dir, CFG.range)
			local k = aimed and e ~= aimed and Hit.sort(aimed, X.open)
			local z = k and dot(minus(want, eye), dir) or 0
			if z > 0 and len(minus(p, eye)) > z - 1 and len(minus(along(eye, dir, z), want)) < (k.kind == "ped" and 0.35 or 0.5 * math.min(k.r, 6)) then p, n, e = along(eye, dir, z), scale(dir, -1), aimed end
		end
		local off = math.deg(math.acos(clamp(dot(face, dir), -1, 1)))
		X.off_ = off
		local most = X.socket()
		if off > most then
			local side = unit(minus(dir, scale(face, dot(face, dir))), cam.r)
			local w = math.rad(most)
			dir = unit(along(scale(face, math.cos(w)), side, math.sin(w)))
			local b = along(eye, dir, 0.2)
			q, n, far, e = sees(b, along(b, dir, CFG.range))
			e = owner(e)
			p = q or along(b, dir, CFG.range)
		end
		X.lock = aimed
	end
	local o = { p = p, n = (q or e) and unit(n or scale(dir, -1), { 0, 0, 1 }) or nil, e = e, dir = dir, none = not q and not e, front = frontView, ready = not frontView or dot(face, dir) >= math.cos(math.rad(22)) }
	o.free = free
	buffer.fill(sx, 0, 0)
	if call("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", o.p[1], o.p[2], math.max(o.p[3], 0) + 1, sx) == true then
		local z = buffer.readf32(sx, 0)
		if o.p[3] < z - 0.05 and eye[3] > z + 0.1 and not e then
			o.p, o.n, o.e, o.none, o.wet = along(eye, dir, (eye[3] - z) / math.max(-dir[3], 1e-3)), { 0, 0, 1 }, nil, false, true
		elseif o.n and not o.e and o.n[3] > 0.7 and o.p[3] < z + 0.05 and eye[3] > z + 0.1 then o.n, o.wet = { 0, 0, 1 }, true end
	end
	if o.none and dir[3] < -0.003 and eye[3] / -dir[3] < 4000 and eye[3] > 0.1 then
		o.p, o.n, o.none, o.wet = along(eye, dir, eye[3] / -dir[3]), { 0, 0, 1 }, false, true
	end
	o.far = len(minus(o.p, eye))
	-- Check real cover between eyes and target, including close walls.
	local from = along(eye, dir, free and 0.035 or 0.3)
	local bq, bn, _, be
	if not free or o.far > 0.095 then
		bq, bn, _, be = sees(from, free and along(eye, dir, o.far - 0.045) or along(from, dir, math.max(0.1, o.far - 0.8)))
	end
	be = owner(be)
	if free and bq and be and be ~= e then
		o.p, o.n, o.e, o.none, o.wet, o.far = bq, unit(bn, scale(dir,-1)), be, false, nil, len(minus(bq,eye))
	elseif bq and be and be ~= e then o.before = { p = bq, n = unit(bn, scale(dir, -1)), e = be, dir = dir, far = len(minus(bq, eye)) } end
	if bq and not be then o.p, o.n, o.e, o.none, o.wet, o.far = bq, unit(bn, scale(dir, -1)), nil, false, nil, len(minus(bq, eye)) end
	if recovered and o.e==e and o.ready and t >= (X.rangeLogT or 0) then
		X.rangeLogT=t+1
		log(string.format("aim14: on foot, %s %s %.1f m",method,recovered,o.far))
	end
	o.want = want
	if X.open then
		if L.singe.has(o.e) then o.load = true end
		if o.before and L.singe.has(be) then o.before.load = true end
		X.open = false
	end
	return o
end

local function may() return (L.rights.may("eyes")) end
X.stop = function(why, still)
	X.shotP = nil
	local o = X.o
	if not o then return end
	X.o = nil
	if o.charge then L.seize.lost() end
	for _, x in ipairs({ "rise", "hum", "beam", "burn", "steam" }) do loopStop(o[x]); o[x] = nil end
	if o.on then
		X.outT = now()
		if not still then sound("cool", 0.9, L.p) end
		X.n = (X.n or 0) + 1
		if o.followN and (X.followLogs or 0) < 25 then
			X.followLogs = (X.followLogs or 0) + 1
			log(string.format("aim13: on foot, head offset %.1f deg, over 20 deg %d/%d samples, look resets %d",o.followErr/o.followN,o.outside or 0,o.followN,o.clears or 0))
		end
		if X.n <= 8 then log(string.format("eyes: %.1f s, %d sprites at most, %s, %s, the face %.0f deg off the look%s", now() - o.on, X.most or 0, Tube.made and "a beam in the world" or "no beam, only its light", X.ready and "the glow drawn" or "without pictures", (o.sum or 0) / math.max(o.n or 0, 1), why and ", ended by " .. why or "")) end
	end
	X.mark, X.lock, X.ground, X.glide = nil, nil, nil, nil
end
X.off = function(why)
	X.was=nil
	Tube.off()
	X.stop("the end", why ~= "powers off")
	X.power,X.bloom,X.swell=1,1,1
	if why ~= "powers off" then
		for e in pairs(X.lits) do if exists(e) then call("FIRE::STOP_ENTITY_FIRE", "h,b,b->", e, false, false) end end
		X.lits = {}
	end
	douse(math.huge)
	X.lit, X.k, X.late, X.way, X.last, X.heat, X.hot, X.fires, X.near, X.outT = 0, 0, nil, nil, nil, {}, {}, {}, {}, -9
end
local function lights(cam)
	if not (L.on or L.footCast) or L.seize.spent() then return false end
	S.throw = nil
	X.power,X.bloom,X.swell=1,1,1
	X.o = { t0 = now(), hum = loopStart("glow", 1) }
	X.o.hum.level = 0.15
	X.o.charge = L.seize.face(cam) and L.seize.scares() or nil
	if X.o.charge then X.o.rise = loopStart("charge", 1.1); X.o.rise.level = 0.05 end
	X.lock, X.glide, X.way, X.outT = nil, nil, nil, -9
	X.halo, X.open, X.eyeT, X.veil = nil, nil, nil, nil
	sound("ignite", 0.9, L.p)
	rumble(0.1, 0.18)
	return true
end
X.steer = function(cam, dt)
	local h = L.hero
	if X.o and h then
		local c = X.way or h.dir
		local a = math.acos(clamp(dot(c, cam.f), -1, 1))
		if a > CFG.free then c = unit(mix(c, cam.f, ease(4, dt) * clamp((a - CFG.free) / 0.4, 0, 1)), c) end
		X.way, X.wayK = c, 1
		return c
	elseif X.way then
		X.wayK = X.wayK - dt / 0.5
		if X.wayK <= 0 or not h then X.way = nil; return cam.f end
		return unit(mix(cam.f, X.way, smooth(X.wayK)), cam.f)
	end
	return cam.f
end

X.weigh = function(cam, dt)
	local w = X.look
	local on = X.o ~= nil and L.on and Cam.id ~= nil and CFG.trail > 0
	if not w and not on or Cam.id == nil then X.look = nil; return cam end
	local pitch, yaw = cam.rot[1], cam.rot[3]
	if not w then w = { yaw = yaw, pitch = pitch, vy = 0, vp = 0 }; X.look = w end
	w.out = not on and (w.out or now()) or nil
	local left = on and 1 or 1 - (now() - w.out) / 0.3
	local most, k = math.rad(CFG.trail) * math.max(left, 0), on and CFG.weight or 14
	local dy, dp = E.wrap(yaw - w.yaw), pitch - w.pitch
	if left <= 0 then X.look = nil; return cam end
	w.vy = w.vy + (dy * k - w.vy) * ease(28, dt)
	w.vp = w.vp + (dp * k - w.vp) * ease(28, dt)
	dy, dp = E.wrap(dy - w.vy * dt), dp - w.vp * dt
	w.yaw, w.pitch = E.wrap(yaw - clamp(dy, -most, most)), clamp(pitch - clamp(dp, -most, most), -1.45, 1.45)
	local cy, sy_, cp, sp = math.cos(w.yaw), math.sin(w.yaw), math.cos(w.pitch), math.sin(w.pitch)
	local f, r = { -sy_ * cp, cy * cp, sp }, { cy, sy_, 0 }
	local u = cross(r, f)
	local d = minus(cam.p, L.p)
	return { p = along(along(along(L.p, f, dot(d, cam.f)), r, dot(d, cam.r)), u, dot(d, cam.u)), f = f, r = r, u = u, rot = { w.pitch, cam.rot[2], w.yaw }, fov = cam.fov }
end
X.neck = function(p, free, eye, t)
	if CFG.neck <= 0 then return end
	if not X.necked then X.necked = true; note("eyes: the neck is asked to follow") end
	local ped = E.me()
	if free then
		local o = X.o
		-- Reuse the native neck solver. Clear only the competing look task
		-- on entry, or if a new distraction persists while facing forward.
		local dir = unit(minus(p, eye), L.f)
		local sideways = X.off_ > 20 and dot(dir,L.f) > 0.60
		o.awaySince = sideways and (o.awaySince or t) or nil
		if o.tracking ~= ped or (o.awaySince and t-o.awaySince > 0.22 and t >= o.nextClear) then
			call("TASK::TASK_CLEAR_LOOK_AT", "h->", ped)
			o.tracking, o.nextClear, o.awaySince = ped, t + 0.65, nil
			o.clears = (o.clears or 0) + 1
		end
		-- A point on the same line avoids extremes of distance in the IK solver.
		p = along(eye, dir, 6)
		if t - o.t0 > 0.25 then
			o.followN = (o.followN or 0) + 1
			o.followErr = (o.followErr or 0) + X.off_
			if X.off_ > 20 then o.outside = (o.outside or 0) + 1 end
		end
	end
	call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", ped, 1, E.nobody, 0, p[1], p[2], p[3], 0, free and 45 or 200, free and 110 or 300)
end
X.lies = function(lean, f)
	if X.lit <= 0 then return lean end
	local up = math.asin(clamp(f[3], -1, 1))
	return lean + (clamp(lean, math.rad(76 - CFG.nose) - up, math.rad(76 + CFG.nose) - up) - lean) * smooth(X.lit)
end
X.socket = function()
	return L.hero and CFG.socket_fast or CFG.socket
end
X.level = function(f, was)
	local lean = math.deg(L.a[1])
	local x = clamp((math.deg(math.asin(clamp(f[3], -1, 1))) + lean + 60) / 12, 0, 10)
	local i = was and tonumber(string.match(was, "^look(%d+)$"))
	return "look" .. tostring(i and math.abs(x - i) < 0.62 and i or math.floor(x + 0.5))
end

-- Normal beam grows over 1.4s of sustained firing. A face grab has its own
-- timeline, and the release tail cannot keep building power.
local function laserRamp(o,t,down)
 if o.charge then return 0,1,1 end
 if down then o.ramp=smooth((t-o.t0-CFG.light)/1.4) end
 local u=o.ramp or 0
 return u,.58+1.57*u,.60+1.18*u
end
X.tick = function(cam, dt, full)
	pictures()
	local t, b, o = now(), BTN.eyes, X.o
	if not L.hero then X.way = nil end
	douse(t - 14)
	if b.hit and full ~= true then X.late = t end
	if o then
		local age, wait = t - o.t0, nil
		if not (L.on or L.footCast) or not may() then X.stop("the body"); wait, X.wait = b.down and t or nil, t + 0.5
		elseif full then X.stop("the hands"); if full ~= true then wait = b.down and t or nil end
		elseif o.charge and (not b.down and L.seize.k() < 1 or not L.seize.face(cam)) then X.stop("not after all")
		elseif not b.down and age > CFG.light + CFG.least then X.stop() end
		X.late = wait
	elseif X.late then
		if full == true then X.late = nil
		elseif full then X.late = b.down and t or X.late
		elseif t > (X.wait or 0) and may() and lights(cam) then X.late = nil
		elseif b.down then X.late = t
		elseif t - X.late > 0.35 then X.late = nil end
	end
	o = X.o
	if not o and X.lit <= 0 and X.k <= 0 and #X.hot == 0 then
		X.was = nil
		Tube.off()
		if t > (X.sweepT or 0) then X.sweepT = t + 3; for e, h in pairs(X.heat) do if t - h.t > 6 and not h.held or not exists(e) then X.heat[e] = nil end end; for e in pairs(X.lits) do if not exists(e) then X.lits[e] = nil end end end
		return
	end
	local frame = call("MISC::GET_FRAME_COUNT", "->i32")
	lens(cam, dt)
	local eye = eyes(frame)
	if not eye then X.off(); return end
	if o then
		local age = t - o.t0
		local full_ = o.charge or CFG.light
		local u,power,width=laserRamp(o,t,b.down)
		X.power,X.bloom=power,o.charge and 1 or .65+.90*u
		X.lit = o.charge and not o.on and clamp(0.12 + 0.88 * (age / full_) ^ 1.6, 0, 1) or math.max(X.lit, smooth(age / CFG.light) * (o.charge and 1 or .65+.35*u))
		X.gather = o.charge and not o.on and age / full_ or 0
		X.swell = o.charge and 0.5 + 1.1 * L.seize.k() or width
		if o.rise then o.rise.level = o.on and 0 or 0.1 + 0.9 * X.gather ^ 1.5 end
		if o.hum then o.hum.level = 0.15 + (o.charge and 0.85 or .5+.3*u) * X.lit end
		if X.gather > 0 and t > (o.buzz or 0) then o.buzz = t + 0.1; rumble(0.12, 0.05 + 0.3 * X.gather) end
		if age >= full_ and not o.on then
			o.on = t
			o.beam, o.burn, o.steam = loopStart("beam", 1), loopStart("burn", 1), loopStart("steam", 1)
			shake(0.35)
			rumble(0.12, 0.6)
			Cam.kick = math.max(Cam.kick or 0, 1.5)
		end
		Cam.aimed, Cam.eye = true, minus(eye.mid, L.p)
		local hit = aim(cam, eye.mid, dt, eye.face)
		X.neck(hit.want, hit.free, eye.mid, t)
		o.sum, o.n = (o.sum or 0) + X.off_, (o.n or 0) + 1
		if o.on and (hit.free or hit.held and L.footCast or X.k > 0 or X.off_ < X.socket() + 25) and (not hit.front or hit.ready) then
			X.k = clamp(X.k + dt / 0.05, 0, 1)
			strike(hit, dt)
			local gone = hit.held and L.seize.burns(dt, o.charge ~= nil)
			o.beam.level, o.burn.at, o.steam.at = hit.held and 0.6 + 0.5 * L.seize.k() or .62+.38*u, hit.face or hit.p, hit.face or hit.p
			o.burn.level = math.max(0.05, X.burns and clamp(1.1 - hit.far / 70, 0.1, 0.9) or 0.05)
			o.steam.level = math.max(0.05, hit.wet and clamp(1.1 - hit.far / 70, 0.1, 1) or 0.05)
			if not hit.held and not o.charge then
				o.burn.level *= .65+.45*u
				if u>=1 and not o.fullBeam then
					o.fullBeam=true
					rumble(.15,.52)
					if (X.fullNotes or 0)<6 then X.fullNotes=(X.fullNotes or 0)+1;log("laser1: full power") end
				end
			end
			if hit.held then o.burn.level, o.steam.level = 0.45 + 0.45 * L.seize.k(), 0.25 + 0.6 * L.seize.k() end
			if t > (o.buzz or 0) then o.buzz = t + 0.1; rumble(0.14, X.burns and .16+.20*u or .09+.09*u) end
			if t - o.on < 0.3 and not L.footCast and not L.hero and not L.wall then L.move.push("eyes", along(L.v, hit.dir, -2.5 * dt)) end
			for _, w in ipairs({ L.wind or false, L.roar or false, L.roar and L.roar.also or false }) do if w then w.level = (w.level or 1) * 0.6 end end
			if gone then X.stop("the head"); X.late = nil end
		else
			X.last, X.burns = hit, false
			X.k = math.max(0, X.k - dt / 0.12)
			if o.on then o.beam.level, o.burn.level, o.steam.level = 0.9 * X.k, math.min(o.burn.level or 0, X.k), math.min(o.steam.level or 0, X.k) end
		end
	else
		X.power=1
		X.k = math.max(0, X.k - dt / 0.12)
		if X.last and dot(unit(minus(X.last.p, eye.mid), eye.face), eye.face) < 0.8 then X.k = 0 end
		X.lit, X.gather = math.max(0, X.lit - dt / 0.5), math.max(0, (X.gather or 0) - dt / 0.4)
	end
	for e, h in pairs(X.heat) do if h.t < t - 0.1 and not h.dead and not h.held then h.s = math.max(0, h.s - 0.15 * dt) end end
	if frame == nil or frame ~= X.frame then
		X.frame, X.count = frame, 0
		local latest = eyes(frame)
		if latest then eye = latest end
		draw(cam, eye, t)
		X.most = math.max(X.most or 0, X.count)
	end
end
return X
end
