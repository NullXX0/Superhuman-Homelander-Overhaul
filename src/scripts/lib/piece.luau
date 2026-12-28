-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt




return function(E)
local call, log, now, exists, coords, ray, SOLID, L = E.call, E.log, E.now, E.exists, E.coords, E.ray, E.SOLID, E.L
local len, dot, cross, unit, scale, plus, minus, along, mix = E.len, E.dot, E.cross, E.unit, E.scale, E.plus, E.minus, E.along, E.mix
local C = E.CFG.piece
local J, NOBODY = E.J, E.NOBODY
local X = { list = {}, n = 0, bad = 0, said = 0, bare = {}, strays = {} }
local DICT = J("cpl_part")
local PARTS = {
	["the left arm"] = { "arm_l", "SKEL_L_UpperArm", "SKEL_L_Forearm", "SKEL_L_Hand" }, ["the right arm"] = { "arm_r", "SKEL_R_UpperArm", "SKEL_R_Forearm", "SKEL_R_Hand" },
	["the left forearm"] = { "forearm_l", "SKEL_L_Forearm", "SKEL_L_Hand", "SKEL_L_Finger00" }, ["the right forearm"] = { "forearm_r", "SKEL_R_Forearm", "SKEL_R_Hand", "SKEL_R_Finger00" },
	["the left leg"] = { "leg_l", "SKEL_L_Thigh", "SKEL_L_Calf", "SKEL_L_Foot" }, ["the right leg"] = { "leg_r", "SKEL_R_Thigh", "SKEL_R_Calf", "SKEL_R_Foot" },
	["the left shin"] = { "shin_l", "SKEL_L_Calf", "SKEL_L_Foot", "SKEL_L_Toe0" }, ["the right shin"] = { "shin_r", "SKEL_R_Calf", "SKEL_R_Foot", "SKEL_R_Toe0" },
}
local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: a piece, " .. string.format(...)) end end
local function bone(e, n) local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0); return x and { x, y, z } end
local function points(e, p)
	local a, b, c = bone(e, p[2]), bone(e, p[3]), bone(e, p[4])
	return a and b and c and { a, b, c } or nil
end
local function long(q) return len(minus(q[2], q[1])) + len(minus(q[3], q[2])) end

local function axes(e)
	local x, y, z = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
	if not x then return nil end
	local sx, cx, sy, cy, sz, cz = math.sin(x), math.cos(x), math.sin(y), math.cos(y), math.sin(z), math.cos(z)
	return { { cz * cy - sz * sx * sy, sz * cy + cz * sx * sy, -cx * sy }, { -sz * cx, cz * cx, sx }, { cz * sy + sz * sx * cy, sz * sy - cz * sx * cy, cx * cy } }
end
local function inside(ax, v) return { dot(ax[1], v), dot(ax[2], v), dot(ax[3], v) } end
local function outside(ax, v) return along(along(scale(ax[1], v[1]), ax[2], v[2]), ax[3], v[3]) end
local function frame(q)
	local a = unit(minus(q[2], q[1]), { 0, 0, 1 })
	local w = minus(q[3], q[2])
	local b = along(w, a, -dot(w, a))
	if len(b) < 0.01 then b = math.abs(a[3]) < 0.8 and cross(a, { 0, 0, 1 }) or cross(a, { 1, 0, 0 }) end
	b = unit(b, { 1, 0, 0 })
	return { a, b, cross(a, b) }
end
local function turned(ax, w, by)
	local n, s, c = unit(w, { 0, 0, 1 }), math.sin(by), math.cos(by)
	local function one(v) return along(along(scale(v, c), cross(n, v), s), n, dot(n, v) * (1 - c)) end
	local a = unit(one(ax[1]), { 1, 0, 0 })
	local b = one(ax[2])
	b = unit(along(b, a, -dot(b, a)), { 0, 1, 0 })
	return { a, b, cross(a, b) }
end
local function put(c)
	local ax = c.ax
	E.setCoords(c.e, minus(c.p, outside(ax, c.heart)))
	E.setRotation(c.e, math.asin(E.clamp(ax[2][3], -1, 1)), math.atan2(-ax[1][3], ax[3][3]), math.atan2(-ax[2][1], ax[2][2]))
end

