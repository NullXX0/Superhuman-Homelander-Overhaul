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
Fx.marks = require("@/marks")({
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
Fx.surge = require("@/surge")({ CFG = CFG, Fx = Fx, now = now, note = note, clamp = clamp, along = along, ray = ray, dust = dust, ring = ring, SOLID = SOLID })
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
	if not L.on then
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
