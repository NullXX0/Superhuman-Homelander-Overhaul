-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt




return function(E)
local call, now, log, L, S, BTN, CFG, Anim, Tk, Hit, Fx, Cam = E.call, E.now, E.log, E.L, E.S, E.BTN, E.CFG, E.Anim, E.Tk, E.Hit, E.Fx, E.Cam
local clamp, smooth, ease, len, unit, scale, along, plus, minus, mix, dot, flat, wrap, yawOf = E.clamp, E.smooth, E.ease, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.dot, E.flat, E.wrap, E.yawOf
local exists, coords, me, ray, SOLID, setCoords, setRotation, setVelocity, gravity, J = E.exists, E.coords, E.me, E.ray, E.SOLID, E.setCoords, E.setRotation, E.setVelocity, E.gravity, E.J
local act, bodyIs, bodyBusy, sound, rumble, shake, dust, pad, key, spring, drift = E.act, E.bodyIs, E.bodyBusy, E.sound, E.rumble, E.shake, E.dust, E.pad, E.key, E.spring, E.drift
local C = CFG.seize
local X = { said = 0 }
local SOON = 0.1
local SHUT, OPEN, HIT, WOUND, LET = 0.16, 0.38, 0.16, 0.25, 0.1
local NECK, BACK, FIST = { 0, 0.012, 0.033 }, 0.1, 0.14

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: held by hand, " .. string.format(...)) end end
local function yes(name, e) return call(name, "h->b", e) == true end
local function ready() return C.far > 0 and Anim.of("gtake").ready and Anim.of("ghold").ready and Anim.of("gcarry").ready and Anim.of("gthrow").ready and Anim.of("ghit").ready and Anim.of("gwind").ready and Anim.of("neckin").ready and Anim.of("neck1").ready and Anim.of("neckfly").ready end
local function own(e, p) local x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", e, p[1], p[2], p[3]); return x and { x, y, z } or nil end
local function bone(e, n) local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0); return x and { x, y, z } or nil end

X.feel = function()
	local o = X.o
	if not o or o.at ~= "hold" or o.save or not o.m.hung or not exists(o.m.e) then return end
	local e, t = o.m.e, now()
	local a, c = L.bone("SKEL_R_Hand"), L.bone("SKEL_R_Forearm")
	local fist = a and c and along(a, unit(minus(a, c)), FIST)
	o.arm = fist and unit(minus(c, a)) or nil
	local f = fist and own(me(), fist)
	if f and len(f) < 1.7 then o.fistWas, o.fist = o.fist or f, f end
	local p = bone(e, "SKEL_Neck0")
	local n = p and own(e, p)
	if n and len(n) > 0.15 and len(n) < 0.95 and not o.m.hung.lost then o.neck = o.neck and mix(o.neck, n, 0.6) or n end
	if fist and n and o.rel and t - o.holdT > (o.shut or 0.16) + 0.1 then
		local x = own(e, fist)
		local off = x and len(minus(x, plus(n, o.rel)))
		if off then
			o.off, o.sum, o.many = math.max(o.off or 0, off), (o.sum or 0) + off, (o.many or 0) + 1
			if off > 0.15 then o.bad = (o.bad or 0) + 1 end
		end
	end
