-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt



return function(E)
local call, now, log, J, L, BTN, CFG = E.call, E.now, E.log, E.J, E.L, E.BTN, E.CFG
local clamp, smooth, ease, len, unit, scale, along, minus, mix, dot = E.clamp, E.smooth, E.ease, E.len, E.unit, E.scale, E.along, E.minus, E.mix, E.dot
local exists, coords, velocity, setVelocity, setCoords, ray, me, H = E.exists, E.coords, E.velocity, E.setVelocity, E.setCoords, E.ray, E.me, E.H
local sound, rumble, shake, loopStart, loopStop, Cam, Anim, Fx = E.sound, E.rumble, E.shake, E.loopStart, E.loopStop, E.Cam, E.Anim, E.Fx
local Tube = L.eyes.Tube.new()
local C = CFG.shield
local X = { last = {}, loose = {}, rockets = {}, hazes = {}, places = {}, said = 0, seen = {} }
local BULLET, WIDE = 0.05, 0.016
local HAZE = "ent_amb_heathaze"

local function chest() return { L.p[1], L.p[2], L.p[3] + 0.35 } end
local function alive(e) return e ~= nil and exists(e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true end
local function say(s) X.said = X.said + 1; if X.said <= 60 then log("check: " .. s) end end
local function able() return (L.on and BTN.flies or L.footCast) and not BTN.gun and not L.hero and not (L.clap and not L.clap.hit) and not L.combo.busy() and (L.rights.may("shield")) end
local function light(t)
	if t > (X.hourT or 0) then
		local h = call("CLOCK::GET_CLOCK_HOURS", "->i32") or 12
		X.hourT, X.day = t + 5, (h >= 7 and h < 19) and 0.8 or 0.4
	end
	return X.day
end

local function begin(t)
	if X.on then return end
	if L.clap then L.clap = nil end
	X.on = { t0 = t, list = {}, n = 0, hid = 0, by = {}, who = 0, most = 0, hum = loopStart("hold", 1) }
	X.on.hum.level = 0.1
	X.f = nil
	sound("whoosh", 0.8, L.p)
	sound("strain", 0.35, L.p)
	rumble(0.14, 0.5)
	L.bend.pulse(-0.07, 0.06, 0.3)
	X.ups = (X.ups or 0) + 1
	if X.ups <= 20 then log("check: shield, up, the right stick") end
end
local function catch(e, from, t)
	local o = X.on
	if not o or o.n >= C.hold then return end
	if t - (X.last[e or 0] or -9) < C.rate then return end
	X.last[e or 0] = t
	o.n = o.n + 1
	if e and not o.by[e] then o.by[e] = true; o.who = o.who + 1 end
	if #o.list < C.most then
		local i = #o.list
		local rho, a = 0.14 + 0.6 * math.sqrt((i + 0.5) / C.most), i * 2.4
		o.list[i + 1] = { e = e, d = unit(along(from, { math.random() - 0.5, math.random() - 0.5, math.random() - 0.5 }, 0.12), L.f), t0 = t, x = rho * math.cos(a), y = 0.75 * rho * math.sin(a), r = C.r + 0.25 * (math.random() - 0.5), ph = 6.28 * math.random() }
	else o.hid = o.hid + 1 end
	o.most = math.max(o.most, #o.list)
	sound("caught", 0.55 + 0.25 * math.random(), along(chest(), from, C.r))
	rumble(0.04, 0.3)
	if t > (X.lensT or 0) then X.lensT = t + 0.15; L.bend.pulse(-0.02, 0.03, 0.12) end
	if o.n % 9 == 0 and t - (o.jolt or -9) > 1.4 then o.jolt = t end
end
X.shot = function(e, p, t)
	X.seen[e] = t
	if X.on then catch(e, unit(minus(p, chest()), L.f), t) end
end
X.felt = function(from, t)
	if X.on then catch(nil, from, t) end
end
local function place(b, t, f, r, u)
	local age = t - b.t0
	local to = unit(along(along(f, r, b.x), u, b.y), f)
	local w = smooth(clamp((age - 0.35) / 0.8, 0, 1))
	local d = mix(b.d, to, w)
	if age < 0.35 or not b.round then b.round = smooth((-0.2 - dot(b.d, to)) / 0.5) end
	d = along(d, r, (b.x < 0 and -1 or 1) * b.round * math.sin(math.pi * w))
	d = unit(d, to)
	local rush = clamp(1 - age / 0.09, 0, 1)
	local shiver = 0.006 * math.exp(-2.2 * age) * math.sin(88 * t + b.ph)
	local p = along(along(chest(), d, b.r + 2.5 * rush * rush), r, shiver)
	p[3] = p[3] + shiver + 0.014 * math.sin(1.3 * t + b.ph)
	return p, d, rush
end

local SHOTS = { { "rocket", 0x1FEF3CBD, true }, { "rocket", 0x5DDF8E20, true }, { "40 mm", 0x7115D13A, true }, { "40 mm", 0x9A605B86, true }, { "grenade", 0xC24E18BF }, { "flash", 0x82ACE2D4 }, { "molotov", 0x517AB3F0 }, { "sticky", 0x25EAE03C } }
X.SHOTS = SHOTS
local where, what = buffer.create(64), buffer.create(64)
X.find = function(kind, r)
	buffer.fill(where, 0, 0); buffer.fill(what, 0, 0)
	if call("MISC::GET_PROJECTILE_OF_PROJECTILE_TYPE_WITHIN_DISTANCE", "h,u32,f32,buf,buf,b,b->b", me(), kind, r, where, what, false, false) ~= true then return false end
	local e = buffer.readstring(what, 0, 16)
	local p = { buffer.readf32(where, 0), buffer.readf32(where, 4), buffer.readf32(where, 8) }
	if e ~= E.NOBODY and exists(e) then return true, coords(e) or p, e end
	return true, p, nil
end
local function look(t)
	if t < (X.lookT or 0) or not (L.on or L.footCast) or BTN.gun then return end
	X.lookT = t + 0.03
	X.lookI = (X.lookI or 0) % #SHOTS + 1
	local s = X.near and t - X.near.t < 0.3 and X.near.s or SHOTS[X.lookI]
	if call("MISC::IS_PROJECTILE_TYPE_WITHIN_DISTANCE", "v3,u32,f32,b->b", L.p[1], L.p[2], L.p[3], s[2], C.rocket_from, false) ~= true then return end
	local got, p, e = X.find(s[2], C.rocket_from)
	if not got then return end
	for _, o in ipairs(X.rockets) do if e and o.e == e or not e and not o.e and o.kind == s[2] and t - o.t0 < 0.25 then return end end
	local d, was = len(minus(p, L.p)), X.places[s]
	X.places[s] = { p = p, t = t }
	if d > C.rocket_from + 5 then return end
	local fly = e and velocity(e) or was and t - was.t < 0.5 and scale(minus(p, was.p), 1 / math.max(t - was.t, 0.01)) or { 0, 0, 0 }
	local comes = dot(fly, unit(minus(L.p, p), { 0, 0, 1 }))
	if comes < 3 or len(fly) > 600 then return end
	X.near = { s = s, t = t }
	if not X.on or d > C.rocket_catch + 0.12 * comes or #X.rockets >= 3 then return end
	local o = { e = e, kind = s[2], name = s[1], long = s[3], p = p, from = unit(minus(p, L.p), L.f), t0 = t, d0 = d, v = fly, brake = clamp(2 * math.max(d - C.rocket_at, 0.3) / math.max(len(minus(fly, L.v)), 1), 0.04, 0.3), way = e and "speed" or "ours" }
	if not e then call("WEAPON::REMOVE_ALL_PROJECTILES_OF_TYPE", "u32,b->", s[2], false) end
	X.rockets[#X.rockets + 1] = o
	X.on.jolt = t
	sound("shove", 0.9, p)
	shake(0.35)
	rumble(0.25, 0.9)
	L.bend.pulse(-0.09, 0.05, 0.35)
	if not L.hero and not L.footCast then L.move.push("shield", along(L.v, o.from, -2.5)) end
end
local function bang(o, p, alone)
	if o.over then return end
	o.over = true
	local calm = L.combo.theirs(p, 12)
	if not alone and (o.e == nil or o.way == "hand") then
		if o.e and exists(o.e) then call("WEAPON::REMOVE_ALL_PROJECTILES_OF_TYPE", "u32,b->", o.kind, false) end
		if not calm then
			L.world.ownT, E.Hit.ownT = now(), now()
			E.Hit.guard(p)
			call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", p[1], p[2], p[3], 0, 1, true, false, 0.6)
		end
	end
	say(string.format("rocket, a %s, way %s, stopped at %.1f m in %.2f s, %s, burst %.0f m away%s", o.name, o.way, o.near or -1, o.still or -1, o.go and string.format("thrown at %.0f m/s", o.fast or 0) or "never thrown", len(minus(p, L.p)), calm and ", no blast: the story" or ""))
end
local function steer(o, to, v, dt)
	if o.e then
		if o.way == "speed" then
			local got = velocity(o.e)
			if o.asked and len(minus(got, o.asked)) > 0.6 * len(o.asked) + 4 then o.deaf = (o.deaf or 0) + dt else o.deaf = 0 end
			if o.deaf > CFG.deaf then o.way = "hand"; log("shield: the " .. o.name .. " does not listen to a speed, it is put where it belongs") end
			setVelocity(o.e, v)
			o.asked = v
		else setCoords(o.e, to); setVelocity(o.e, v) end
	end
end
local function rockets(t, dt, f, r)
	for i = #X.rockets, 1, -1 do
		local o = X.rockets[i]
		local p = o.p
		if o.e then
			if exists(o.e) then p = coords(o.e) or p else bang(o, p, true) end
		end
		if not o.over then
			if o.go then
				local left = minus(o.goal, p)
				local d = unit(left, o.dir)
				o.dir = unit(mix(o.dir, d, ease(9, dt)), d)
				local v = scale(o.dir, C.rocket_out * smooth(clamp((t - o.go) / 0.12, 0.25, 1)))
				local to = along(p, v, dt)
				o.fast = len(v)
				local q = ray(p, along(to, o.dir, 0.4), E.SOLID, me())
				steer(o, to, v, dt)
				o.p = to
				if q or len(left) < 1.8 or t - o.go > 4 then bang(o, q or to, o.way == "speed") end
			elseif o.fall and o.e then
				setVelocity(o.e, o.v)
				bang(o, p, true)
			elseif o.fall then
				o.v = along(o.v, { 0, 0, 1 }, -9.8 * dt)
				local to = along(p, o.v, dt)
				local q = ray(p, along(to, { 0, 0, -1 }, 0.2), E.SOLID, me())
				o.p = to
				if q or t - o.fall > 8 then bang(o, q or to) end
			else
				local age = t - o.t0
				local home = along(along(chest(), f, C.rocket_at), r, i == 1 and 0.35 or i == 2 and -0.7 or 1.1)
				home[3] = home[3] + 0.1 + 0.03 * math.sin(2.1 * t)
				local gap = minus(home, p)
				local v = mix(o.v, along(L.v, gap, 7), smooth(age / o.brake))
				if age < 0.6 then v = along(v, r, 0.8 * math.sin(90 * t)) end
				local to = along(p, v, dt)
				local d = len(minus(to, chest()))
				if d < 1.4 then
					local out = unit(minus(to, chest()), f)
					to = along(chest(), out, 1.4)
					v = along(v, out, math.max(0, -dot(minus(v, L.v), out)) + 4)
				end
				steer(o, to, v, dt)
				o.p = to
				if not o.still and len(minus(v, L.v)) < 4 then o.still, o.near = age, len(minus(to, L.p)) end
			end
			if not o.e and not o.over then
				local d = o.go and o.dir or scale(o.from, -1)
				Tube.put(along(o.p, d, -0.3), d, o.long and 0.6 or 0.14, o.long and 0.07 or 0.09, Tube.WHITE, 0.7 * light(t))
			end
		end
		if o.over then table.remove(X.rockets, i) end
	end
end

local function send(cam, t)
	local o = X.on
	if not o or X.out and t - X.out.t0 < 0.7 then return end
	if o.n == 0 and #X.rockets == 0 then rumble(0.05, 0.15); return end
	X.out = { t0 = t, list = o.list, n = o.n, by = o.by, hid = o.hid, who = o.who, took = t - o.t0, most = o.most, i = 0, sent = 0, hit = 0, go = t + (H() and 0.62 or 0.33), hp = {} }
	o.list, o.n, o.hid, o.by, o.who, o.most = {}, 0, 0, {}, 0, 0
	sound("whoosh", 0.7, L.p)
	rumble(0.1, 0.3)
end
local function goal(cam, e)
	if alive(e) then local p = coords(e); return { p[1], p[2], p[3] + 0.35 }, e end
	local best, near
	for s in pairs(X.out.by) do
		if alive(s) then local p = coords(s); local d = len(minus(p, L.p)); if not near or d < near then best, near = s, d end end
	end
	if best then local p = coords(best); return { p[1], p[2], p[3] + 0.35 }, best end
	return ray(cam.p, along(cam.p, cam.f, 220), E.SOLID, me()) or along(cam.p, cam.f, 220), nil
end
local function health(e) return call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e) or 0 end
local function own(e)
	if E.Hit.mine[e] then return true end
	for _, m in ipairs(E.flying) do if m.e == e then return true end end
	return false
end
local function fire(cam, t, f, r, u)
	local o = X.out
	if not o or t < o.go or o.done then return end
	if not o.open then
		o.open = true
		L.world.ownT = t
		sound("throw", 1, L.p)
		sound("shove", clamp(0.5 + o.n / 30, 0.5, 1), chest())
		shake(clamp(0.25 + o.n / 50, 0.25, 0.8))
		rumble(0.25, 0.9)
		L.bend.pulse(-0.12, 0.05, 0.3)
		Cam.kick = math.max(Cam.kick or 0, 4)
		L.move.push("shield", along(L.v, f, -1.6))
		for e in pairs(o.by) do if alive(e) then o.hp[e] = health(e) end end
		L.crowd.event("burst", L.p, nil, nil, nil, "volley")
		for _, x in ipairs(X.rockets) do
			if not x.go and not x.fall then
				local best, off
				for e in pairs(X.seen) do
					local p = alive(e) and coords(e)
					local a = p and dot(unit(minus(p, cam.p)), cam.f)
					if a and a > 0.985 and (not off or a > off) then best, off = p, a end
				end
				x.goal = best or ray(cam.p, along(cam.p, cam.f, 220), E.SOLID, me()) or along(cam.p, cam.f, 220)
				if L.combo.theirs(x.goal, 12) then x.goal = along(L.p, unit({ cam.f[1], cam.f[2], 1.2 }), 220) end
				x.go, x.dir = t, unit(minus(x.goal, x.p), cam.f)
			end
		end
	end
	local want = math.min(o.n, math.ceil(o.n * clamp((t - o.go) / 0.28, 0, 1) + 0.5))
	for _ = 1, 4 do
		if o.sent >= want then break end
		o.sent = o.sent + 1
		local b = o.list[o.sent]
		local p = b and b.p or along(along(chest(), f, 1.2), r, math.random() - 0.5)
		local to, e = goal(cam, b and b.e)
		to = along(along(to, r, 0.35 * (math.random() - 0.5)), u, 0.5 * (math.random() - 0.5))
		local way = unit(minus(to, chest()), f)
		if dot(way, f) < 0.3 then p = along(along(chest(), way, 1), u, 0.4 * (math.random() - 0.5)) end
		local d = unit(minus(to, p), f)
		local far = along(to, d, 3)
		L.world.ownT = t
		local _, _, _, met = ray(p, to, E.SOLID, me())
		if not (met and own(met)) then call("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->", p[1], p[2], p[3], far[1], far[2], far[3], C.hurt, true, J("WEAPON_PISTOL"), me(), false, 500, true) end
		if b then b.gone = true; X.loose[#X.loose + 1] = { p = p, d = d, t0 = t, far = len(minus(to, p)) } end
		if e then o.hit = o.hit + 1 end
	end
	if o.sent >= o.n then
		o.done = true
		Fx.after(0.7, function()
			local hurt, dead, all = 0, 0, 0
			for e, hp in pairs(o.hp) do all = all + 1; if not alive(e) then dead = dead + 1 elseif health(e) < hp then hurt = hurt + 1 end end
			say(string.format("shield, %d bullets of %d people in %.1f s, thrown back %d, %d of them meant for who shot: of %d alive %d hurt, %d dead; drawn at most %d, hidden %d", o.n, o.who, o.took, o.sent, o.hit, all, hurt, dead, o.most, o.hid))
		end)
	end
end
local function let(why)
	local o, t = X.on, now()
	if not o then return end
	X.on, X.offT = nil, t
	loopStop(o.hum)
	if #o.list == 0 then sound("letgo", 0.3, L.p) end
	for _, b in ipairs(o.list) do if b.p then X.loose[#X.loose + 1] = { p = b.p, d = b.way or L.f, t0 = t, v = along(scale(L.v, 0.6), { math.random() - 0.5, math.random() - 0.5, 0 }, 0.8) } end end
	for _, x in ipairs(X.rockets) do if not x.go and not x.fall then x.fall, x.v = t, scale(L.v, 0.5) end end
	if #o.list > 0 then
		sound("letgo", 0.5, L.p)
		say(string.format("shield, %d bullets of %d people in %.1f s, let fall (%s); drawn at most %d, hidden %d", o.n, o.who, t - o.t0, why, o.most, o.hid))
	end
end

local function loaded() return H() ~= nil or L.seize.o ~= nil or L.haul.o ~= nil end
X.busy = function() return X.on ~= nil and not loaded() or X.out ~= nil and now() - X.out.t0 < 0.7 end
X.pose = function()
	local t, o = now(), X.on
	if X.out and Anim.of("fvolley").ready and t - X.out.t0 < Anim.of("fvolley").s - 0.25 then return "volley", 0.08 end
	if not o and not loaded() and X.offT and t - X.offT < Anim.of("fshout").s - 0.08 and Anim.of("fshout").ready then return "shout", 0.12 end
	if not o or loaded() or not Anim.of("fshield").ready then return nil end
	if o.jolt and t - o.jolt < Anim.of("fshhit").s - 0.12 then return "shhit", 0.07 end
	if t - o.t0 < Anim.of("fshin").s - 0.1 then return "shin", 0.12 end
	return "shield", 0.2
end

local AT = { { 0, 0.42 }, { 0.42, 0.13 }, { -0.42, 0.13 }, { 0.3, -0.34 }, { -0.3, -0.34 } }
local function thick(cam, k)
	if k <= 0 or C.haze <= 0 or not Fx.ready() then
		for i, h in pairs(X.hazes) do call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", h, false); X.hazes[i] = nil end
		return
	end
	for i, w in ipairs(AT) do
		local p = along(along(along(cam.p, cam.f, 2.2 + 0.2 * i), cam.r, w[1]), cam.u, w[2])
		local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", me(), p[1], p[2], p[3])
		if x and x * x + y * y + z * z < 100 then
			local h = X.hazes[i]
			if not h then
				Fx.took()
				h = call("GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY", "u32,h,v3,v3,f32,b,b,b,b,i32->i32", J(HAZE), me(), x, y, z, 0, 0, 0, C.haze, false, false, false, false, 0)
				if h and h > 0 then X.hazes[i] = h end
			else call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", h, x, y, z, 0, 0, 0) end
		end
	end
end

X.tick = function(cam, dt)
	local t, b = now(), BTN.rs
	local asks = b.down and b.what == "shield"
	look(t)
	if X.on and (not asks or not able()) then let(asks and "the moment is not the shield's" or "the stick is up") end
	if not X.on and asks and able() then begin(t) elseif b.hit and asks and not X.on then BTN.no() end
	if X.on and not X.out and t > (X.feelT or 0) then X.feelT = t + 0.1; rumble(0.12, 0.1) end
	if X.on and BTN.fire.hit and not loaded() then send(cam, t) end
	local o, out = X.on, X.out
	if not o and not out and #X.loose == 0 and #X.rockets == 0 then
		if X.live then X.live = nil; Tube.off(); L.bend.hold("shield"); thick(cam, 0) end
		return
	end
	X.live = true
	X.f = X.f and unit(mix(X.f, cam.f, ease(8, dt)), cam.f) or cam.f
	local f = X.f
	local r = unit(E.cross(f, { 0, 0, 1 }), cam.r)
	local u = E.cross(r, f)
	local day = light(t)
	for _, list in ipairs({ o and o.list or {}, out and out.list or {} }) do
		for _, x in ipairs(list) do
			if not x.gone then
				local p, d, rush = place(x, t, f, r, u)
				if out and list == out.list then
					local w = smooth((t - out.t0) / 0.24)
					local a = unit(minus(p, chest()), f)
					local back = smooth((-0.2 - dot(a, f)) / 0.5) * math.sin(math.pi * w)
					p = along(chest(), unit(along(mix(a, f, w), r, (x.x < 0 and -1 or 1) * back), f), C.r + (0.9 - C.r) * w)
				end
				x.p, x.way = p, scale(d, -1)
				local long = BULLET + 0.9 * rush
				Tube.put(along(p, d, 0.5 * long), x.way, long, WIDE, Tube.WHITE, day)
			end
		end
	end
	fire(cam, t, f, r, u)
	rockets(t, dt, f, r)
	for i = #X.loose, 1, -1 do
		local x = X.loose[i]
		local age = t - x.t0
		if x.v then
			x.v = along(x.v, { 0, 0, 1 }, -9.8 * dt)
			x.p = along(x.p, x.v, dt)
			Tube.put(x.p, x.d, BULLET, WIDE, Tube.WHITE, day * (1 - age / 0.7))
			if age > 0.7 or x.p[3] < L.p[3] - 1 - L.ground then table.remove(X.loose, i) end
		else
			local at = 260 * age
			local long = math.min(2.2, 0.3 + at, x.far - at)
			if long <= 0 or age > 0.16 then table.remove(X.loose, i) else Tube.put(along(x.p, x.d, at), x.d, long, WIDE, Tube.WHITE, 0.6 * day) end
		end
	end
	Tube.next()
	if out and out.done and t - out.t0 > 1.1 then X.out = nil end
	local k = o and smooth((t - o.t0) / 0.25) or 0
	if o then o.hum.level = (0.35 + 0.5 * clamp(o.n / 30, 0, 1)) * (loaded() and 0.5 or 1) end
	L.bend.hold("shield", k > 0 and -C.lens * k * (1 + clamp(o.n / 30, 0, 1)) or nil)
	thick(cam, k)
	if t > (X.sweepT or 0) then X.sweepT = t + 5; for e, s in pairs(X.seen) do if t - s > 12 then X.seen[e], X.last[e] = nil, nil end end end
end
X.off = function(why)
	let(why or "the end")
	X.out, X.loose, X.near, X.places = nil, {}, nil, {}
	for i = #X.rockets, 1, -1 do
		local o = X.rockets[i]
		X.rockets[i] = nil
	end
	Tube.off()
	L.bend.hold("shield")
	for i, h in pairs(X.hazes) do pcall(call, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", h, false); X.hazes[i] = nil end
	X.live = nil
end
X.blind = function() Tube.off() end
X.count = function() return (X.on and X.on.n or 0) + #X.rockets end
return X
end