local function drop(c)
	if c.phase == "asked" and not c.e then X.strays[#X.strays + 1] = { at = c.at, model = c.model, of = c.of, t = now() } end
	c.phase = "gone"
	if c.coll then call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c.coll); c.coll = nil end
	if c.e and exists(c.e) then
		call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", c.e, false)
		E.delete(c.e)
	end
	local job = c.job
	c.job = nil
	if job then job.go(nil) end
end
local function fails(c, why)
	X.bad = X.bad + 1
	say("%s (%d)%s", why, X.bad, X.bad >= 2 and ": what is cut off only disappears, until the next start" or "")
	drop(c)
end
local function spare(e)
	for _, c in ipairs(X.list) do if c.of == e and not c.job and not c.used and c.phase ~= "gone" then return c end end
end
local function hidden(e)
	local p = coords(e)
	if not p then return nil end
	X.n = X.n + 1
	local x, y, low = p[1] + (X.n % 5 - 2) * 3, p[2] + (math.floor(X.n / 5) % 5 - 2) * 3, nil
	local from, deep = p[3] + 0.5, 250
	for _ = 1, 7 do
		local q = ray({ x, y, from }, { x, y, from - deep }, 1, e)
		if not q then break end
		low, from, deep = q[3], q[3] - 0.4, 70
	end
	return low and { x, y, low - 9 } or nil
end
local function room()
	local t, lies = now(), nil
	for _, c in ipairs(X.list) do if c.phase ~= "gone" and not c.job and not c.used and t - c.seen > 1.5 then return c end end
	for _, c in ipairs(X.list) do
		if c.phase == "lies" then
			if call("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", c.e) ~= true then return c end
			if not lies and len(minus(L.p, c.p)) > 25 then lies = c end
		end
	end
	return lies
end
X.want = function(e)
	local t = now()
	if not C.on or X.bad >= 2 or not E.CFG.sever.on or not L.sever.ready or X.bare[e] then return end
	local has = spare(e)
	if has then has.seen = t; return end
	if t < (X.askT or 0) then return end
	X.askT = t + 0.1
	if call("PED::IS_PED_HUMAN", "h->b", e) ~= true or not E.Hit.street(e) then return end
	if call("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", DICT) ~= true then call("STREAMING::REQUEST_ANIM_DICT", "u32->", DICT); return end
	if #X.list >= C.most then
		local c = room()
		if c then drop(c) end
		return
	end
	local model, at = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e), hidden(e)
	if not model or not at then return end
	if call("VISE::_CREATE_PED", "u64,v3,f32->i32", model, at[1], at[2], at[3], 0) ~= 1 then X.askT = t + 0.5; return end
	X.list[#X.list + 1] = { of = e, model = model, at = at, phase = "asked", t = t, t0 = t, seen = t }
end
local someone = buffer.create(16)
local function found(c)
	if call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", c.at[1], c.at[2], c.at[3], 2.4, true, true, someone, false, false, false, false) ~= true then return nil end
	local e = buffer.readstring(someone, 0, 16)
	if e == NOBODY or e == E.me() or e == c.of or E.made[e] or not exists(e) or call("ENTITY::GET_ENTITY_MODEL", "h->u64", e) ~= c.model then return nil end
	return e
end
local STEP = {}
STEP.asked = function(c, t)
	local e = found(c)
	if not e then
		if t - c.t > 4 then fails(c, "nobody came") end
		return
	end
	c.e = e
	E.made[e] = true
	call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
	call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, true)
	call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, false, false, false)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, false)
	call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", e, true)
	call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", e, 0xFFFF, false)
	call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, true)
	c.phase, c.t = "dress", t
	if exists(c.of) then
		local coll = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
		if type(coll) == "number" and coll > 0 then
			c.coll = coll
			c.asked = call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", c.of, coll) == true and call("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", coll) == true
		end
	end
end
STEP.dress = function(c, t)
	if c.asked then
		c.look = c.look or call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", c.coll)
		if c.look and call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", c.look) == true then
			local r = call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", c.e, c.look, false)
			c.worn = r ~= nil
			if not X.wore then X.wore = true; say("the clothes are put on, the game says %s", tostring(r)) end
		elseif t - c.t < 1.5 then return end
	end
	if not c.worn then
		X.bare[c.of] = true
		X.bares = (X.bares or 0) + 1
		say("their clothes cannot be had (%d in a row)", X.bares)
		if X.bares >= 5 then X.bad = 2 end
		drop(c)
		return
	end
	X.bares = 0
	c.phase, c.t = "ready", t
	say("a copy is ready after %.2f s, in their clothes", t - c.t0)