end
X.glue = function(p, r, f, u)
	local o = X.o
	if not o or o.at ~= "hold" or not o.m.hung or not exists(o.m.e) then return end
	if o.save then L.save.glue(o, p, r, f, u); return end
	local m, h = o.m, o.m.hung
	local hl = o.fist or { 0.12, 0.62, 0.42 }
	local step = o.fistWas and minus(hl, o.fistWas) or { 0, 0, 0 }
	local most = (o.windT or o.outT) and 0.6 or 0.14
	if len(step) > most then step = scale(step, most / len(step)) end
	hl = along(hl, step, 0.8)
	local fist = along(along(along(p, r, hl[1]), f, hl[2]), u, hl[3])
	o.d = minus(fist, L.p)
	local a, b, y = h.a[1], h.a[2], h.yaw
	local r0, f2 = { math.cos(y), math.sin(y), 0 }, { -math.sin(y) * math.cos(a), math.cos(y) * math.cos(a), math.sin(a) }
	local u0 = E.cross(r0, f2)
	local r2, u2 = along(scale(r0, math.cos(b)), u0, -math.sin(b)), along(scale(u0, math.cos(b)), r0, math.sin(b))
	local n, q = o.neck or { 0, 0, 0.5 }, o.rel or NECK
	local want = along(along(along(fist, r2, -q[1] - n[1]), f2, -q[2] - n[2]), u2, -q[3] - n[3])
	local function of(v) return { dot(v, r), dot(v, f), dot(v, u) } end
	local at = of(minus(want, p))
	o.start = o.start or of(minus(m.p, p))
	local k = smooth((now() - o.holdT) / (o.shut or 0.16))
	if k < 1 then at = mix(o.start, at, k) end
	m.p = along(along(along(p, r, at[1]), f, at[2]), u, at[3])
	local x, y_, z = E.angles(of(r2), of(f2), of(u2))
	call("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.e, o.foot and o.player or E.carrier.e, -1, at[1], at[2], at[3], x, y_, z, false, false, false, false, 2)
end

local function gone(o, why, v, own)
	if X.o ~= o then return end
	X.o = nil
 if o.foot then L.footArms.release(why=="a throw" and .32 or 0) end
 if o.foot and o.m.hung and not exists(o.m.e) then Tk.unhang(o.m) end
	L.pin.off(why)
	L.dip.off(type(why) == "string" and why or nil)
	local m = o.m
	if o.safe and exists(m.e) then o.safe = false; call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", m.e, 0, false) end
	Hit.mine[m.e] = nil
	Hit.seen[m.e] = now() + 0.5
	L.chase.parts(o)
	if exists(m.e) then
		if not m.hung and o.pull then
			gravity(m.e, true)
			if not yes("ENTITY::IS_ENTITY_DEAD", m.e) then Tk.fling(m.e, 0, 700, 1800); Tk.wake(m.e, nil, true) end
		end
		local held = m.hung ~= nil
		if m.hung then
			local lx, ly, lz = call("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", m.e, 2)
			if yes("ENTITY::IS_ENTITY_ATTACHED", m.e) then call("ENTITY::DETACH_ENTITY", "h,b,b->", m.e, true, true) end
			local q, n = ray(L.p, along(m.p, unit(minus(m.p, L.p)), 0.4), SOLID, m.e)
			if q then m.p = along(q, n, 0.45); setCoords(m.e, m.p) end
			local h = m.hung
			if why == "on their feet" then Tk.unhang(m); gravity(m.e, true); Tk.calm(m.e); L.save.stands(o); return end
			if why == "let go" and not v and not L.hero then
				m.phase, m.kind, m.v, m.r = "hold", "ped", scale(L.v, o.low and 0 or 0.5), m.r or 0.8
				if L.combo.gentle(m) then
					call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", m.e, false)
					if L.dread then L.dread.free(m.e, "feet") end
					say("let go after %.1f s, onto their feet", now() - o.t0)
					return
				end
			end
			if lx and math.abs(lx) + math.abs(ly) > 0.3 then setRotation(m.e, lx, ly, lz) end
			Tk.unhang(m, v ~= nil, why == "into the ground")
			gravity(m.e, true)
			if v and not m.dead then Tk.wake(m.e, h) end
			if not m.dead and not v then
				local low = E.groundUnder(m.p, 30) < 5
				Tk.fling(m.e, 0, low and 700 or 2200, low and 1800 or 4500)
				Tk.wake(m.e, h, true)
			end
		end
		Tk.calm(m.e)
		call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", m.e, false)
		if L.dread and (held or o.pull) and why ~= "into the ground" then L.dread.free(m.e, v and "thrown" or "fall") end
		if v then L.fights.throws(m.e, m.p, v, nil, own)
		elseif held then setVelocity(m.e, scale(L.v, 0.9)) end
	end
	say("%s after %.1f s, %d blows, the fist was %.2f m off their collar on the average, %.2f at most, %.0f %% of the pictures more than 15 cm%s%s", why, now() - o.t0, o.n, (o.sum or 0) / math.max(o.many or 1, 1), o.off or 0, 100 * (o.bad or 0) / math.max(o.many or 1, 1), (o.bad or 0) > 0.05 * (o.many or 1) and ": BAD" or "", v and string.format(", thrown at %.0f m/s, wound up to %.2f", len(v), o.k or 0) or "")
end
X.off = function(why) if X.o then gone(X.o, type(why) == "string" and why or "off") end X.mute = nil end

local function guards(o, on)
	if (o.safe or false) == on or not exists(o.m.e) then return end
	o.safe = on
	call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", o.m.e, on and 0xFFFF or 0, false)
end
local function lets()
	local b = BTN.hand
	if b.hit then b.spent = true; return true end
	return false
end
local function presses(o, t)
	local x, y, rt = pad("X") or key("F"), pad("Y") or key("Z"), pad("RT") or E.Pad.vk(1)
	if x and not o.raw then o.asks.x = t end
	if y and not o.y then o.asks.y = t end
	if rt and not o.rt then o.asks.rt = t end
	o.raw, o.y, o.rt = x, y, rt
	return x, y, rt
end
local function asked(o, n, t)
	local a = o.asks[n]
	if not a or t - o.holdT < SOON then return false end
	o.asks[n] = nil
	if a < o.holdT and t - o.holdT < SOON + 0.1 then say("%s, pressed %.2f s before the hand had them, counts", n, o.holdT - a) end
	return math.max(o.holdT - a, a > o.holdT and t - a or 0) < C.early
end
local function takes(cam, him, hangs)
	if X.o or L.board.o or not ready() or L.state.at ~= "hover" and L.state.at ~= "fast" or L.slam or L.stun or L.combo.busy() or L.force.open or not L.rights.may("seize") then return false end
	local h = L.hero
	if L.pin.o then
		if not L.pin.o.freed then return false end
		L.pin.o.over = true
		L.pin.off("up again")
	end
	if h and (h.strike or h.wall) or him and not L.fights.fits(him) then return false end
	local now_ = now()
	if not him and now_ < (X.lookT or 0) then return false end
	X.lookT = now_ + 0.08
	local pull = nil
	for _, m in ipairs(E.H() and E.H().list or {}) do
		if m.human and not m.dead and exists(m.e) and len(minus(m.p, L.p)) < 40 and (not pull or len(minus(m.p, L.p)) < len(minus(pull.p, L.p))) then pull = m end
	end
	if him then pull = nil end
	local g = E.H()
	if g and (g.windT or g.go or L.force.row) then return false end
	local e, kind, way = him or pull and pull.e, "ped", nil
	if pull then
		local other, p
		if not hangs then other, p = L.chase.beside(cam, L.p, "ped") end
		way = other and L.fights.fits(other) and L.chase.route(L.p, p, other)
		if way then e, pull = other, nil end
	elseif hangs then return false
	elseif g and not him then
		local car
		for _, m in ipairs(g.list) do if m.kind == "car" and (not car or m.r > car.r) then car = m end end
		if car then
			if L.haul.from(car) then return true end
			BTN.hand.spent = true
			rumble(0.12, 0.4)
			return false
		end
	end
	local stays = g and (pull or way)
	if not e then
		e, kind, way = L.chase.whom(cam)
		if not e then X.lookT = now_ + 0.3 end
		if e and kind == "car" then return L.haul.begins(e, way, cam) end
	end
	local p = e and coords(e)
	if not p then return false end
	way = way or pull and {} or L.chase.route(L.p, p, e)
	if not way then return false end
	local t = now()
	if stays then
		if pull then
			if pull.hung then Tk.unhang(pull) end
			Tk.leave(pull)
			Tk.fling(pull.e, 0, 700, 1800)
		end
	elseif E.H() then
		local all = E.H().list
		for i = #all, 1, -1 do all[i].stuck = t; Tk.putDown(all[i]) end
	end
	local d = len(minus(p, L.p))
	local fast, came = len(L.v), L.v
	local passes = h ~= nil and not pull and L.chase.passes(p, way)
	if h and not pull and not passes then E.heroOff(); h = nil end
	local wait = passes and 99 or h and 0.05 or pull and clamp(d / 40, SHUT, 0.6) or 99
	if BTN.gun then L.arms.empty("somebody in the hand") end
	X.o = { m = { e = e, p = p, v = { 0, 0, 0 }, human = true, seed = 6 * math.random() }, t0 = t, shutT = t + wait, n = 0, at = "take", from = p, nearT = t + 6 + 5 * math.random(), pull = pull ~= nil, far = d, raw = true, y = true, rt = true, asks = {}, came = scale(came, math.min(1, 120 / math.max(fast, 1))), e = e, passes = passes or nil,
		quiet = hangs }
	X.mute = true
	L.pass.off()
	Hit.mine[e] = true
	local o = X.o
	guards(o, true)
	L.chase.rides(o)
	if passes then L.chase.aims(o, p) elseif not pull then L.chase.starts(o, way, o.came) end
	o.rush = not h and not pull and d > 5 and Anim.of("frush").ready
	if o.rush then
		act("frush", 0.09)
		L.bend.pulse(-0.06, 0.05, 0.25)
		dust(along(L.p, L.f, -0.5), 1.6, 1, 0.4)
	elseif pull and not h then o.reached = true; act("gtake", 0.07, math.max(0, SHUT - wait) / Anim.of("gtake").s, true) end
	if not o.ride then call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", e, me(), 400, 0, 0, 0) end
	sound("whoosh", 0.7, L.p)
	rumble(0.05, 0.15)
	say("somebody %.1f m away%s%s", d, pull and ", out of the telekinesis" or #way > 0 and ", not straight" or "", passes and string.format(", in passing at %.0f m/s, there in %.2f s", h.speed, o.home.s) or "")
	return true
end
X.after = function(cam, e)
	local b, t = BTN.hand, now()
	BTN.flies, BTN.gate = true, nil
	L.rights.fresh()
	b.down, b.raw, b.seen, b.since = true, true, t, t
	b.spent = takes(cam, e) or takes(cam)
	if not (pad("LB") or key("G")) then b.down = false end
	return b.spent
end
X.asks = function(cam)
	local b, t = BTN.hand, now()
	if b.hit then b.spent = false end
	if X.o then return true end
	if not b.down or b.spent or t - b.since > 6 then return false end
	if takes(cam) then b.spent, BTN.grab.spent = true, true; return true end
	if b.hit and E.H() then BTN.no() end
	if b.hit and not E.H() and not L.eyes.o and not BTN.gun and L.rights.may("seize") then
		BTN.no()
	end
	return false
end
X.hands = function(o, t)
	local m = o.m
	local e = m.e
	L.pin.off("into the telekinesis")
	L.dip.off("into the telekinesis")
	X.o = nil
	if o.safe then o.safe = false; call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", e, 0, false) end
	L.chase.parts(o)
	local q, n = ray(L.p, along(m.p, unit(minus(m.p, L.p)), 0.4), SOLID, e)
	Tk.unhang(m)
	if q then setCoords(e, along(q, n, 0.45)) end
	setVelocity(e, L.v)
	Hit.mine[e] = nil
	E.takeEntity(e, "ped", L.p, 1, 0)
	for _, k in ipairs(E.H() and E.H().list or {}) do if k.e == e then k.v = L.v end end
	S.throw, S.miss = nil, nil
	BTN.grab.spent = true
	if not L.hero then act("gdrop", 0.1, nil, true) end
	say("over to the telekinesis after %.1f s", t - o.t0)
end
X.digs = function(cam)
	X.lookT = nil
	if not takes(cam, nil, true) or not X.o then return false end
	X.o.dig = true
	return true
end
local function cradles(o, t)
	local b = BTN.hand
	if o.quiet or not b.down or t - b.since < C.cradle - 0.02 and not o.passes or not L.save.can(o.m.e) then return nil end
	o.young = t - b.since < C.cradle or nil
	return L.save.needs(o.m.e) or "asked"
end
local function shuts(o, t)
	local m = o.m
	if L.chase.seated(o) then
		L.chase.plucks(o)
		if t - o.shutT < 0.2 and not L.hero then return end
		if L.chase.seated(o) then gone(o, "they stay in the saddle"); return end
	end
	m.p = coords(m.e) or m.p
	local far = len(minus(m.p, L.p))
	if not L.hero and far > 2.6 and not o.pull and o.way and (o.again or 0) < 1 then
		local way = L.chase.route(L.p, m.p, m.e)
		if not way then gone(o, "something is between"); return end
		o.again, o.shutT, o.last, o.reached = (o.again or 0) + 1, t + 99, nil, nil
		L.chase.starts(o, way, scale(minus(m.p, L.p), 4))
		return
	end
	o.came = E.velocity(m.e)
	if far > (L.hero and (o.pull and 30 or 3.4 + 0.02 * len(L.v)) or 2.6) or (not o.foot and not L.carried) or not Tk.hang(m) then gone(o, "the hand closed on air"); return end
	local s = m.hung.s
	if s then s.used, m.hung.s = false, nil end
	if m.hung.pinned then call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.e, false); m.hung.pinned = nil end
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", m.e, false)
	o.shut = clamp(far / (40 + len(L.v)), 0.14, 0.32)
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", m.e, true)
	call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", m.e, J("WEAPON_UNARMED"), true, 0, false, false, 0)
	o.dir, o.fly, o.way, o.home = nil, nil, nil, nil
	o.at, o.holdT, o.from, o.yaw, o.fast = "hold", t, m.p, m.hung.yaw, L.hero and 1 or 0
	if o.save then L.chase.parts(o); L.save.takes(o); return end
	Tk.play(m.hung, "neckin", 0.08)
	if m.human and not m.dead then L.dread.held(m.e) end
	sound("shove", 0.6, m.p)
	sound("touch", 0.8, m.p)
	rumble(0.12, 0.5)
	shake(0.18)
	if L.hero then
		shake(0.35); L.bend.pulse(-0.05, 0.04, 0.2)
		sound("body", 0.6, m.p)
	elseif not o.foot then L.move.push("seize", along(L.v, { 0, 0, 1 }, 3.2)) end
	L.chase.parts(o)
	L.crowd.event("person", m.p, nil, m.e)
end

X.first = function(dt)
	if not X.mute then return end
	local busy = X.o ~= nil
	if not busy and not (pad("Y") or pad("X") or pad("RT") or key("Z") or key("F") or E.Pad.vk(1)) then X.mute = nil; return end
	for _, n in ipairs({ "slam", "fire" }) do BTN[n].hit, BTN[n].down, BTN[n].up = false, false, false end
	local o = X.o
	if not o or o.at ~= "take" then return end
	presses(o, now())
	local why = not o.pull and L.chase.calls(o)
	if why then
		if not L.hero then L.chase.coasts(o) end
		gone(o, "not after all, " .. why)
		return
	end
	if L.hero then if not o.passes and not o.pull and not o.last then gone(o, "off in the fast flight") end return end
	local p = coords(o.m.e)
	if not p then return end
	if o.passes then
		o.passes, o.home, o.t0, o.shutT = nil, nil, now(), now() + 99
		local way = L.chase.route(L.p, p, o.m.e)
		if not way then gone(o, "something is between"); return end
		L.chase.starts(o, way, scale(L.v, math.min(1, 120 / math.max(len(L.v), 1))))
	end
	if o.pull then
		local left = math.max(o.shutT - now(), dt)
		local go = plus(L.v, scale(minus(along(along(L.p, L.f, 0.8), { 0, 0, 1 }, -0.1), p), 1 / left))
		if len(go) > 110 then go = scale(go, 110 / len(go)) end
		gravity(o.m.e, false)
		setVelocity(o.m.e, go)
		return
	end
	L.chase.apart(o)
	local dir = unit(flat(minus(p, L.p)), L.f)
	local v = E.velocity(o.ride or o.m.e) or { 0, 0, 0 }
	local goal = along(along(p, dir, -0.85), { 0, 0, 1 }, 0.25)
	local t = now()
	local was = L.p
	if not o.last then
		local rest = L.chase.step(o, goal, v, dt)
		if not rest or not (rest < math.max(1.2, 0.17 * o.s)) and t - o.t0 > 6 then
			L.move.turn("seize", scale(o.go or L.v, math.min(1, 40 / math.max(len(o.go or L.v), 1))))
			gone(o, rest and "they are too fast" or "there is no way to them")
			return
		end
		if rest < math.max(1.2, 0.17 * o.s) and not L.chase.sees(o.m.e, p) then L.chase.coasts(o); gone(o, "something is between"); return end
		if rest < math.max(1.2, 0.17 * o.s) then
			o.last, o.shutT = true, t + clamp(1.6 * rest / math.max(o.s, 1), SHUT, 0.3)
		end
	else
		local b = BTN.hand
		if not o.reached and not o.quiet and C.cradle > 0 and L.save.can(o.m.e) then
			if b.down and t - b.since < C.cradle then o.waits, o.shutT = true, math.max(o.shutT, b.since + C.cradle + SHUT + 0.02)
			elseif o.waits then o.waits, o.shutT = nil, math.min(o.shutT, t + SHUT + 0.02) end
		end
		local left = math.max(o.shutT - t, dt)
		if left < 0.08 then L.chase.plucks(o) end
		if not o.reached and left <= SHUT + 0.02 then o.reached = true; o.save = cradles(o, t); if o.save then act("gsavein", 0.1, 0, true) else act("gtake", 0.08, math.max(0, SHUT - left) / Anim.of("gtake").s, true) end end
		L.p = E.slide(L.p, along(scale(minus(goal, L.p), clamp(dt / left, 0, 1)), v, dt), true)
	end
	if o.rush and not o.reached and not bodyIs("frush") then act("frush", 0.12) end
	o.dir, o.fly = dir, scale(minus(L.p, was), 1 / math.max(dt, 0.004))
	L.move.lead("seize", { 0, 0, 0 })
end
X.flies = function(dt)
	local o, h = X.o, L.hero
	if not o or o.at ~= "take" or not o.passes or not h then return false end
	local p = coords(o.m.e)
	if not p then return false end
	L.chase.apart(o)
	local v, left = E.velocity(o.ride or o.m.e) or { 0, 0, 0 }, o.home.hitT - now()
	if left < 0.08 then L.chase.plucks(o) end
	local dir = unit(flat(minus(p, L.p)), h.dir)
	local goal = along(along(along(p, v, math.max(left, 0)), dir, -0.6), { 0, 0, 1 }, 0.75)
	if left < 0.3 and not o.reached then o.reached = true; o.save = cradles(o, now()) end
	local how = L.chase.homes(o, goal, dt)
	if how == "here" then o.shutT = now()
	elseif not how then
		local came = scale(L.v, math.min(1, 120 / math.max(len(L.v), 1)))
		say("not in passing: they turn round")
		E.heroOff()
		o.passes, o.home, o.came, o.t0 = nil, nil, came, now()
		local way = L.chase.route(L.p, p, o.m.e)
		if not way then L.move.turn("seize", scale(came, math.min(1, 40 / math.max(len(came), 1)))); gone(o, "something is between"); return false end
		L.chase.starts(o, way, came)
		return false
	end
	return true
end
X.homing = function() return X.o ~= nil and X.o.at == "take" and X.o.passes == true and L.hero ~= nil end

local function carries(o, t, dt)
	local m = o.m
	local h, hero = m.hung, L.hero
	local burnt = o.glare and o.glare.goneT
	if not m.dead and yes("ENTITY::IS_ENTITY_DEAD", m.e) then m.dead = true; if not burnt then gone(o, "they are dead"); return false end end
	if not o.safe and not burnt and t > (o.openT or 0) then guards(o, true) end
	if o.save then if not L.save.carries(o, t, dt) then gone(o, "the carrier is gone"); return false end return true end
	local pin = L.pin.o
	o.fast = (o.fast or 0) + ((hero and 1 - (hero.rear and smooth(hero.rear.k * 1.6) or 0) or 0) - (o.fast or 0)) * ease(pin and 16 or 6, dt)
	local d = o.d or scale(L.f, 0.65)
	local out = flat(d)
	local reach = len(out)
	local yaw = pin and wrap(yawOf(pin.line) + math.pi) or hero and not o.windT and yawOf(scale(unit(flat(L.v), L.f), -1)) or reach > 0.25 and yawOf(scale(out, -1)) or wrap(L.yaw + math.pi)
	o.yaw = wrap(o.yaw + 0.9 * wrap(L.yaw - (o.lookT and o.look or L.yaw)))
	o.look, o.lookT = L.yaw, t
	o.yaw = wrap(o.yaw + wrap(yaw - o.yaw) * ease(o.windT and 22 or 9, dt))
	h.yaw = o.yaw
	local f, r = { -math.sin(o.yaw), math.cos(o.yaw), 0 }, { math.cos(o.yaw), math.sin(o.yaw), 0 }
	local go = scale(minus(L.v, o.v or L.v), 1 / math.max(dt, 0.004))
	o.v = L.v
	if len(go) > 45 then go = scale(unit(go), 45) end
	if pin then go = { 0, 0, 0 } end
	o.go = mix(o.go or { 0, 0, 0 }, go, ease(9, dt))
	go = scale(o.go, 0.013)
	local s = len(L.v)
	if s > 1 and not pin then go = along(scale(go, 1 - 0.6 * o.fast), L.v, math.min(0.014, 0.85 / s) * (1 - o.fast)) end
	if pin then spring(h.a, h.av, { pin.tilt + 0.03 * drift(t * 1.6, m.seed), 0.04 * drift(t * 1.3, m.seed + 4), 0 }, 130, 0.8, dt)
	elseif L.dip.k > 0.05 then spring(h.a, h.av, { 1.2 + 0.16 * drift(t * 9, m.seed), 0.22 * drift(t * 7, m.seed + 4), 0 }, 90, 0.5, dt)
	else spring(h.a, h.av, { clamp(-dot(go, f), -0.95, 0.95) + BACK + (1.21 - (hero and math.asin(clamp(L.v[3] / math.max(s, 1), -1, 1)) or 0)) * o.fast + 0.05 * drift(t * 1.6, m.seed), clamp(dot(go, r), -0.7, 0.7) + 0.05 * drift(t * 1.3, m.seed + 4), 0 }, 40, 0.5, dt)
		local ahead, up = o.arm and dot(o.arm, f) or -1, o.arm and o.arm[3] or 0
		if not o.windT and ahead > -0.1 and ahead * ahead + up * up > 0.3 then
			local at = math.atan2(up, ahead)
			local to = clamp(h.a[1], at - 0.6, at + 0.6)
			if to ~= h.a[1] then
				local step = clamp(to - h.a[1], -14 * dt, 14 * dt)
				h.a[1] = h.a[1] + step
				if h.av[1] * step < 0 then h.av[1] = 0 end
			end
		end
	end
	o.rel = NECK
	m.v = L.v
	L.dip.tick(m, dt)
	if not o.foot and not L.carried then gone(o, "the carrier is gone"); return false end
	if o.glare then L.glare.keeps(o, t); L.glare.view(o, t); return true end
	local want = pin and pin.dive and (pin.hit and "neckcrash" or "neckdive") or o.fast > 0.5 and "neckfly" or "neck1"
	local id = h.c and h.c.id
	if id == "neckin" and t - h.t < h.c.s - 0.12 then
	elseif want ~= "neck1" then if id ~= want then Tk.play(h, want, want == "neckcrash" and 0.12 or 0.35) end
	elseif id ~= "neck1" and id ~= "neck2" or t > (h.next or 0) then
		if Tk.play(h, id == "neck1" and math.random() < 0.6 and "neck2" or "neck1", 0.25) then h.next = t + 3 + 3 * math.random() end
	end
	if not Tk.insists(h, t) and not pin then gone(o, "the game keeps them: they take no clip"); return false end
	if t > (h.cry or 0) then
		h.cry = t + ((L.ground > 25 and 2.4 or 4.5) + 2 * math.random()) * Tk.breath(m.e)
		Tk.cry(m.e, nil, true)
	end
	return true
end
local function aims(cam, p)
	local q = ray(along(cam.p, cam.f, 3), along(cam.p, cam.f, 220), SOLID)
	local d = minus(q or along(cam.p, cam.f, 220), p)
	return q and len(d) > 3 and dot(d, cam.f) > 0.5 * len(d) and unit(d) or unit(cam.f)
end
local function throws(o, t, cam)
	local k = o.k or 0
	local dir = aims(cam, o.m.p)
 if o.foot then
  local start=along(cam.p,cam.f,math.max(0,dot(minus(o.m.p,cam.p),cam.f))+.05)
  local wall=ray(start,along(cam.p,cam.f,220),SOLID,o.e)
  if wall then
   local path=minus(wall,o.m.p)
   if len(path)>.3 and dot(path,cam.f)>.25*len(path) then dir=unit(path,cam.f) end
  end
 end
	local v = scale(dir, C.throw + (C.throw_full - C.throw) * k)
	local own = len(L.v) > 3 and L.v or { 0, 0, 0 }
	local to = not o.foot and L.chase.guides(cam, o.m.p, len(v), own, CFG.fight.drag, "thrown by hand")
	if to then dir, v = to, scale(to, len(v)) end
	v = plus(v, own)
	local p = o.m.p
	sound("shove", 0.8 + 0.3 * k, p)
	sound("whoosh", 1.1, p)
	if k > 0.4 then sound("hammer", 0.4 + 0.4 * k, p) end
	rumble(0.18 + 0.1 * k, 0.6 + 0.4 * k)
	shake(0.35 + 0.5 * k)
	Cam.kick = math.max(Cam.kick or 0, 5 + 5 * k)
	L.bend.pulse(-0.06 - 0.08 * k, 0.04, 0.25)
	for i = 0, 2 do dust(along(p, dir, 0.8 * i), (0.7 + 0.4 * i) * (1 + 0.5 * k), 1, 0.4 - 0.08 * i) end
	if not (L.hero or o.foot) then L.move.push("seize", along(L.v, dir, -2 - 3 * k)) end
	Tk.cry(o.m.e)
	L.crowd.event("throw", p, nil, o.m.e)
	gone(o, "a throw", v, own)
end
local function against(o)
	if L.pin.o or L.hero or C.against <= 0 then return false end
	local m = o.m
	local way = unit(flat(minus(m.p, L.p)), L.f)
	local a = { m.p[1], m.p[2], m.p[3] - 0.25 }
	local q, n, _, e = ray(a, along({ a[1], a[2], a[3] - 0.35 }, way, C.against), SOLID, m.e)
	if not q then return false end
	local k = e and Hit.sort(Hit.whole(e))
	if k and k.kind == "car" then
		e = Hit.whole(e)
		local pop = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)
		if Hit.saint(e) or Hit.mine[e] or pop == 7 or pop == 8 and not Hit.lone(e) then return false end
		Hit.wreck(e, q, 7, true)
		Hit.glass(e, math.random(0, 3))
		local driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", e, -1)
		if not (driver and exists(driver)) and e ~= call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h") then
			call("VEHICLE::SET_VEHICLE_ALARM", "h,b->", e, true)
			call("VEHICLE::START_VEHICLE_ALARM", "h->", e)
		end
		sound("crunch", 0.9, q)
		L.crowd.event("throw", q, 18, m.e, true)
	elseif k then return false
	else
		Fx.crack(along(q, n, 0.02), n, 0.8, true)
		L.panes.hit(along(q, n, 1), scale(n, -1), 3, 2)
		dust(along(q, n, 0.3), 1.2)
		sound("wall", 0.8, q)
	end
	say("against %s behind them, %.1f m", k and "the car" or "the wall", len(minus(q, m.p)))
	return true
