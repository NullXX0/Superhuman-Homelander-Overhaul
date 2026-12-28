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
		end) then back() end
		return
	end
	h.off[i] = true
	takesHead(mid, c)
	call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("SCR_Torture"), 0, 1)
end
X.lits = {}
local function ignite(e, much)
	X.lits[e] = true
	call("FIRE::START_ENTITY_FIRE", "h,f32,i32,i32->", e, much, 0, 0)
end
X.ignite = ignite
local function onPed(h, o, dt, t)
	local e = o.e
	L.piece.want(e)
	if not h.lit then
		h.lit = true
		ignite(e, 1)
		call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J("BigHitByVehicle"), 0, 1)
		if not h.dead then Tk.cry(e); L.crowd.event("kill", o.p, nil, e) end
	end
	if not h.dead and t > (h.next or 0) then
		h.next = t + 0.1
		hurt(e, CFG.damage)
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
	if h.s >= CFG.ped and t > (h.cutT or 0) and t > (X.cutT or 0) then
		h.cutT, X.cutT = t + CFG.limb, t + 0.1
		sever(h, e, o.p, o.dir)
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
		if not (h.full and o.load) then X.shot(o, CFG.shot) end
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