end
STEP.ready = function(c, t)
	local job = c.job
	if job and t - c.t > 0.1 then
		local q = points(c.e, job.part)
		if not q then drop(c); return end
		c.long, c.used, c.part = long(q), true, job.part
		E.rawPlay({ dict = DICT, clip = J(job.part[1]), loop = true, on = false }, 0, 0, c.e)
		call("PED::FORCE_PED_AI_AND_ANIMATION_UPDATE", "h,b,b->", c.e, false, false)
		c.phase, c.t = "shrinks", t
	elseif not job and (t - c.seen > 8 or not exists(c.of)) then drop(c) end
end
STEP.shrinks = function(c, t)
	local q, head, hip = points(c.e, c.job.part), bone(c.e, "SKEL_Head"), bone(c.e, "SKEL_Pelvis")
	local ax, at = axes(c.e), coords(c.e)
	local small, whole = head and hip and len(minus(head, hip)) or 9, q and long(q) or 0
	if not (q and ax and at and small < 0.12 and math.abs(whole - c.long) < 0.15 * c.long) then
		call("PED::FORCE_PED_AI_AND_ANIMATION_UPDATE", "h,b,b->", c.e, false, false)
		if t - c.t > 0.5 then fails(c, string.format("the clip does not do it: head to hip %.2f m, the part %.2f m instead of %.2f", small, whole, c.long)) end
		return
	end
	local f = frame(q)
	c.own = { inside(ax, f[1]), inside(ax, f[2]), inside(ax, f[3]) }
	c.way = inside(ax, unit(minus(q[3], q[1]), f[1]))
	c.heart = inside(ax, minus(scale(plus(plus(q[1], q[2]), q[3]), 1 / 3), at))
	c.root = inside(ax, minus(q[1], at))
	c.phase, c.t = "waits", t
	local job = c.job
	c.job = nil
	job.go(c)
end
STEP.waits = function(c, t) if t - c.t > 5 then drop(c) end end

X.takes = function(o, go)
	local part = PARTS[o.name]
	if not C.on or X.bad >= 2 or not part then return false end
	local c = spare(o.e)
	if not c then return false end
	c.job = { part = part, go = go, t = now() }
	return true
end
X.points = function(e, name) return PARTS[name] and points(e, PARTS[name]) end
X.drop = drop
X.falls = function(c, q, v, w)
	if not exists(c.e) then drop(c); return end
	local f, ax = frame(q), {}
	for i = 1, 3 do ax[i] = along(along(scale(f[1], c.own[1][i]), f[2], c.own[2][i]), f[3], c.own[3][i]) end
	c.ax, c.v, c.w = ax, v, w
	c.p = plus(q[1], outside(ax, minus(c.heart, c.root)))
	c.phase, c.t, c.hits, c.new = "falls", now(), 0, true
	call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", c.e, J("SCR_Torture"), 0, 1)
	put(c)
	say("it falls")
end
local function measured(c, t)
	if t - c.t < 0.08 then return end
	c.new = nil
	local q = points(c.e, c.part)
	if not q then return end
	local off = len(minus(scale(plus(plus(q[1], q[2]), q[3]), 1 / 3), c.p))
	local way = dot(unit(minus(q[3], q[1]), { 0, 0, 1 }), outside(c.ax, c.way))
	if off > 0.18 + 0.05 * len(c.v) or way < 0.7 then fails(c, string.format("it is not where it was put: %.2f m off, turned %.2f", off, way))
	else X.bad = 0; say("it falls as it should: %.2f m off, turned %.2f", off, way) end