end
local function strikes(o, t)
	local m = o.m
	o.hitT = nil
	o.n = o.n + 1
	sound("body", 1, m.p)
	sound("shove", 0.5, m.p)
	rumble(0.12, 0.6)
	shake(0.35)
	Cam.kick = math.max(Cam.kick or 0, 3)
	guards(o, false)
	o.openT = t + 0.12
	call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", m.e, C.hurt, 0, me(), false, J("WEAPON_UNARMED"))
	local h = m.hung
	local hard = against(o)
	local low = o.blow == "ghit2" and 0.4 or 1
	h.av[1], h.av[2] = h.av[1] + (hard and 9 or 5) * (2 - low), h.av[2] - (hard and 3 or 6) * low
	Tk.play(h, "neckin", 0.06)
	L.pin.deeper()
	if o.n % 3 == 1 then Tk.cry(m.e) end
end
local function toFight(o, cam, down)
	local e, p = o.m.e, o.m.p
	gone(o, down and "down into the ground" or "into the fight")
	if not exists(e) then return end
	setVelocity(e, { 0, 0, 0 })
	gravity(e, false)
	L.fights.raw = pad("X") or key("F")
	L.fights.begin(e, cam, down, true)
	if not L.fight then gravity(e, true) end
end
X.spike = function(cam) if X.o then toFight(X.o, cam, true) end end
X.pushed = function(why) if X.o then gone(X.o, why or "pushed off in the dive") end end
X.tick = function(cam, dt)
	local o, t = X.o, now()
	if not o then return end
	local at = L.state.at
	if not exists(o.m.e) then gone(o, "they are gone from the game"); return end
	if at == "land" and not Hit.drop and o.at == "hold" then o.low = true; gone(o, "let go"); return end
	if at ~= "hover" and at ~= "fast" or Hit.drop or L.stun then gone(o, "the body does something else, " .. at); return end
	if o.at == "take" then
		if t >= o.shutT then shuts(o, t) end
		if X.o == o and o.at == "hold" then carries(o, t, dt) end
		return
	end
	if o.lit then o.lit = nil elseif o.heat then o.heat = math.max(o.heat - C.burst * dt / C.cool, 0) end
	local hero = L.hero
	local s = len(L.v)
	o.windy = (s > 150 or L.deep.on and s > 25) and (o.windy or 0) + dt or 0
	if o.windy > 1.5 and not o.bare then o.bare = true; call("PED::KNOCK_OFF_PED_PROP", "h,b,b,b,b->", o.m.e, false, true, true, true) end
	local x, y, rt = presses(o, t)
	if L.pin.holds() then
		o.raw, o.y, o.rt = false, y, false
		carries(o, t, dt)
		return
	end
	if o.save then
		local s = o.save
		if o.young then
			if not BTN.hand.down then o.young = nil; L.save.turns(o); carries(o, t, dt); return end
			if t - BTN.hand.since >= C.cradle then o.young = nil end
		end
		local wet = L.deep.on or L.water ~= nil and L.water < L.ground
		if s.lowT and (hero or wet or BTN.jump.down or L.ground > CFG.save.low + 0.5) then s.lowT, s.down = nil, nil end
		if s.lowT or not hero and not wet and L.ground < CFG.save.low and (BTN.low.down or lets()) then
			if L.save.lowers(o, t, dt) then gone(o, "on their feet"); return end
		elseif BTN.hand.hit then gone(o, "let go"); return
		elseif BTN.grab.hit and not E.H() then L.save.turns(o); X.hands(o, t); return
		elseif o.asks.rt or o.asks.x or o.asks.y then
			L.save.turns(o)
			for n in pairs(o.asks) do o.asks[n] = t + SOON end
		end
		carries(o, t, dt)
		return
	end
	local scene = L.glare.holds(o, t)
	if scene == "open" then
		local e = o.m.e
		gone(o, "their head is gone")
		if exists(e) then
			if yes("ENTITY::IS_ENTITY_DEAD", e) then E.knock(e, 0)
			else call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, 1000, 0, me(), false, J("WEAPON_UNARMED")) end
		end
		return
	elseif scene then o.asks = {}; carries(o, t, dt); return end
	local b = BTN.hand
	if not o.late and (not b.down or t - o.holdT > 0.5 or o.windT or o.outT or o.hitT or o.dropT or L.pin.o) then o.late = true end
	if not o.late and o.pull and t - o.holdT > SOON and t - b.since >= C.cradle and L.save.can(o.m.e) then
		o.late, o.save = true, L.save.needs(o.m.e) or "asked"
		o.start, o.turn, o.holdT, o.shut, o.from, o.came = nil, nil, t, 0.3, o.m.p, nil
		L.save.takes(o)
		carries(o, t, dt)
		return
	end
	if o.outT then
		if BTN.hand.hit then BTN.hand.spent = false end
		if t >= o.outT then throws(o, t, cam); return end
	elseif o.windT and (lets() or BTN.jump.hit) then
		say("the throw was not meant, after %.1f s", t - o.windT)
		o.windT, o.wound, o.k, o.asks = nil, nil, nil, {}
	elseif o.windT then
		o.k = smooth((t - o.windT - 0.22) / C.wind)
		if not rt and not o.wound then o.outT = o.windT + OPEN
		elseif not rt then
			act("gthrow", 0.07, WOUND / Anim.of("gthrow").s, true)
			o.outT, o.wound = t + OPEN - WOUND, nil
		elseif t - o.windT >= WOUND - 0.1 then
			o.wound = true
			rumble(0.05, o.k < 1 and 0.1 + 0.35 * o.k or 0.15)
		end
	elseif o.dropT then
		if t >= o.dropT then gone(o, "let go"); return end
	elseif asked(o, "rt", t) or o.hurl and t - o.holdT > SOON then
		if o.hurl then o.hurl = nil; o.asks.rt = nil end
		o.windT, o.k, o.hitT = t, 0, nil
		act("gthrow", 0.08, nil, true)
		sound("whoosh", 0.5, L.p)
	elseif BTN.grab.hit and not E.H() then X.hands(o, t); return
	elseif lets() or not hero and not L.pin.o and not L.deep.on and BTN.low.down and L.ground < C.feet then
		if hero then gone(o, "let go"); return end
		o.low = BTN.low.down
		if o.low then L.move.turn("seize", scale(L.v, math.min(1, 3 / math.max(len(L.v), 1)))) end
		act("gdrop", 0.08, nil, true)
		o.dropT = t + LET
	elseif asked(o, "y", t) or o.dig and t - o.holdT > SOON then
		if E.H() then E.drop() end
		o.dig = nil
		if not L.pin.dives() then toFight(o, cam, true) end
		return
	elseif o.hitT and t >= o.hitT then strikes(o, t)
	elseif not hero and not L.pin.o and x and o.xT and t - o.xT > 0.3 then toFight(o, cam); return
	elseif not o.hitT and asked(o, "x", t) then
		local row = o.row or {}
		if #row >= 3 and row[#row] - row[#row - 2] < C.row and t - row[#row] < C.row and not hero and not L.pin.o then toFight(o, cam); return end
		row[#row + 1] = t
		if #row > 3 then table.remove(row, 1) end
		o.row = row
		o.xT, o.hitT, o.nearT = t, t + HIT, t + 6 + 5 * math.random()
		o.blow = Anim.of("ghit3").ready and Anim.pick("ghit", "ghit2", "ghit3") or "ghit"
		act(o.blow, hero and 0.08 or 0.05, nil, true)
		sound("whoosh", 0.5, L.p)
	end
	if not x then o.xT = nil end
	carries(o, t, dt)
end

local function faces(o) return bone(o.m.e, "SKEL_Head") end
-- Called only by the on-foot controller. It never claims locomotion.
local function gesture(o,id,blend,phase)
 if o.clipId==id then return end
 local c=Anim.of(id)
 if not c or not c.ready then return end
 o.clipId=id
 L.footArms.start(id,c,blend or .12,phase)
end
local function gripByHand(cam,t)
 if X.o or E.H() or L.eyes.o or L.eyes.late or L.clap or L.shield.busy() or L.haul.o or L.fights.loose and t-L.fights.loose.t0<.3 or not ready() then return end
 local dir=unit(flat(cam.f),L.f)
 local e=L.fights.find(L.p,dir,2.45,.56)
 if not e or not L.fights.fits(e) or not Hit.street(e) or not yes("PED::IS_PED_HUMAN",e) or L.chase.mount(e) then return end
 local p=coords(e)
 if not p or len(minus(p,L.p))>2.5 then return end
 local o={foot=true,player=me(),e=e,m={e=e,p=p,v={0,0,0},human=true,kind="ped",seed=math.random()*6},
  t0=t,at="take",n=0,shutT=t,asks={},lastF=E.Pad.bind.down("jab"),nextF=t+.2}
 X.o=o
 Hit.mine[e]=true
 shuts(o,t)
 if X.o~=o or o.at~="hold" then return end
 guards(o,true)
 gesture(o,"gtake",.08)
 say("ground grip started")
end
X.foot=function(cam,t,dt)
 if not L.footCast or L.on then return false end
 local o=X.o
 if not o then
  if not BTN.hand.hit then return false end
  gripByHand(cam,t)
  o=X.o
  if not o then BTN.no();return true end
 elseif not o.foot then return false
 elseif BTN.hand.hit then
  L.eyes.off("released")
  gone(o,"released on foot")
  return true
 end
 if not exists(o.e) or me()~=o.player or not o.m.hung or not Hit.street(o.e) or yes("ENTITY::IS_ENTITY_DEAD",o.e) then
  L.eyes.off("lost")
  gone(o,"lost grip")
  return true
 end
 local f=E.Pad.bind.down("jab")
 local jab=f and not o.lastF
 o.lastF=f
 if o.hitT and t>=o.hitT then strikes(o,t) end
 if o.outT then
  if t>=o.outT then throws(o,t,cam);return true end
 elseif o.windT then
  o.k=clamp((t-o.windT)/math.max(.05,C.wind),0,1)
  if BTN.fire.up or not BTN.fire.down then
   o.outT=t+OPEN-WOUND
   gesture(o,"gthrow",.05,WOUND/Anim.of("gthrow").s)
  elseif t>(o.rumbleT or 0) then
   rumble(.08,.12+.3*o.k);o.rumbleT=t+.1
  end
 elseif o.hitT or t<(o.recover or 0) then
 elseif BTN.eyes.down or L.eyes.o then
  gesture(o,"gburn",.12)
 elseif BTN.fire.hit then
  o.windT,o.k=t,0
  gesture(o,"gwind",.075);sound("whoosh",.6,L.p)
 elseif jab and t>=o.nextF then
  o.blow,o.hitT,o.recover,o.nextF="ghit",t+HIT,t+.37,t+.43
  gesture(o,o.blow,.05);sound("whoosh",.5,L.p)
 elseif t-o.holdT>.21 then gesture(o,"ghold",.12) end
 if not carries(o,t,dt) then return true end
 if not o.walked and t-o.holdT>.4 and len(flat(L.v))>.7 then
  o.walked=true;say("ground grip walking %.2f m/s",len(flat(L.v)))
 end
 X.feel()
 local right={L.f[2],-L.f[1],0}
 X.glue(L.p,right,L.f,{0,0,1})
 if t-o.holdT>.35 and t>(o.verifyAt or 0) then
  o.verifyAt=t+.12
  local actual=coords(o.e)
  if not actual or len(minus(actual,o.m.p))>1.6 or not yes("ENTITY::IS_ENTITY_ATTACHED",o.e) then
   o.misses=(o.misses or 0)+1
   if o.misses>=3 then L.eyes.off("detached");gone(o,"lost ground attachment") end
  else o.misses=0 end
 end
 return true
end
local function groundLaser(o,dt)
 local e=o.e
 local p=faces(o)
 if not p or not exists(e) then return true end
 o.heat=(o.heat or 0)+dt
 local dir=unit(minus(p,L.p),L.f)
 if now()>(o.searAt or 0) then
  o.searAt=now()+.11
  L.impact.sear(p,dir,clamp(o.heat/C.burst,0,1))
 end
 if o.heat<C.burst then return false end
 guards(o,false)
 gone(o,"ground laser")
 if not exists(e) or not Hit.street(e) then return true end
 L.sever.heldHead(e,dir)
 L.impact.burst(p,dir)
 L.crowd.event("kill",p,nil,e)
 Fx.after(.075,function()
  if exists(e) and Hit.street(e) and not yes("ENTITY::IS_ENTITY_DEAD",e) then
   call("PED::APPLY_DAMAGE_TO_PED","h,i32,i32,h,b,u32->",e,1000,0,me(),false,J("WEAPON_UNARMED"))
  end
 end)
 return true
end

X.face = function(cam)
	local o = X.o
	if o and o.foot then
		if o.hitT or o.outT or o.windT or o.at~="hold" or not exists(o.e) then return nil end
		local p=faces(o)
		return p and {p=p,e=o.e,foot=true} or nil
	end
	if o and L.glare.lit(o) then
		local p = L.glare.face(o)
		return p and { p = p, e = o.m.e, through = o.glare.goneT and 4 or nil }
	end
	if not o or o.at ~= "hold" or o.save or L.hero or o.windT or o.outT or o.dropT or o.hitT or L.pin.holds() then return nil end
	local p = L.glare.face(o)
	if not p then return nil end
	return dot(unit(minus(p, cam.p), cam.f), cam.f) > math.cos(C.look) and { p = p, e = o.m.e } or nil
end
X.scares = function()
	local o = X.o
	if o and not o.cried then o.cried = true; Tk.cry(o.m.e) end
	if o and o.foot then o.heat=0 elseif o then L.glare.begins(o) end
	return C.charge
end
X.spent = function() return X.o and X.o.glare and X.o.glare.goneT ~= nil end
X.lost = function() if X.o and X.o.foot then X.o.heat=0 else L.glare.lost(X.o) end end
X.k = function() return X.o and not X.o.glare and clamp((X.o.heat or 0) / C.burst, 0, 1) or L.glare.k(X.o) end
X.burns = function(dt, gathered)
	local o = X.o
	if o and o.foot then return groundLaser(o,dt) end
	if not o then return end
	if o.glare then
		local p = L.glare.face(o) or o.m.p
		return L.glare.burns(o, p, unit(flat(minus(p, L.p)), L.f), guards)
	end
	o.heat, o.lit = (o.heat or 0) + dt, true
	if o.heat < (gathered and C.burst or C.charge) then
		if not o.cried then o.cried = true; Tk.cry(o.m.e) end
		return
	end
	local e, p = o.m.e, faces(o) or o.m.p
	local dir = unit(flat(minus(p, L.p)), L.f)
	guards(o, false)
	L.eyes.behead(e, p)
	L.impact.burst(p, dir)
	gone(o, "their head is gone", along(scale(dir, 15), { 0, 0, 1 }, 4))
	Fx.after(0.05, function() if exists(e) then call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, 1000, 0, me(), false, J("WEAPON_UNARMED")) end end)
	L.move.push("seize", along(L.v, dir, -3))
	return true
