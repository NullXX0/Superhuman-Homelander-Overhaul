-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local Hit, now, call, exists, len, minus, Near, coords, L, invincible = E.Hit, E.now, E.call, E.exists, E.len, E.minus, E.Near, E.coords, E.L, E.invincible
local Tk, me, log, dust, Fx, clamp, along, unit, CFG, dot, scale = E.Tk, E.me, E.log, E.dust, E.Fx, E.clamp, E.along, E.unit, E.CFG, E.dot, E.scale
local cross, sound, ring, shake, rumble, Cam, velocity, ray, made = E.cross, E.sound, E.ring, E.shake, E.rumble, E.Cam, E.velocity, E.ray, E.made
local SOLID, setVelocity, Anim, act, bodyAge, bodyBusy, heroOff, J, PI = E.SOLID, E.setVelocity, E.Anim, E.act, E.bodyAge, E.bodyBusy, E.heroOff, E.J, E.PI
local drift, ease, isPed, flat, push, plus = E.drift, E.ease, E.isPed, E.flat, E.push, E.plus

Hit.EARLY = { bumpf = 0.35, bumpb = 0.4, bumpl = 0.35, bumpr = 0.35, bumpu = 0.35, crash = 0.45, crash2 = 0.45, crashb = 0.45, crashl = 0.45, crashr = 0.45, ram = 0.35, ram2 = 0.35, ramman = 0.3, ramman2 = 0.3, rampole = 0.3, rampole2 = 0.3,
	ramup = 0.35, ramup2 = 0.35, ramupin = 0.04, ramupin2 = 0.04, tossf = 0.45, tossb = 0.45, tossl = 0.45, tossr = 0.45, spinl = 0.3, spinr = 0.3 }