end
STEP.falls = function(c, t, dt)
	if c.new then measured(c, t); if c.phase == "gone" then return end end
	if c.rest then
		local d = outside(c.ax, c.way)
		local flat = along(d, c.rest.n, -dot(d, c.rest.n))
		local to = len(flat) > 0.05 and unit(flat, { 1, 0, 0 }) or unit(cross(c.rest.n, { 0.3, 0.9, 0.1 }), { 1, 0, 0 })
		local k = 1 - math.exp(-14 * dt)
		local angle = math.acos(E.clamp(dot(d, to), -1, 1))
		if angle > 0.002 then c.ax = turned(c.ax, cross(d, to), angle * k) end
		c.p = mix(c.p, c.rest.p, k)
		put(c)
		if t - c.rest.t > 0.5 then c.phase, c.t, c.rest = "lies", t, nil end
		return
	end
	c.v = { c.v[1], c.v[2], c.v[3] - 9.81 * dt }
	local step = scale(c.v, dt)
	local far = len(step)
	local dir = unit(step, { 0, 0, -1 })
	if not c.up then
		c.up = true
		local g = ray(plus(c.p, { 0, 0, 0.5 }), minus(c.p, { 0, 0, C.thick }), SOLID, c.e)
		if g then c.p = { c.p[1], c.p[2], math.max(c.p[3], g[3] + C.thick) } end
	end
	if not c.wet and t > (c.wetT or 0) then
		c.wetT = t + 0.1
		local w = E.waterUnder({ c.p[1], c.p[2], c.p[3] + 1 })
		if w and w < 0 then c.wet = t; E.sound("splash", 0.25, c.p); E.Fx.puff("exp_grd_fire_hydrant_jet_mist", c.p, 0.3, 0.5) end
	end
	if c.wet then
		c.v = scale(c.v, math.exp(-3 * dt)); c.v[3] = math.max(c.v[3], -1.2)
		if t - c.wet > 6 then drop(c); return end
	end
	local q, n = ray(c.p, along(c.p, dir, far + C.thick), SOLID, c.e)
	if q then
		n = n or { 0, 0, 1 }
		local into = dot(c.v, n)
		c.hits = c.hits + 1
		c.p = along(q, n, C.thick)
		if into < -1.2 then E.sound("body", math.min(0.5, 0.12 + 0.05 * -into), c.p) end
		c.v = scale(along(c.v, n, -1.25 * into), 0.55)
		c.w = scale(c.w, 0.5)
		if n[3] > 0.6 and (into > -1.8 or c.hits >= 3) or c.hits >= 12 then c.rest = { p = along(q, n, C.thick), n = n, t = t } end
	else c.p = plus(c.p, step) end
	if len(c.w) > 0.05 then c.ax = turned(c.ax, c.w, len(c.w) * dt) end
	put(c)
	if t - c.t > 12 then drop(c) end
end
STEP.lies = function(c, t)
	if t < (c.look2 or 0) then return end
	c.look2 = t + 1
	if not ray(plus(c.p, { 0, 0, 0.3 }), minus(c.p, { 0, 0, C.thick + 0.12 }), SOLID, c.e) then
		c.phase, c.t, c.hits, c.v, c.w = "falls", t, 0, { 0, 0, 0 }, { 0, 0, 0 }
		c.stay = (c.stay or 0) + 1
		if c.stay > 6 then drop(c) end
		return
	end
	c.lay = c.lay or t
	local far, for_ = len(minus(L.p, c.p)), t - c.lay
	if far > C.far or for_ > C.stay and (far > 40 or call("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", c.e) ~= true) or for_ > 4 * C.stay then drop(c) end
end
X.tick = function(dt)
	if #X.list == 0 and #X.strays == 0 then return end
	local t = now()
	for i = #X.strays, 1, -1 do
		local s = X.strays[i]
		local e = found(s)
		if e then E.delete(e); say("one that came late is taken away") end
		if e or t - s.t > 30 then table.remove(X.strays, i) end
	end
	for i = #X.list, 1, -1 do
		local c = X.list[i]
		if c.phase ~= "gone" then
			if c.coll and c.phase ~= "dress" and t - (c.t0 or 0) > 4 then call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c.coll); c.coll = nil end
			if c.e and not exists(c.e) then drop(c)
			elseif c.job and t - c.job.t > C.wait and c.phase ~= "shrinks" then
				local job = c.job
				c.job = nil
				job.go(nil)
			else
				local ok, why = pcall(STEP[c.phase], c, t, dt)
				if not ok then say("a mistake: %s", tostring(why)); X.bad = 2; drop(c) end
			end
		end
		if c.phase == "gone" then table.remove(X.list, i) end
	end
end
local function away(c)
	c.job = nil
	if c.phase == "asked" then
		local e = found(c)
		if e then E.delete(e); c.phase = "gone" end
	end
	drop(c)
end
X.stop = function()
	for _, c in ipairs(X.list) do if c.phase ~= "falls" and c.phase ~= "lies" and c.phase ~= "gone" then away(c) end end
	X.bare = {}
end
X.off = function() for _, c in ipairs(X.list) do if c.phase ~= "gone" then away(c) end end X.list = {} end
return X
end