end
X.pose = function(t)
	local o = X.o
	if not o then return L.glare.burntT ~= nil and t - L.glare.burntT < 1.2 and bodyBusy("gburn", 0.2) and not L.hero or bodyBusy("gthrow", 0.2) or bodyBusy("gdrop", 0.15) end
	if o.at == "take" then
		if L.hero and o.passes and o.reached then act(o.save and "htk" or "gcarry", 0.14); return true end
		return not L.hero
	end
	if o.save then return L.save.pose(o, t) end
	if o.glare and not L.hero then return true end
	if o.wound then act("gwind", 0.1); return true end
	if o.windT or o.dropT then return true end
	if bodyBusy("ghit", 0.1) or bodyBusy("ghit2", 0.1) or bodyBusy("ghit3", 0.1) then return true end
	if L.hero then if not (L.hero.rear and bodyIs("gbrk")) then act(L.gears.bends("gcarry", "gbendl", "gbendr"), 0.35) end return true end
	if bodyBusy("gnear", 0.12) or bodyBusy("gtake", 0.05) then return true end
	if t > o.nearT and Anim.of("gnear").ready and len(L.v) < 3 then o.nearT = t + 9 + 8 * math.random(); act("gnear", 0.15, nil, true); return true end
	act("ghold", bodyIs("gtake") and 0.12 or bodyIs("gburn") and 0.28 or 0.18)
	return true
end
return X
end