Hit.RAMS = { ram = "ram2", ram2 = "ram2", ramman = "ramman2", ramman2 = "ramman2", rampole = "rampole2", rampole2 = "rampole2", ramup = "ramup2", ramup2 = "ramup2" }
Hit.spare = function(e, secs)
	local o = Hit.saved[e]
	if o then o.t = math.max(o.t, now() + secs); return end
	call("VEHICLE::SET_VEHICLE_CAN_BE_VISIBLY_DAMAGED", "h,b->", e, true)
	call("VEHICLE::SET_VEHICLE_EXPLODES_ON_HIGH_EXPLOSION_DAMAGE", "h,b->", e, false)
	call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_DAMAGE", "h,b->", e, true)
	local body = call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", e) or 1
	Hit.saved[e] = { body = body, t = now() + secs, engine = math.min(call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", e) or 0.9, 0.9) }
end
Hit.wears = function(e, body)
	local o = Hit.saved[e]
	if o then o.body = body else call("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", e, body) end
end
Hit.unspare = function(e)
	local o = Hit.saved[e]
	if not o then return end
	Hit.saved[e] = nil
	if not exists(e) then return end
	if o.body < 0.99 and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true then call("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", e, o.body) end
	call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_DAMAGE", "h,b->", e, false)
	call("VEHICLE::SET_VEHICLE_EXPLODES_ON_HIGH_EXPLOSION_DAMAGE", "h,b->", e, true)
end
Hit.near = function(at)
	if Hit.nearT and now() - Hit.nearT < 0.2 and len(minus(at, Hit.nearP)) < 2 then return end
	Hit.nearT, Hit.nearP = now(), at
	for _, x in ipairs(Near.list(at, 11, 2)) do if exists(x) then Hit.spare(x, 2.5) end end
end
Hit.blast = function(at, force, wait, e)
	local c = e and coords(e)
	if #Hit.blasts < 60 then Hit.blasts[#Hit.blasts + 1] = { at = at, e = c and e, off = c and minus(at, c), k = 0.3 + 0.55 * force, t = now() + (wait or 0) } end
end
Hit.guard = function(at)
	if not L.on and len(minus(at, L.p)) < 16 then
        if not L.safe and E.Guard.keepFootForBlast("owned blast") then return end
		if not L.safe then invincible(true) end
		L.safe = math.max(L.safe or 0, now() + 1.5)
	end
end
Hit.hulks = {}
local function theirs(e)
	local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
	return pop == 7 or pop == 8 and not Hit.lone(e) or Hit.saint(e)
end
Hit.hulk = function(e)
	if Hit.hulks[e] or not exists(e) or theirs(e) then return end
	local s = { e = e }
	if not Tk.middle(s) or not s.half or math.max(s.half[1], s.half[2]) < 15 then return end
	Hit.hulks[e] = { r = math.max(s.half[1], s.half[2]) }
end
local function hulks(t)
	for e, o in pairs(Hit.hulks) do
		local p = exists(e) and coords(e)
		if not p then Hit.hulks[e] = nil
		elseif Hit.mine[e] then o.deadT = nil
		elseif call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then
			o.deadT = o.deadT or t
			if t - o.deadT > 2.5 and len(minus(p, coords(me()) or p)) > o.r + (t - o.deadT > 12 and 5 or 30) then
				log(string.format("check: the wreck of %.0f m is taken away, %.1f s after the blast, at %.0f %.0f %.0f", 2 * o.r, t - o.deadT, p[1], p[2], p[3]))
				dust(p, 5, nil, 0.6)
				local not_ = theirs(e)
				if not not_ then call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true) end
				if not not_ then E.delete(e) end
				Hit.hulks[e] = nil
			end
		end
	end
end
Hit.blowUp = function(e, wait, far)
	Fx.after(wait or 0, function()
		local p = exists(e) and not Hit.mine[e] and coords(e)
		if not p or call("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then return end
		if far and L.combo.theirs(p, 14) then return end
		Hit.unspare(e)
		Hit.guard(p)
		Hit.hulk(e)
		L.world.ownT, Hit.ownT = now(), now()
		call("VEHICLE::EXPLODE_VEHICLE", "h,b,b,h->", e, true, false, me())
	end)
end
Hit.glass = function(e, i) call("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", e, i) end
Hit.wreck = function(e, at, hard, soft)
	local c, force = coords(e), clamp(hard / 34, 0, 1)
	if not c or force < 0.07 then return end
	local yaw = call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
	local d = minus(at, c)
	local ahead, right = d[2] * math.cos(yaw) - d[1] * math.sin(yaw), d[1] * math.cos(yaw) + d[2] * math.sin(yaw)
	local r = (Hit.what[e] or { r = 2.6 }).r
	local s = right > 0 and 1 or 0
	Hit.spare(e, 1.4)
	if not soft and force > 0.15 then Hit.blast(along(at, unit(minus(c, at)), 0.15), force, 0, e) end
	local body = Hit.saved[e] and Hit.saved[e].body or call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", e)
	if body and body > 0.1 then Hit.wears(e, math.max(0.1, body - 0.75 * force)) end
	local door = ahead > r * 0.55 and 4 or ahead < -r * 0.55 and 5 or ahead > 0 and s or 2 + s
	if force > 0.5 then call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", e, door, false)
	elseif force > 0.2 then call("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", e, door, true, false) end
	if force > 0.16 then Hit.glass(e, door < 4 and door or door + 2) end
	if force > 0.45 then for i = 0, 7 do if (i + door) % 2 == 0 or force > 0.75 then Hit.glass(e, i) end end end
	if force > 0.8 then
		call("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", e, ({ [0] = 0, 1, 4, 5, s, 4 + s })[door], true, 1000)
		call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", e, (door + 2) % 6, false)
	end
end
Hit.pierce = function(e, k, at, n, rel, his)
	local t, dir, was = now(), unit(L.v), len(L.v)
	local power = clamp(rel / 120, 0, 1)
	local from, M = coords(e) or at, Hit.weight()
	local share = M / (M + k.mass)
	local dv = math.min((1 + CFG.ram_bounce) * share * rel, CFG.ram_most)
	local heat = 0.0005 * share * rel * rel * (1 - CFG.ram_bounce ^ 2)
	local off = minus(from, L.p)
	off = along(off, dir, -dot(off, dir))
	off[3] = 0
	if len(off) < 0.3 then off = scale(cross(dir, { 0, 0, 1 }), math.random() < 0.5 and 1 or -1) end
	off = unit(off, { L.f[2], -L.f[1], 0 })
	off = unit({ off[1], off[2], 0.15 })
	local keep = was * (1 - clamp(CFG.ram_cost * dv * k.mass / M / was, 0.03, 0.5))
	local ahead = dot(his, dir)
	local fast = math.max(ahead + 0.9 * dv, math.min(1.15 * keep + 3, CFG.ram_most))
	local aside = math.max(0.42 * dv, 0.3 * fast)
	local out = along(along(his, dir, fast - ahead), off, aside)
	out[3] = out[3] + math.min(dv * 0.15, 8)
	if L.ground < 30 then out[3] = math.max(out[3], -15) end
	local w = scale(cross(minus(at, from), scale(dir, dv)), 0.7 / math.max(k.r * k.r, 0.25))
	local up = dir[3] > CFG.poise.up and not Hit.saint(e)
	if up then
		out[3] = math.max(out[3], his[3] + CFG.poise.lift)
		w = along(along(w, off, CFG.poise.twirl), { 0, 0, 1 }, (Hit.all % 2 == 0 and 1 or -1) * 0.7 * CFG.poise.twirl)
		if k.air then call("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", e, false, true, true) end
		log(string.format("poise: up through a %s at %.0f m/s, it goes up with %.0f", k.air and "flying machine" or "car", rel, out[3]))
	end
	if len(w) > 11 then w = scale(unit(w), 11) end
	local hard = clamp(heat / 1.2, 0.3, 1)
	Hit.wreck(e, at, 40 * hard)
	Hit.blast(from, hard, 0.03, e)
	if hard > 0.6 then Hit.blast(along(from, dir, k.r * 0.4), 0.9 * hard, 0.06, e) end
	for i = 0, 5 do if math.random() < (0.55 + 0.4 * power) * hard then call("VEHICLE::SET_VEHICLE_DOOR_BROKEN", "h,i32,b->", e, i, false) end end
	for i = 0, 7 do if math.random() < hard then Hit.glass(e, i) end end
	Hit.give(e, k, out, w)
	Hit.hold[#Hit.hold + 1] = { e = e, v = out, w = w, t = t + (up and 0.3 or 0.12) }
	Hit.meet(e, k)
	Hit.pass(e, k, out, 1)
	if (k.air or heat > CFG.blow_energy) and not Hit.saint(e) then Hit.blowUp(e, up and CFG.poise.fuse or k.air and 0.16 or 0.3, up) end
	L.move.turn("wreck", scale(L.v, keep / math.max(was, 0.1)))
	sound("wreck", 0.8 + 0.4 * power, at)
	dust(at, 1.4 + 1.4 * power)
	ring(along(at, dir, 0.5), dir, 1.2 + power, 1 + power, 11, 0.4)
	Fx.front(at, 5 + 4 * power, 0.5, true)
	shake(0.9 + 0.7 * power)
	rumble(0.3, 1)
	Cam.kick, Cam.dipv = 8 + 6 * power, (Cam.dipv or 0) - 2
	L.stop = t + clamp(0.6 * k.r / aside, 0.05, 0.09)
	Hit.all = Hit.all + 1
	if Hit.all <= 60 then log(string.format("hit: straight through a %s of %.0f kg at %.0f m/s, it flies off with %.0f, %.1f kJ a kilo, the player keeps %.0f of %.0f", k.air and "flying machine" or "car", k.mass, rel, len(out), heat, len(L.v), was)) end
	Hit.react(n, was - len(L.v), was, true, k)
end
Hit.sent = {}
Hit.pass = function(e, k, v, hop)
	if k.kind ~= "car" or len(v) < 14 or #Hit.sent >= 8 then return end
	for _, o in ipairs(Hit.sent) do if o.e == e then return end end
	Hit.sent[#Hit.sent + 1] = { e = e, kind = "car", r = k.r, mass = k.mass, t0 = now(), hop = hop, k = hop == 1 and 1 or 0.5, dir = unit(v), speed = len(v) }
end
Hit.passTick = function(dt)
	local t = now()
	for i = #Hit.sent, 1, -1 do
		local o = Hit.sent[i]
		local p = exists(o.e) and not Hit.mine[o.e] and t - o.t0 < 4 and coords(o.e)
		local v = p and velocity(o.e)
		local s, age = v and len(v) or 0, t - o.t0
		if not p or age > 0.2 and s < 8 and o.speed < 12 then table.remove(Hit.sent, i)
		else
			local way, far = s > 5 and unit(v) or o.dir, o.r * 0.8 + math.max(s, o.speed * 0.5) * dt * 1.6
			local function meets(what)
				local q, _, _, x = ray(p, along(p, way, far), what, o.e)
				local k = q and x and x ~= me() and not made[x] and not Hit.mine[x] and (Hit.seen[x] or 0) <= t and Hit.sort(x)
				if k and (k.passT or 0) <= t and not k.story and not (k.kind == "car" and Hit.saint(x)) then return q, x, k end
			end
			local q, x, k = nil, nil, nil
			if age > 0.03 then
				q, x, k = meets(31)
				if not x then q, x, k = meets(SOLID) end
			end
			if x or age > 0.2 and s < 0.5 * o.speed and o.speed > 14 then
				if x then if k.kind == "car" then k.passT = t + 0.6 else Hit.seen[x] = t + 0.6 end end
				Tk.impact(o, q or along(p, o.dir, o.r), x)
				if not x or k.kind == "car" then table.remove(Hit.sent, i) end
				if x and k.kind == "car" then
					for n = #Hit.hold, 1, -1 do if Hit.hold[n].e == o.e then table.remove(Hit.hold, n) end end
					setVelocity(o.e, along(v, o.dir, -(1 + CFG.ram_bounce) * k.mass / (k.mass + o.mass) * o.speed))
					if o.hop < 3 then Hit.pass(x, k, velocity(x), o.hop + 1) end
				end
			elseif s > 1 and s > 0.5 * o.speed then o.dir, o.speed = unit(v), age < 0.2 and math.max(s, o.speed) or s end
		end
	end
end
Hit.ram = function(phase, k)
	if L.seize.o and L.seize.o.save or L.haul.o and L.haul.o.at == "hold" then return end
	if L.hero and L.hero.wall then return end
	if L.hero and L.hero.dir[3] > CFG.poise.up and (not k or k.kind ~= "ped" and (k.kind == "car" or k.mass > 150 or k.r > 1.2)) then
		local is = Anim.body and Anim.body.c.id
		local two = is == "ramupin2" or is == "ramup2" or is ~= "ramupin" and Anim.left()
		L.hurt = (phase and "ramup" or "ramupin") .. (two and "2" or "")
		L.poise.up(phase)
		act(L.hurt, phase and 0.06 or 0.16, 0, true)
		if not phase then sound("whoosh", 0.8, L.p); rumble(0.1, 0.3) end
		return
	end
	local id = (not k or k.kind == "car" or k.mass > 600) and "ram" or k.kind == "obj" and k.r > 1.2 and "rampole" or "ramman"
	L.hurt = Anim.left() and Hit.RAMS[id] or id
	act(L.hurt, 0.18, phase, true)
end
Hit.react = function(n, mine, was, gives, k)
	if L.down then return end
	local t, h = now(), L.hero
	if L.wall or h and h.wall and gives then return end
	local side = { L.f[2], -L.f[1], 0 }
	local a, b = dot(n, L.f), dot(n, side)
	if h and gives and dot(L.v, h.dir) > 0.4 * was then
		h.speed, h.dir = len(L.v), unit(L.v, h.dir)
		L.av[2] = clamp(L.av[2] + b * mine * 0.25, -5, 5)
		local is = Anim.body and Anim.body.c.id
		if not Hit.RAMS[is or ""] or bodyAge() > 0.45 then Hit.ram(0.2, k) end
		return
	end
	if mine < 2 then return end
	if not h and k and k.kind ~= "ped" and (k.came or 0) > CFG.poise.came and L.poise.toss(scale(n, -1), math.min(mine, CFG.poise.most), mine, "a " .. k.kind) then return end
	local hard = h ~= nil or mine > 16
	local most = hard and 3 or 5
	L.av[1] = clamp(L.av[1] + a * mine * 0.2, -most, most)
	L.av[2] = clamp(L.av[2] + b * mine * 0.2, -most, most)
	if L.hurt and bodyBusy(L.hurt, 0.3) and bodyAge() < 0.3 and not Hit.RAMS[L.hurt] then return end
	if not hard and (L.seize.o and L.seize.o.at == "hold" or L.haul.o and L.haul.o.at == "hold") then return end
	if h then heroOff("wall") end
	local id
	if n[3] < -0.7 then id = "bumpu"
	elseif math.abs(a) >= math.abs(b) then id = a < 0.1 and (hard and Anim.pick("crash", "crash2") or "bumpf") or (hard and "crashb" or "bumpb")
	else id = b > 0 and (hard and "crashl" or "bumpl") or (hard and "crashr" or "bumpr") end
	L.hurt, L.stun, L.stillT = id, { t0 = t, s = id == "bumpu" and 0.45 or hard and 0.6 or 0.25 + 0.015 * math.min(mine, 14) }, t
	if hard then Hit.drop = true end
	act(id, id == "bumpu" and 0.16 or hard and 0.14 or 0.12, 0, true)
	Hit.all = Hit.all + 1
	if Hit.all <= 60 then log(string.format("hit: %s, thrown back by %.1f m/s", id, mine)) end
end
Hit.felt = function(e, k, at, n, rel, mine, his, was)
	local power = clamp(rel / 45, 0, 1)
	if k.kind == "car" then
		sound(rel > 16 and "wreck" or "crunch", 0.5 + 0.6 * power, at)
		dust(at, 0.5 + 1.1 * power)
		Hit.wreck(e, at, math.max(his, rel * 0.8))
	elseif k.kind == "ped" then
		sound("body", 0.6 + 0.6 * power, at)
		if rel > 9 then call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, math.floor(clamp((rel - 7) * CFG.ram_damage, 4, 400)), 0, me(), false, J("WEAPON_UNARMED")) end
	else
		sound(k.mass > 60 and "crunch" or "body", 0.45 + 0.6 * power, at)
		dust(at, 0.4 + 0.9 * power)
		if rel > 20 then Hit.blast(at, 0.2 * power) end
	end
	local weight = clamp(k.mass / 900, 0.12, 1)
	shake((0.25 + 1.0 * power) * (0.3 + 0.7 * weight))
	rumble(0.1 + 0.2 * power * weight, 0.2 + 0.8 * power * (0.4 + 0.6 * weight))
	Cam.kick = math.max(Cam.kick or 0, 9 * power * weight)
	if mine > 6 then L.stop = now() + 0.025 + 0.035 * power end
	Hit.all = Hit.all + 1
	if Hit.all <= 60 then log(string.format("hit: %s of %.0f kg at %.0f m/s, it flies off with %.1f, the player loses %.1f", k.kind, k.mass, rel, his, mine)) end
	Hit.react(n, mine, was, true, k)
end
Hit.smash = function(w, into)
	local power = clamp((into - 10) / 80, 0, 1)
	local at, floor = w.at, L.p[3] - 1 - math.min(L.ground, 40)
	Fx.crack(along(at, w.n, 0.02), w.n, 0.6 + 0.7 * power, true)
	local x, y = Fx.plane(w.n)
	for i = 0, 3, Near.ease < 0.8 and 2 or 1 do
		local a = i * PI / 2 + math.random()
		Hit.blast(along(along(along(at, w.n, 0.2), x, 4.6 * math.cos(a)), y, 4.6 * math.sin(a)), 0.1 + 0.3 * power, 0.03 * i)
	end
	L.panes.hit(along(at, w.n, 2), scale(w.n, -1), 5, 4)
	for i = 0, 3 do Fx.after(0.03 * i, function() Fx.puff("ent_dst_concrete", along({ at[1] + drift(i, 3) * 0.5 * i, at[2] + drift(i, 5) * 0.5 * i, at[3] + drift(i, 8) * 0.4 * i }, w.n, 0.15), 0.7 + 0.8 * power, 1) end) end
	sound("wall", 0.9 + 0.3 * power, at)
	if power > 0.4 then sound("landhard", 0.7, at) end
	shake(0.8 + 0.9 * power)
	rumble(0.35, 0.9)
	Fx.after(0.3, function() rumble(0.35, 0.22) end)
	Cam.kick, Cam.dipv = 6 + 9 * power, (Cam.dipv or 0) - 2.5
	for i = 1, 3 do Fx.after(0.05 * (i - 1), function() ring(along(at, w.n, 0.15 + 0.2 * i), w.n, (0.6 + 0.9 * i) * (0.8 + power), 0.6 + 0.35 * i, 8 + 3 * i, 0.4 - 0.08 * i) end) end
	dust(along(at, w.n, 0.3), 2 + 2.2 * power)
	for i = 1, 5 do
		Fx.after(0.12 * i, function() dust({ at[1] + w.n[1] * 0.4 + drift(i, 3) * 0.7, at[2] + w.n[2] * 0.4 + drift(i, 5) * 0.7, at[3] - 0.35 * i }, 1.7 - 0.2 * i, nil, 0.6) end)
	end
	Fx.bits(along(at, w.n, 0.3), math.floor(5 + 7 * power), 2 + 4 * power, 2 + 3 * power, floor, scale(w.n, 2.5 + 6 * power))
	Fx.front(along(at, w.n, 0.5), 5 + 6 * power, 0.7, true)
	Fx.after(0.45, function() sound("rubble", 0.8, at) end)
	if power > 0.4 then Fx.after(1.1, function() sound("rubble", 0.6, { at[1], at[2], floor }) end) end
	Fx.after(0.35, function() L.crowd.event("throw", { at[1], at[2], floor + 1 }, 24) end)
end
Hit.crash = function(w, into)
	local power = clamp((into - 10) / 80, 0, 1)
	Hit.smash(w, into)
	L.move.turn("wreck", along(scale(L.v, 0.3 / (1 + power)), w.n, clamp(into * 0.2, 3.5, 12)))
	L.move.rise("wreck", L.v[3] + 1.5)
	L.stop = now() + 0.05
	Hit.react(w.n, math.min(into, 60) * 1.2, into, false)
end
Hit.graze = function(w, into, dt)
	local t = now()
	local side = dot(w.n, { L.f[2], -L.f[1], 0 })
	L.av[2] = clamp(L.av[2] + side * math.min(into, 12) * 6 * dt, -5, 5)
	local h = L.hero
	if h and math.abs(w.n[3]) < 0.55 and math.abs(side) > 0.35 then
		if t - (h.scrape or -9) > 0.6 then
			sound("wall", clamp(into / 45, 0.25, 0.8), w.at)
			shake(clamp(into / 60, 0.15, 0.7))
			rumble(0.2, 0.6)
			dust(w.at, 1 + into * 0.03)
		end
		h.scrape, h.scrapeSide = t, side > 0 and "scrapel" or "scraper"
		local gap = dot(minus(L.p, w.at), w.n)
		if gap < 0.62 then L.p = along(L.p, w.n, (0.62 - gap) * ease(16, dt)) end
		if h.wish then h.speed = h.speed * (1 - clamp(-dot(h.wish, w.n) - 0.35, 0, 0.65) * 1.6 * dt) end
	end
	if t > (Hit.grazeT or 0) then
		Hit.grazeT = t + 0.05
		dust(w.at, 0.5 + 0.05 * math.min(into, 12))
		local dir = along(L.v, w.n, -dot(L.v, w.n))
		local was = Hit.smearAt
		if len(dir) > 4 and not (was and t - was.t < 1 and dot(was.n, w.n) > 0.9 and len(minus(w.at, was.p)) < 0.6 * clamp(len(dir) * 0.09, 0.8, 5)) then
			Hit.smearAt = { p = w.at, n = w.n, t = t }
			Fx.smear(w.at, w.n, unit(dir), 0.3, clamp(len(dir) * 0.09, 0.8, 5), 20, 0.35)
		end
		rumble(0.08, 0.2 + 0.02 * into)
		shake(0.12)
	end
	if t > (Hit.grindT or 0) then Hit.grindT = t + 0.4; sound("rubble", 0.55, w.at) end
end
local someone = buffer.create(16)
-- Flight wake. Alternate one vehicle / prop query, sweep the actual segments
-- since that kind was last sampled so a fast pass between frames still counts.
local wake = (function()
 local W={kind=2,at=0,last=-1,paths={[2]={},[3]={}},seen={},gc=0,cars=0,props=0,glass=0,breaks=0,notes=0}
 local up={0,0,1}
 local function clean()
  table.clear(W.paths[2]);table.clear(W.paths[3]);W.at=0;W.last=-1
 end
 local function radius(speed)
  return 4.5+9.5*math.sqrt(clamp((speed-28)/162,0,1))+clamp((speed-190)/55,0,3)
 end
 local function pressure(speed,d,mass,car)
  local k=clamp((speed-28)/162,0,1)
  local reach=radius(speed)
  local depth=clamp(1-d/reach,0,1)
  local wind=depth*depth*(.14+.86*k)*(1+.38*clamp((speed-190)/200,0,1))
  local weight=clamp(math.sqrt((car and 1500 or 55)/math.max(1,mass)),.22,1.45)
  return wind,math.min(car and 16 or 34,wind*weight*(car and 14 or 30))
 end
 local function closest(path,p)
  local best,q,segment=math.huge
  for _,leg in ipairs(path) do
   local v=minus(p,leg.a)
   local u=dot(v,leg.dir)
   -- Wait until the player actually reaches an object, not on approach.
   if u>=-.1 and u<=leg.size+.1 then
    local contact=along(leg.a,leg.dir,clamp(u,0,leg.size))
    local delta=minus(p,contact)
    local dd=dot(delta,delta)
    if dd<best then best,q,segment=dd,contact,leg end
   end
  end
  return math.sqrt(best),q,segment
 end
 local function affect(x,t,car,own)
  local e,p=x.e,x.p
  if e==own or e==me() or made[e] or Hit.mine[e] or (Hit.seen[e] or 0)>t then return false end
  if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",e)==true or call("ENTITY::IS_ENTITY_ATTACHED","h->b",e)==true then return false end
  local pop=call("ENTITY::GET_ENTITY_POPULATION_TYPE","h->u32",e)
  if not pop or pop>=7 then return false end
  local k=Hit.sort(e)
  if not k or k.story or k.kind~=(car and "car" or "obj") then return false end
  if car then
   if k.air or k.mass>13000 or Hit.saint(e) or call("ENTITY::_IS_ENTITY_FROZEN","h->b",e)==true then return false end
   local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",e)
   if not model or call("VEHICLE::IS_THIS_MODEL_A_TRAIN","u64->b",model)==true then return false end
  elseif L.eyes and L.eyes.full and L.eyes.full(e) then return false end
  local wind,s=pressure(x.leg.speed,math.max(0,x.d-math.min(k.r*.5,1.3)),k.mass,car)
  if s<.24 then return false end
  local _,_,wall=ray(x.q,p,1,me())
  if wall and wall<x.d-.35 then return false end
  local dir=x.leg.dir
  local side=unit(flat(minus(p,x.q)),unit(cross(dir,up),{1,0,0}))
  local impulse=along(along(scale(side,.85*s),dir,.28*s),up,(car and .43 or .64)*s)
  if car then
   call("PHYSICS::ACTIVATE_PHYSICS","h->",e)
   push(e,impulse)
   W.cars+=1
   if wind>.32 and x.leg.speed>=100 then
    local dx,dy=call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS","h,v3->v3",e,x.q[1],x.q[2],x.q[3])
    local pane=dx and dx<0 and 0 or 1
    if dy and dy<0 then pane+=2 end
    Hit.glass(e,pane);W.glass+=1
    if wind>.64 then Hit.glass(e,dy and dy<0 and 7 or 6) end
   end
  else
   local movable=call("OBJECT::_IS_DYNAMIC_OBJECT","h->b",e)==true and call("ENTITY::_IS_ENTITY_FROZEN","h->b",e)~=true
   local shatter=wind>.26 and x.leg.speed>=85
   if not movable and not shatter then return false end
   if movable then
    call("PHYSICS::ACTIVATE_PHYSICS","h->",e)
    push(e,impulse)
    W.props+=1
   end
   if shatter then
    call("OBJECT::BREAK_ALL_OBJECT_FRAGMENT_BONES","h->",e)
    W.breaks+=1
   end
  end
  W.seen[e]=t+1.1
  return true
 end
 local function step(from,t,speed)
  local delta=minus(L.p,from)
  local size=len(delta)
  if not L.on or not L.hero or L.hero.strike or L.slam or L.down or L.run or L.deep.on or speed<=28 or size<.05 or size>65 then clean();return end
  if t-W.last>.16 or t<W.last then clean() end
  W.last=t
  if t>=W.gc then
   W.gc=t+2
   for e,expiry in pairs(W.seen) do if expiry<t then W.seen[e]=nil end end
  end
  local leg={a=from,dir=scale(delta,1/size),speed=speed,size=size}
  for kind=2,3 do
   local path=W.paths[kind]
   if #path>=18 then table.remove(path,1) end
   path[#path+1]=leg
  end
  if t<W.at then return end
  W.at=t+clamp(6/speed,.018,.055)
  local kind=W.kind
  W.kind=5-kind
  local path=W.paths[kind]
  W.paths[kind]={}
  local middle=along(path[1].a,minus(L.p,path[1].a),.5)
  local span,fastest=0,speed
  for _,seg in ipairs(path) do span=math.max(span,len(minus(middle,seg.a)));fastest=math.max(fastest,seg.speed) end
  local car=kind==2
  local list=Near.list(middle,math.min(55,span+radius(fastest)+1.5),kind)
  local picks={}
  for i=1,math.min(#list,40) do
   local e=list[i]
   if not made[e] and not Hit.mine[e] and (W.seen[e] or 0)<=t and exists(e) then
    local p=coords(e)
    if p then
     local d,q,nearest=closest(path,p)
     if nearest and d<radius(nearest.speed)+1.3 then picks[#picks+1]={e=e,p=p,d=d,q=q,leg=nearest} end
    end
   end
  end
  if #picks==0 then return end
  table.sort(picks,function(a,b)return a.d<b.d end)
  local own=car and call("PLAYER::GET_PLAYERS_LAST_VEHICLE","->h")
  local n=0
  for i=1,math.min(12,#picks) do
   local x=picks[i]
   if (W.seen[x.e] or 0)<=t and affect(x,t,car,own) then n+=1 end
   if n>=(car and 5 or 8) then break end
  end
  if n>0 and t>(W.report or 0) and W.notes<50 then
   W.report=t+2;W.notes+=1
   log(string.format("flyby1: %.1fm/s cars=%d props=%d glass requests=%d fragment requests=%d",speed,W.cars,W.props,W.glass,W.breaks))
  end
 end
 return function(from,t,speed)
  if W.disabled then return end
  local ok,why=pcall(step,from,t,speed)
  if not ok then clean();W.disabled=true;log("flyby1: stopped safely: "..tostring(why)) end
 end
end)()

Hit.people = function(from)
	local s, t = len(L.v), now()
	for i = 0, 2 do
		local c0 = along(L.p, L.v, i * 0.07)
		buffer.fill(someone, 0, 0)
		local e
		if i == 2 then
			if s > 3 then
				local _, _, _, hit = ray(from, along(L.p, unit(L.v), 1), -1)
				e = hit and isPed(hit) and hit or nil
			end
		else e = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", c0[1], c0[2], c0[3], 2.6 + s * 0.03, true, true, someone, false, false, false, false) == true
			and buffer.readstring(someone, 0, 16) or nil end
		local k = e and not made[e] and (Hit.seen[e] or 0) < t and Hit.sort(e)
		local c = k and coords(e)
		if c then
			local way = minus(L.p, from)
			local l2 = dot(way, way)
			local u = l2 > 1e-6 and clamp(dot(minus(c, from), way) / l2, 0, 1) or 1
			local q = along(from, way, u)
			local d = minus(q, c)
			local far, high = len(flat(d)), math.abs(d[3])
			local n = unit(along(scale(unit(flat(d), { 0, 0, 0 }), 0.45), unit(L.v, L.f), -1), scale(L.f, -1))
			if far < (L.hero and 0.85 or 0.6) and high < (L.hero and 1.25 or 1.7) then
				if not Hit.touch(e, n, along(c, d, 0.5)) and not k.story then
					local into = -dot(L.v, n)
					if into > 0 then L.move.turn("wreck", along(L.v, n, into * 0.8)) end
				end
			elseif L.hero and s > 30 and far < 3 and high < 2.6 and not k.story and not ray(q,c,1,me()) then
				Hit.seen[e] = t + 1.5
				Hit.give(e, k, along(along(along(velocity(e), unit(flat(d), { 0, 0, 0 }), -clamp(s*.057,2.5,10)), unit(L.v), math.min(9,s*.07)), { 0, 0, 1 }, clamp(s*.023,1.4,4)))
			end
		end
	end
	wake(from,t,s)
end
Hit.around = function(dt)
	Hit.side = (Hit.side + 1) % 16
	local s, t = len(L.v), now()
	if not L.hero then
		for i = 0, 3 do
			local a = (Hit.side % 2 + i * 2) * PI / 4
			local d = { math.cos(a), math.sin(a), 0 }
			local from = { L.p[1], L.p[2], L.p[3] - 0.35 }
			local q, n, far, e = ray(from, along(from, d, 2.6), 2)
			if q and e and not Hit.mine[e] and (Hit.seen[e] or 0) < t then
				n = scale(d, -1)
				local closing = dot(minus(velocity(e), L.v), n)
				if closing > 2.5 and far < 0.55 + closing * dt * 2.5 then Hit.touch(e, n, q) end
			end
		end

	end
end
Hit.ahead = function(ip)
	local s, t, h = len(L.v), now(), L.hero
	if h then
		if s < 18 or t < h.burst + 0.2 then return end
		local steep = h.dir[3] > CFG.poise.up
		local q, n, _, e = Hit.ray(L.p, along(L.p, L.v, (steep and CFG.poise.lead or 0.27) + 1 / s))
		if not q then
			buffer.fill(someone, 0, 0)
			local c0 = along(L.p, L.v, 0.22)
			if call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", c0[1], c0[2], c0[3], 1.6, true, true, someone, false, false, false, false) == true then
				e = buffer.readstring(someone, 0, 16)
				if made[e] or (Hit.seen[e] or 0) > t then e = nil end
			end
		end
		local k = e and Hit.sort(e)
		if k and not k.story then
			if not L.hurt and not (steep and k.kind == "car" and Hit.saint(e)) then Hit.ram(nil, k) end
		elseif q and dot(n, h.dir) < -0.55 and n[3] < 0.6 then L.guard = t end
		return
	end
	if L.slam then return end
	local want = len(ip) > 0.25 and ip or s > 2 and flat(L.v) or nil
	if not want then return end
	local d = unit(want)
	local q, n, _, e = Hit.ray(L.p, along(L.p, d, 0.75 + 0.3 * s))
	if q and math.abs(n[3]) < 0.5 and dot(n, d) < -0.6 and dot(n, L.f) < -0.5 and not (e and Hit.sort(e) and s > 3) then L.brace = t end
end
Hit.tick = function(dt)
	local t = now()
	Hit.passTick(dt)
	if next(Hit.hulks) then hulks(t) end
	local left = 3
	local i = 1
	while left > 0 and Hit.blasts[i] do
		local b = Hit.blasts[i]
		if t >= b.t then
			left = left - 1
			table.remove(Hit.blasts, i)
			local c = b.e and exists(b.e) and coords(b.e)
			local at = c and plus(c, b.off) or b.at
			local held = false
			for _, m in ipairs(Hit.flying()) do
				local p = m.kind == "car" and m.e ~= b.e and exists(m.e) and coords(m.e)
				if p and len(minus(p, at)) < 12 then held = true; break end
			end
			for e in pairs(Hit.mine) do
				local p = exists(e) and coords(e)
				if p and len(minus(p, at)) < 12 then held = true; break end
			end
			if held then
			elseif len(minus(at, L.p)) > 3.5 then
				Hit.guard(at)
				Hit.near(at)
				L.world.ownT, Hit.ownT = now(), now()
				call("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", at[1], at[2], at[3], 0, b.k * CFG.dent, false, true, 0)
			elseif c and t - b.t < 0.3 then
				b.t0 = b.t0 or b.t
				if t - b.t0 < 0.4 then b.t = t + 0.03; Hit.blasts[#Hit.blasts + 1] = b end
			end
		else i = i + 1 end
	end
	for e, o in pairs(Hit.saved) do
		if Hit.mine[e] then o.t = math.max(o.t, t + 3) end
		if t > o.t or not exists(e) then Hit.unspare(e)
		else
			local engine, body = call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", e) or 1, call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", e) or 1
			if (engine < o.engine or body < 0.95) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true then
				if engine < o.engine then call("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", e, o.engine) end
				if o.crushed then
					o.body = math.min(o.body, body)
				elseif body < 0.95 then call("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", e, 1) end
				if o.engine > 0.5 then call("VEHICLE::SET_VEHICLE_PETROL_TANK_HEALTH", "h,f32->", e, 1) end
			end
		end
	end
	for i = #Hit.hold, 1, -1 do
		local o = Hit.hold[i]
		if t > o.t or not exists(o.e) then table.remove(Hit.hold, i)
		else
			o.v[3] = o.v[3] - 9.8 * dt
			setVelocity(o.e, o.v)
			if o.w then call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", o.e, o.w[1], o.w[2], o.w[3]) end
		end
	end
	for i = #Hit.tests, 1, -1 do
		local o = Hit.tests[i]
		if t > o.t then
			table.remove(Hit.tests, i)
			local p = exists(o.e) and coords(o.e)
			if p then
				local moved = len(minus(p, o.p)) > 0.05 or len(velocity(o.e)) > 0.4
				if moved then Hit.gives[o.k.model] = true
				elseif Hit.gives[o.k.model] == nil then Hit.fixed[o.k.model] = true; Hit.what[o.e] = false end
				if Hit.all <= 60 then log("hit: an object of radius " .. string.format("%.1f", o.k.r) .. (moved and " moves" or " stands firm")) end
			end
		end
	end
end
Hit.off = function()
	Hit.blasts, Hit.sent = {}, {}
	Hit.solidOff()
	Hit.hold, Hit.tests, Hit.what, Hit.seen, Hit.n, Hit.wall, Hit.drop = {}, {}, {}, {}, 0, nil, nil
	L.hurt, L.stun, L.stop, L.guard, L.brace, L.thrust, L.toss = nil, nil, nil, nil, nil, nil, nil
end

E.someone = someone
end
