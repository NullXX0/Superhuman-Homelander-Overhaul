-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt




return function(E)
local call, now, log, J, L, BTN, CFG, pad, key, Hit, S = E.call, E.now, E.log, E.J, E.L, E.BTN, E.CFG, E.pad, E.key, E.Hit, E.S
local clamp, smooth, len, unit, scale, along, plus, minus, mix, dot, flat, wrap, yawOf = E.clamp, E.smooth, E.len, E.unit, E.scale, E.along, E.plus, E.minus, E.mix, E.dot, E.flat, E.wrap, E.yawOf
local ray, coords, exists, me, stick, face, place, spring, slide = E.ray, E.coords, E.exists, E.me, E.stick, E.face, E.place, E.spring, E.slide
local velocity, setVelocity, setCoords, push, gravity, Near, Tk, SOLID = E.velocity, E.setVelocity, E.setCoords, E.push, E.gravity, E.Near, E.Tk, E.SOLID
local act, bodyBusy, Anim, sound, rumble, shake, dust, Fx, Cam = E.act, E.bodyBusy, E.Anim, E.sound, E.rumble, E.shake, E.dust, E.Fx, E.Cam
local C = CFG.fight
local UP = { clip = "fupper", hit = 0.115, at = { 0.16, 0.49, 0.57 }, man = { 0.16, 0.49, 0.51 }, on = 1.02, thick = 0.07, lean = 0.12, up = 1, k = 1, stop = 0.04, quick = true }
local JAB = { clip = "fjab", hit = 0.13, at = { -0.01, 0.75, 0.52 }, man = { -0.05, 0.75, 0.5 }, on = 1.15, thick = 0.2, lean = 0.63, up = 0.16, k = 1 }
local HOOK = { clip = "fhook", hit = 0.135, at = { 0.08, 0.57, 0.47 }, man = { 0.09, 0.6, 0.5 }, on = 1.15, thick = 0.18, lean = 0.63, up = 0.18, k = 1.1 }
local KNEE = { clip = "fknee", hit = 0.13, at = { -0.01, 0.42, 0.04 }, man = { -0.08, 0.4, 0.05 }, on = 0.25, thick = 0.2, lean = 0.45, up = 0.5, k = 1.05 }
local LIFT = { clip = "fupper", hit = 0.115, at = UP.at, man = UP.man, on = 1.02, thick = 0.07, lean = 0.12, up = 1.3, k = 1, stop = 0.04, quick = true }
local CHOP = { clip = "fspike", hit = 0.155, at = { -0.05, 0.68, 0.37 }, man = { 0.06, 0.7, 0.31 }, on = 1, thick = 0.1, lean = -0.2, up = -0.75, k = 1.15, quick = true }
local DOWN = { clip = "fspike", hit = 0.155, at = CHOP.at, man = CHOP.man, on = 1, thick = 0.1, lean = -0.2, up = -1, k = 1 }
local KICK = { clip = "fkick", hit = 0.17, at = { 0.07, 0.85, 0.21 }, man = { 0.08, 0.87, 0.14 }, on = 0.7, thick = 0.24, lean = 0.5, up = 0.2, k = 1.6 }
local BRIEF = 0.15
local ROWS = { { JAB, HOOK, KNEE, CHOP, LIFT, KICK }, { HOOK, KNEE, CHOP, LIFT, JAB, KICK }, { KNEE, JAB, CHOP, LIFT, HOOK, KICK } }
local CLOSE = { JAB, HOOK, KNEE, JAB, HOOK }
local X = { said = 0, count = 0, fix = {} }

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: fight, " .. string.format(...)) end end
X.say = say
local function yes(name, e) return call(name, "h->b", e) == true end
local function ready() return C.up > 0 and Anim.of("frush").ready and Anim.of("fupper").ready and Anim.of("fjab").ready and Anim.of("fspike").ready and Anim.of("fcharge").ready and Anim.of("fwind").ready end

local function hurt(e, n)
	local o = X.on
	if o and o.e == e and L.fight == o and exists(e) and not yes("ENTITY::IS_ENTITY_DEAD", e) then
		o.debt = (o.debt or 0) + n
		return
	end
	call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->", e, n, 0, me(), false, J("WEAPON_UNARMED"))
end

local function fits(e)
	local k = Hit.sort(e)
	if not k or k.kind ~= "ped" or k.story or not exists(e) or yes("ENTITY::IS_ENTITY_DEAD", e) or yes("ENTITY::IS_ENTITY_ATTACHED", e) or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) == true then return false end
	return not Tk.beast(e)
end
local function find(p, look, far, wide)
	local best, least = nil, 99
	for i, e in ipairs(Near.list(p, far + 1, 1)) do
		if i > 90 then break end
		local q = e ~= me() and coords(e)
		if q then
			local d = minus(q, p)
			local l, a = len(d), dot(unit(d, look), look)
			local w = l + (14 + 5 * l) * (1 - a)
			if l < far and (a > wide or l < 1.2 and a > 0) and w < least and fits(e) and not ray({ p[1], p[2], p[3] + 0.4 }, { q[1], q[2], q[3] + 0.4 }, SOLID, e) then best, least = e, w end
		end
	end
	return best
end

local function limp(o, t)
	if t < (o.limpT or 0) or o.stuck then return end
	o.limpT, o.tries = t + 0.6, (o.tries or -1) + 1
	Tk.fling(o.e, yes("PED::IS_PED_RAGDOLL", o.e) and 0 or o.tries, 3000, 5000)
end
local function strike(o, v, dir)
	o.go, o.goT, o.was, o.gapT = v, now() + (o.stops or C.stop), nil, nil
	local side = unit({ dir[2], -dir[1], 0 }, { L.f[2], -L.f[1], 0 })
	o.turn = scale(side, (dir[3] < 0 and 1 or -1) * (3.5 + 1.5 * math.random()))
end
local function bone(e, n)
	local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0)
	return x and { x, y, z }
end
local function stands(o, line, back, twist, most)
	local a, b, r, l = bone(o.e, "SKEL_Pelvis"), bone(o.e, "SKEL_Neck0"), bone(o.e, "SKEL_R_Thigh"), bone(o.e, "SKEL_L_Thigh")
	if not (a and b and r and l) then return nil end
	local s, to, right = unit(minus(b, a)), unit(along({ 0, 0, 1 }, line, back)), { -line[2], line[1], 0 }
	local axis = { s[2] * to[3] - s[3] * to[2], s[3] * to[1] - s[1] * to[3], s[1] * to[2] - s[2] * to[1] }
	local off = math.atan2(len(axis), dot(s, to))
	local w = scale(unit(axis, right), off * 11)
	local side = minus(r, l)
	side = along(side, s, -dot(side, s))
	local want = along(right, s, -dot(right, s))
	if off < 1.2 and len(side) > 0.05 and len(want) > 0.2 then
		local c = { side[2] * want[3] - side[3] * want[2], side[3] * want[1] - side[1] * want[3], side[1] * want[2] - side[2] * want[1] }
		w = along(w, s, clamp(math.atan2(dot(c, s), dot(side, want)) * 8, -most, most))
	end
	w = along(w, s, twist)
	if len(w) > most then w = scale(w, most / len(w)) end
	call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", o.e, w[1], w[2], w[3])
	return off
end
local function spot(o, b, ahead)
	local a, n = bone(o.e, "SKEL_Pelvis"), bone(o.e, "SKEL_Neck0")
	local up = a and n and len(minus(n, a)) > 0.2 and minus(n, a) or { 0, 0, 0.5 }
	if o.n > 0 or o.hand then
		local off = math.acos(clamp(up[3] / len(up), -1, 1))
		up = scale(unit(mix(up, { 0, 0, 0.5 }, clamp(ahead * 11 / math.max(off, 0.05), 0, 1)), up), 0.5)
	end
	return scale(up, b.on)
end
local LIMB = { fhook = "SKEL_L_Hand", fknee = "SKEL_R_Calf", fkick = "SKEL_R_Foot" }
local function miss(o, b, line)
	local h, a = bone(me(), LIMB[b.clip] or "SKEL_R_Hand"), bone(o.e, "SKEL_Pelvis")
	if not (h and a) then return nil end
	local way = minus(along(h, line, b.thick), plus(a, spot(o, b, 0)))
	return { way[1] * line[2] - way[2] * line[1], dot(way, line), way[3] }, way
end
local function grips(o, b, t, dt)
	local a, c, n = bone(me(), "SKEL_L_Hand"), bone(me(), "SKEL_L_Forearm"), bone(o.e, "SKEL_Neck0")
	if not (a and c and n) then return nil end
	local gap = minus(along(a, unit(minus(a, c)), 0.09), along(n, { b.line[1], b.line[2], 0.9 }, -0.08))
	if not b.grip then
		if len(gap) > 1.1 then return nil end
		b.grip, b.gripV = t, scale(o.v, 0.9)
		sound("touch", 0.8, n); sound("shove", 0.4, n); rumble(0.08, 0.4)
	end
	b.gripV = scale(b.gripV, math.exp(-4 * dt))
	b.ev = b.gripV
	local pull = scale(gap, math.min(18, 0.6 / math.max(dt, 0.004)))
	if len(pull) > 14 then pull = scale(pull, 14 / len(pull)) end
	setVelocity(o.e, plus(b.gripV, pull))
	if t - b.grip > 0.15 then b.off, b.many = (b.off or 0) + len(gap), (b.many or 0) + 1 end
	return b.gripV
end
local function bang(o, p, was, lost)
	local dir = unit(was)
	local q, n = ray(along(p, dir, -1.2), along(p, dir, 2.6), SOLID, o.e)
	if not q or (o.bangT or 0) > now() - 0.25 then return end
	o.bangT = now()
	local k = clamp((lost - 6) / 60, 0.1, 1)
	if n[3] < 0.5 and lost > 22 and L.fight == o then
		o.stuck = { p = along(q, n, 0.3), n = unit(flat(n), n), till = now() + 0.8, deep = 1 }
		o.go, o.was = nil, nil
		if n[3] < 0.3 and k > 0.5 then Fx.after(0.25, function() dust(along(q, n, 0.6), 3 + 2 * k); sound("rubble", 0.9, q) end) end
	end
	local near = clamp(1.2 - len(minus(q, L.p)) / 70, 0.15, 1)
	Fx.crack(along(q, n, 0.02), n, 0.7 + 1.3 * k, n[3] < 0.6)
	dust(along(q, n, 0.3), 1.8 + 2.6 * k)
	Fx.bits(q, math.floor(2 + 7 * k), 2.6, 3, q[3] - 1)
	sound("wall", 0.6 + 0.6 * k, q)
	sound("body", 1, q)
	if k > 0.4 then Fx.after(0.12, function() sound("rubble", 0.8 * k, q) end) end
	shake((0.4 + 0.7 * k) * near)
	L.panes.hit(along(q, n, 1), scale(n, -1), 4 + 5 * k, 3)
	hurt(o.e, math.floor(15 + 80 * k))
	say("against something at %.0f m/s, %.0f lost", len(was), lost)
end
local function flies(o, t, dt)
	o.p = coords(o.e) or o.p
	local v = velocity(o.e) or { 0, 0, 0 }
	limp(o, t)
	if L.fight == o then call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", o.e, me(), true) end
	if o.down then o.v = v; return end
	local b = o.blow
	if b and b.on and not o.stuck then
		b.ev = b.ev or o.close or v
		if len(v) > len(b.ev) - 8 then setVelocity(o.e, b.ev); o.v, o.was = b.ev, b.ev; return end
	end
	if o.close and not (o.go or o.stuck) then
		if t < o.lastT + 0.45 and len(v) > len(o.close) - 7 then setVelocity(o.e, o.close); o.v, o.was = o.close, o.close; return end
		o.close = nil
	end
	if o.stuck then
		local w = o.stuck
		if t > w.till then
			o.stuck, o.was = nil, nil
			setVelocity(o.e, along(scale(w.n, 3), { 0, 0, 1 }, -2))
		else setVelocity(o.e, scale(minus(w.p, o.p), 9)) end
		o.v = { 0, 0, 0 }
		return
	end
	if o.go then
		if t < o.goT then
			local off, way = nil, nil
			if o.last and t > o.lastT + 0.02 then off, way = miss(o, o.last, o.line) end
			if off and len(off) < 1.2 then
				if not o.gapT then
					o.gapT = true
					local l, f = len(off), X.fix[o.last.clip] or { 0, 0, 0 }
					o.gaps, o.gapN, o.gapMost = (o.gaps or 0) + l, (o.gapN or 0) + 1, math.max(o.gapMost or 0, l)
					for i = 1, (o.last.quick or l > 0.4) and 0 or 3 do f[i] = clamp(f[i] + 0.5 * off[i], -0.3, 0.3) end
					X.fix[o.last.clip] = f
					if X.told_ ~= o.last.clip then X.told_ = o.last.clip; say("%s lands %.2f m to the right, %.2f ahead, %.2f above what it was meant for", o.last.clip, off[1], off[2], off[3]) end
				end
				setVelocity(o.e, scale(unit(way), math.min(len(way) * 20, 12)))
			else setVelocity(o.e, { 0, 0, 0 }) end
			o.v = { 0, 0, 0 }
			return
		end
		setVelocity(o.e, o.go)
		call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", o.e, o.turn[1], o.turn[2], o.turn[3])
		v = o.go
		L.air.tail(o.e, len(v))
		if t > o.goT + (o.close and 0.03 or 0.07) then o.go, o.goAt = nil, not o.close and t or nil end
		o.v = v
		return
	end
	local s = len(v)
	L.air.tail(o.e, s)
	if o.goAt and t - o.goAt > 0.1 then o.keeps = math.max(o.keeps or 0, s); o.goAt = nil end
	if o.mine then Hit.seen[o.e] = math.max(Hit.seen[o.e] or 0, t + 0.6) end
	if o.own then
		local w = scale(o.own, math.exp(-0.3 * math.max(t - o.t0 - 1.5, 0)))
		local r = minus(v, w)
		local l = len(r)
		if l > 14 then push(o.e, scale(r, -(1 - 14 / l) * (1 - math.exp(-C.drag * dt)))) end
	elseif s > 14 then push(o.e, scale(v, -(1 - 14 / s) * (1 - math.exp(-C.drag * dt)))) end
	if not o.close then v = L.pins.mows(o, v, dt); s = len(v) end
	if s > 13 and t > (o.trailT or 0) and Fx.room(8) >= 1 then o.trailT = t + 0.04; Fx.took(); dust(along(o.p, unit(v), -0.5), 0.6 + s * 0.012, 1, 0.32) end
	if s > 45 then
		local q, n = ray(o.p, along(o.p, v, 1.7 * dt), SOLID, o.e)
		if q and dot(n, v) < 0 then
			setCoords(o.e, along(q, n, 0.35))
			o.p = along(q, n, 0.35)
			setVelocity(o.e, along(scale(v, 0.12), n, 3))
			bang(o, o.p, v, s)
			o.was, o.v = nil, velocity(o.e) or { 0, 0, 0 }
			return
		end
	end
	if o.was and len(o.was) > 12 and s < len(o.was) - 7 then bang(o, o.p, o.was, len(o.was) - s) end
	o.was, o.v = v, v
	o.top, o.reach = math.max(o.top or 0, o.p[3] - o.from[3]), math.max(o.reach or 0, len(flat(minus(o.p, o.from))))
end

local function free(o, why)
	if X.hand == o then
		X.hand = nil
		if X.on ~= o and exists(o.e) then
			gravity(o.e, true)
			if not yes("ENTITY::IS_ENTITY_DEAD", o.e) then Tk.fling(o.e, 0, 700, 1800); Tk.wake(o.e, nil, true) end
		end
	end
	L.clinch.off()
	if X.on ~= o then return end
	X.on = nil
	if (o.owe or o.debt) and exists(o.e) then hurt(o.e, (o.owe or 0) + (o.debt or 0)) end
	Hit.mine[o.e] = nil
	if exists(o.e) then
		gravity(o.e, true)
		if not yes("ENTITY::IS_ENTITY_DEAD", o.e) then Tk.fling(o.e, 0, 2200, 4500); Tk.wake(o.e, nil) end
		X.loose = { t0 = now(), e = o.e, p = o.p, from = o.from, was = o.was, go = o.go, goT = o.goT, turn = o.turn, tries = 0, till = now() + 4 }
	end
	say("over after %d blows for %d presses, %.1f s: %s; wound up to %.2f; a blow was off by %.2f m at most, the fist landed %.2f m off the body on the average, %.2f at most, limp: %s, 0.1 s after a blow they have %.0f m/s, highest %.0f m, furthest %.0f m from where it began", o.n, (o.asked or 0) + 1, now() - o.t0, why, X.most or 0, o.off or 0, (o.gaps or 0) / math.max(o.gapN or 1, 1), o.gapMost or 0, tostring(o.wasLimp), o.keeps or 0, o.top or 0, o.reach or 0)
	X.most = nil
end
local function over(o, why)
	free(o, why)
	if L.fight == o then
		L.state.go("hover")
		L.brakeT, L.at, L.nose = now() - 0.3, nil, 0
		if len(L.v) > CFG.fly_speed then L.move.turn("fight", scale(L.v, CFG.fly_speed / len(L.v))) end
	end
end
X.off = function(why)
	X.loose = nil
	L.pass.off()
	if X.on then free(X.on, why or "off") end
	if X.hand then free(X.hand) end
	if L.fight then L.state.go("hover") end
end
X.busy = function() return L.fight ~= nil end

local function away(o, kind)
	local to = flat(minus(o.p, L.p))
	local line = len(to) > 0.6 and unit(to) or o.line
	local s = stick(X.eye)
	if L.clinch.o then line = unit(flat(L.f), o.line) end
	if o.n > 0 and not o.close and len(s) > 0.4 and not (L.clinch.o and not kind.sends) then
		local a = wrap(yawOf(unit(s)) - yawOf(line))
		if math.abs(a) < 2.2 then a = clamp(a, -0.45, 0.45); line = { line[1] * math.cos(a) - line[2] * math.sin(a), line[2] * math.cos(a) + line[1] * math.sin(a), 0 } end
	end
	return line
end
local function meet(o, b, t)
	if b.b.x then return L.clinch.meets(o, b, t) end
	local d, k, line = math.max(0, b.hitT - t), b.b, b.line
	local fall = (b.on or o.close or o.n == 0) and 0 or 4.9 * d * d
	local a = L.a[1] + (k.lean - L.a[1]) * clamp(d / 0.15, 0, 1)
	local f = X.fix[k.clip] or { 0, 0, 0 }
	local at = Anim.woman == false and k.man or k.at
	local x, y, z = at[1] + f[1], at[2] * math.cos(a) + at[3] * math.sin(a) + k.thick + f[2], at[3] * math.cos(a) - at[2] * math.sin(a) + f[3]
	local q = plus(along(o.p, o.v, d), spot(o, k, d))
	return { q[1] - line[1] * y - line[2] * x, q[2] - line[2] * y + line[1] * x, q[3] - z - fall }
end
local function haste(o)
	local n = math.min(#o.taps, 4)
	if n < 2 then return 1 end
	local s = (o.taps[#o.taps] - o.taps[#o.taps - n + 1]) / (n - 1)
	return clamp(0.32 / math.max(s, 0.05), 1, C.haste)
end
local function hasty(o) return #o.taps >= 2 and o.taps[#o.taps] - o.taps[#o.taps - 1] < 0.34 end
local function beat(o, t)
	local d, was = o.beatT and t - o.beatT, o.beatS
	o.beatT, o.beatS = t, d
	if not d or d < 0.34 or d > 1.6 then o.beat = d and d < 0.34 and 0.5 * (o.beat or 0) or 0; return end
	local even = not was or was < 0.34 or math.abs(d - was) < 0.35 * was
	o.beat = clamp((o.beat or 0) + (even and C.beat or 0.4 * C.beat), 0, 1)
end
local function many(o) return haste(o) > 1.5 and 9 or #CLOSE end
local function swing(o, b, t)
	local far = len(minus(o.p, L.p))
	if not b.x and L.clinch.o then L.clinch.off(); o.limpT = 0 end
	if far > 14 then
		sound("surge", 0.7, L.p); rumble(0.15, 0.5)
		L.bend.pulse(-0.07, 0.05, 0.25)
		dust(along(L.p, unit(minus(o.p, L.p)), -0.6), 2.2, 1, 0.45)
		Cam.kick = math.min(Cam.kick or 0, -5)
	end
	local s = clamp(far / (o.n == 0 and 50 or 75), b.hit + (o.n == 0 and 0.03 or o.close and 0.08 or 0.07), 0.5)
	local r = o.close and #o.taps >= 2 and (b == KICK or b == LIFT) and math.min(haste(o), 1.4) or o.close and haste(o) or 1
	s = s / r
	local from = 0
	if b.x then r = L.clinch.rate(b, haste(o)); from = b.sends and L.clinch.FROM or 0; s = L.clinch.o and (b.hit - from) / r or clamp(far / 75, (b.hit - from) / r + 0.02, 0.55) end
	o.blow = { b = b, rate = r, t0 = t, hitT = t + s, clipT = t + s - (b.hit - from) / r, from = from, line = b == DOWN and unit(flat(minus(o.p, L.p)), L.f) or away(o, b), u = 0, v0 = scale(L.v, math.min(1, 1.8 * far / math.max(len(L.v) * s, 0.01))) }
	sound("whoosh", 0.5 + 0.04 * math.min(far, 10), L.p)
end
local function lands(o, t)
	local b = o.blow
	local kind, line = b.b, b.line
	o.blow, o.lastT = nil, t
	local gap = len(minus(meet(o, b, t), L.p))
	local q = smooth((b.held or 0) / (kind == UP and C.wind or C.wind_air))
	if kind ~= UP or o.n > 0 then q = math.max(q, 0.92 * (o.beat or 0)) end
	if gap > 1.6 then
		o.missed = (o.missed or 0) + 1
		say("a blow missed by %.1f m", gap)
		if o.n == 0 or o.missed > 2 then over(o, "out of reach") end
		return
	end
	o.last, o.missed = kind, nil
	if b.many then say("wound up with them in the left hand, %.1f s, the hand %.2f m from the collar", t - b.grip, b.off / b.many) end
	o.off = math.max(o.off or 0, gap)
	o.n = o.n + 1
	setVelocity(o.e, { 0, 0, 0 })
	o.line = line
	o.heavy, o.stops = q, (kind.stop or C.stop) * (1 + 0.9 * q)
	local row = hasty(o) and q < 0.6 and (b.held or 0) < 0.15 and kind ~= DOWN and kind ~= UP and not o.stuck
	if kind.x then row = not kind.sends end
	if row and (kind.x or (o.row_ or 0) < many(o)) then o.row_ = (o.row_ or 0) + 1 else row, o.row_, o.close = false, 0, nil end
	L.stop = t + o.stops
	local k = 0.75 + 0.05 * math.min(o.n, 5) + 0.35 * q
	X.most = math.max(X.most or 0, q)
	local c = mix(o.p, L.p, 0.3)
	if kind.x then
		local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", o.e, E.boneTag(kind.to), 0, 0, 0)
		if x and len(minus({ x, y, z }, o.p)) < 1.5 then c = { x, y, z } end
	end
	local dir = unit({ line[1], line[2], kind == UP and 6 or kind.up })
	sound("body", 0.9 + 0.1 * k, c)
	sound("shove", 0.8 * k, c)
	if kind == KICK or kind.sends or kind == UP or q > 0.3 then sound("hammer", 0.55 + 0.4 * q, c) elseif kind.fast then sound("hammer", 0.4 + 0.03 * math.min(o.n, 6), c) end
	if q > 0.5 then Fx.after(0.08, function() sound("quake", 0.6 * q, c) end) end
	rumble(0.2 + 0.15 * q, clamp(0.6 + 0.05 * o.n + 0.4 * q, 0, 1))
	shake(0.5 + 0.05 * math.min(o.n, 6) + 0.6 * q)
	Cam.kick = math.max(Cam.kick or 0, 7 + math.min(o.n, 5) + 5 * q)
	L.impact.fist(c, dir, row and (kind.fast and 0.22 or 0.1) or math.max(q, (kind == KICK or kind.sends) and 0.45 or 0.2))
	if q > 0.4 and E.groundUnder(c, 30) < 25 then Fx.front(c, 14, 0.4 * q, L.combo.theirs(c, 16), nil, o.e) end
	if kind.x and (row or kind.sends) and o.n >= 3 then
		if kind.to == "SKEL_Head" then L.impact.spit(c, dir) end
		if o.n >= 4 and not o.marked then o.marked = true; call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", o.e, E.J("BigHitByVehicle"), 0, 1) end
	end
	if o.n == 1 then
		Hit.mine[o.e] = true
		X.on = o
		gravity(o.e, true)
		Tk.cry(o.e)
	end
	if L.clinch.o then L.clinch.hit(); L.clinch.answers(kind, t, b.rate) else limp(o, t) end
	if kind == DOWN then
		o.stuck = nil
		o.down = { dir = unit(along({ 0, 0, -1 }, line, 0.35)), t0 = t + o.stops, from = o.p[3] }
		sound("whoosh", 1.1, c)
		return
	end
	hurt(o.e, math.floor(C.hurt * (1 + q)))
	if o.stuck and dot(line, o.stuck.n) < 0.2 then
		local w = o.stuck
		w.deep, w.till = w.deep + 1, t + 0.7
		local at_ = along(w.p, w.n, -0.28)
		Fx.crack(at_, w.n, 0.9 + 0.35 * w.deep + 0.6 * q, true)
		Fx.bits(at_, 5 + 2 * w.deep, 2.8, 3, at_[3] - 1)
		dust(along(at_, w.n, 0.5), 2.4 + 0.6 * w.deep)
		sound("wall", 1, at_)
		sound("rubble", 0.7, at_)
		L.panes.hit(along(at_, w.n, 1), scale(w.n, -1), 6 + 5 * q, 4)
		if w.deep > 3 then w.till = t + 0.2 end
		return
	end
	o.stuck = nil
	if L.clinch.o and row then
		o.follow, o.close, o.chase = along(scale(line, (kind.fast and 2.5 or 1.6) + 2 * q), { 0, 0, 1 }, 0.2), nil, nil
		if kind.side then o.follow = along(o.follow, { line[2], -line[1], 0 }, 0.9 * kind.side) end
		o.busyT = t + (kind.out - kind.hit) / b.rate
		o.stops = kind.stop / b.rate
		L.stop = t + 0.03
		return
	end
	if L.clinch.o then o.stops = kind.stop / b.rate; L.stop = t + o.stops end
	o.busyT = nil
	o.follow = kind.up > 0.9 and { 0, 0, 10 + 8 * q } or along(scale(line, 5), { 0, 0, 1 }, 1)
	if row then
		o.close = along(scale(line, 6.5), { 0, 0, 1 }, 0.8)
		o.stops = 0.055 / haste(o)
		L.stop = t + o.stops
		strike(o, o.close, line)
		o.turn = { 0, 0, (o.row_ % 2 == 0 and -1 or 1) * 5 }
		o.chase = t + 0.45
		return
	end
	if kind == UP then
		local q, _, l = ray(o.p, { o.p[1], o.p[2], o.p[3] + 24 }, SOLID, o.e)
		local free_ = q and (l or len(minus(q, o.p))) or 99
		local up = C.up + (C.up_full - C.up) * o.heavy
		if free_ < 9 then strike(o, along({ 0, 0, 5 }, line, C.away * (1 + o.heavy)), line)
		else strike(o, along({ 0, 0, up }, line, 3), { line[1] * 0.2, line[2] * 0.2, 1 }) end
		o.chase = t + o.stops + 0.05 + 0.15 * o.heavy
		L.ground = E.groundUnder(L.p, 60)
		if L.ground < 3 then
			local g = { L.p[1], L.p[2], L.p[3] - 1 - L.ground }
			local _, n = ray({ g[1], g[2], g[3] + 1 }, { g[1], g[2], g[3] - 1 }, SOLID, o.e)
			local m = Fx.marks.ground(g, n or { 0, 0, 1 }, SOLID)
			local calm, w = L.combo.theirs(g, 14), o.heavy
			Fx.crack(g, n or { 0, 0, 1 }, 0.9 + 0.8 * w, true)
			if m.hard then Fx.crater(g, 0.8 + 0.6 * w) end
			local f = Fx.front({ g[1], g[2], g[3] + 1 }, 11 + 9 * w, 0.45 + 0.35 * w, calm, nil, o.e)
			f.run = Fx.surge.go({ c = g, reach = 11 + 9 * w, k = 0.5 + 0.4 * w, g = m })
			Fx.blow(g, 2.2 + w, 0.7)
			Fx.bits(g, math.floor(5 + 5 * w), 2.4, 3, g[3])
			dust(g, 2.6 + w)
			sound("landhard", 0.9, g)
			Fx.after(0.12, function() sound("quake", 0.5 + 0.5 * w, g) end)
			if w > 0.5 and not calm then L.panes.hit({ g[1], g[2], g[3] + 2 }, nil, 12, 4) end
		end
		L.crowd.event("fight", o.p, nil, o.e)
	else
		local s = (C.away + (C.away_full - C.away) * o.heavy) * kind.k
		local low = E.groundUnder(o.p, 40)
		if kind.x then line = L.clinch.way(kind, line) end
		strike(o, along(scale(line, s), { 0, 0, 1 }, kind.up < 0 and kind.up * s or math.max(kind.up * s, low < 14 and 12 or 6)), { line[1], line[2], kind.up })
		o.chase = t + o.stops + 0.05 + 0.22 * o.heavy
		if o.n % 4 == 2 or o.heavy > 0.5 then Tk.cry(o.e) end
		if o.heavy > 0.3 or kind == KICK or kind.sends then sound("whoosh", 1.2, c) end
	end
end
local function falls(o, t, dt)
	local d = o.down
	if t < d.t0 then setVelocity(o.e, { 0, 0, 0 }); return end
	local v = d.v or C.spike * (0.6 + 0.4 * smooth((t - d.t0) / 0.15))
	local q, n = ray(d.was or o.p, along(o.p, d.dir, 2 * v * dt + 1), SOLID, o.e)
	d.was = o.p
	local w = E.waterUnder(o.p)
	local wet = w and w < v * dt + 0.8
	if not (q or wet) then
		setVelocity(o.e, scale(d.dir, v))
		L.air.tail(o.e, v)
		if t > (d.dustT or 0) then d.dustT = t + 0.025; dust(along(o.p, d.dir, -0.8), 1.1, 1, 0.4) end
		if t - d.t0 > 4 then over(o, "no ground") end
		return
	end
	local high = d.from - o.p[3]
	local k = clamp(0.35 + high / 45, 0.35, 1)
	local c = wet and { o.p[1], o.p[2], o.p[3] - w } or q
	local calm = L.combo.theirs(c, 14)
	if wet and not (q and q[3] > c[3]) then
		Fx.source("exp_grd_fire_hydrant_jet_mist", c, 1.4 + 1.4 * k, 0.5)
		dust(c, 3, 1, 0.8)
		sound("plunge", 0.8 + 0.4 * k, c)
		setVelocity(o.e, { 0, 0, -9 })
		n = { 0, 0, 1 }
	else
		local floor = n[3] > 0.6
		o.spikes = (o.spikes or 0) + 1
		if floor and o.spikes == 1 and high < 40 and C.bounce > 3.5 then o.owe = 500 end
		setCoords(o.e, along(c, n, 0.35))
		setVelocity(o.e, along({ d.dir[1] * 3, d.dir[2] * 3, 0 }, n, o.owe and C.bounce or 3.5))
		if o.owe then limp(o, t); o.upT = t end
		L.impact.ground(c, n, k, o.e)
	end
	hurt(o.e, o.owe and 30 or 500)
	o.down, o.was, o.done = nil, nil, t + 1.5
	o.dive = along(along(c, o.line, -3.2), { 0, 0, 1 }, 3.4)
	L.crowd.event("slam", c, nil, o.e)
	say("down %.0f m into %s at %.0f m/s, strength %.2f", high, wet and "the water" or n[3] > 0.6 and "the ground" or "a wall", v, k)
	o.why = "into the ground"
end

X.find, X.fits = find, fits
X.throws = function(e, p, v, wait, own)
	local side = unit({ v[2], -v[1], 0 }, { 1, 0, 0 })
	X.loose = { e = e, p = p, from = p, was = v, go = v, goT = now() + (wait or 0), turn = scale(side, -7 - 3 * math.random()), tries = -1, till = now() + 5, own = own and len(own) > 20 and own or nil, t0 = now(), mine = true }
end
X.begin = function(e, cam, down, hand)
	local p = coords(e)
	if not p or L.fight or X.on then return end
	local t = now()
	Hit.drop = true
	local o = { e = e, p = p, from = p, v = { 0, 0, 0 }, n = 0, hand = hand and p or nil, t0 = t, lastT = t, heavy = 0, stops = C.stop, taps = {}, line = unit(flat(minus(p, L.p)), L.f) }
	X.eye = cam
	X.lb = pad("LB") or key("G")
	X.rt, X.askT = pad("RT") or E.Pad.vk(1), nil
	X.hand = hand and o or nil
	L.state.go("fight", o)
	L.catch, L.toss, L.floorZ, L.ride, L.spinT = nil, nil, nil, nil, 0
	L.kick, L.kicked = math.min(L.kick or t, t), true
	call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", e, me(), true)
	call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", e, me(), 600, 0, 0, 0)
	X.count = X.count + 1
	o.row = ROWS[X.count % #ROWS + 1]
	swing(o, down and DOWN or UP, t)
	say("somebody %.1f m away", len(minus(p, L.p)))
end
X.drops = function(e, cam, from, v)
	X.begin(e, cam, true, true)
	local o, t = L.fight, now()
	if not o or o.e ~= e then return end
	X.raw, X.on, X.hand = pad("X") or key("F"), o, nil
	Hit.mine[e] = true
	gravity(e, true)
	o.blow, o.hand, o.n, o.last, o.lastT, o.stops, o.dives = nil, nil, 1, DOWN, t - 0.21, 0, true
	limp(o, t)
	o.down = { dir = unit(along({ 0, 0, -1 }, o.line, 0.08)), t0 = t, from = from, v = v }
end
X.waits = function() return not L.seize.o and not L.haul.o and not E.H() and S.throw ~= nil and now() - S.throw.t < 1 end
X.ask = function(cam, casting)
	local x = pad("X") or key("F")
	if x and not X.x and L.state.at == "hover" and (E.H() or L.haul.o) then BTN.no() end
	X.x = x
	local raw = x and not BTN.hands(not E.H())
	local hit = raw and not X.raw
	X.raw = raw
	if hit and casting and X.waits() then X.askT = now() end
	if X.askT and now() - X.askT > CFG.seize.early then X.askT = nil end
	if X.askT and not casting then hit, X.askT = true, nil end
	if not hit or casting or L.state.at ~= "hover" or BTN.gun or L.arms.wheel or not L.rights.may("fight") or not ready() then return end
	local look = unit(cam.f)
	local e = find(L.p, look, C.far, 0.86) or find(L.p, L.f, C.near, 0.3)
	if e then X.begin(e, cam) end
end
X.runs = function(look, far)
	local raw = pad("X") or key("F")
	local hit = raw and not X.raw
	X.raw = raw
	return hit and ready() and not L.rights.away() and find(L.p, look, far, 0.9) or nil
end
X.wakes = function(t, walking)
	local raw = E.Pad.bind.down("upper")
	if not raw then X.lowT = nil; return nil end
	if S.lowHeld or L.on or L.leave then X.lowT, X.asked = t, true; return nil end
	if not X.lowT then X.lowT = t; X.asked = false end
	if X.asked or t - X.lowT < C.hold then return nil end
	X.asked = true
	if not walking or C.hold <= 0 or L.on or not ready() or E.carrier.phase ~= "ready" or pad("LT") or pad("RT") or pad("LB") or key("G") or E.Pad.vk(1) or E.Pad.vk(2) or not L.arms.bare() or L.rights.away() or L.busy() or yes("PED::IS_PED_GOING_INTO_COVER", me()) then return nil end
	local p, a = coords(me()), call("ENTITY::GET_ENTITY_HEADING", "h->f32", me())
	if not p or not a or E.groundUnder(p, 3) > 0.6 then return nil end
	return find(p, { -math.sin(a), math.cos(a), 0 }, C.near, 0.4)
end

local function later(b, t, dt)
	local d = b.waitT and t - b.waitT or dt
	b.waitT = t
	b.wait, b.held = true, (b.held or 0) + d
	b.hitT, b.clipT, b.t0 = b.hitT + d, b.clipT + d, b.t0 + d
end
X.winds = function(o, b, t, k)
	rumble(0.05, 0.15 + 0.5 * k)
	if t > (b.gustT or 0) then
		b.gustT = t + 0.12
		local a = 2 * math.pi * math.random()
		if o.n > 0 then dust(along(L.p, L.f, -0.7), 0.7 + 0.5 * k, 1, 0.2 + 0.2 * k)
		elseif L.ground < 1.6 then dust({ L.p[1] + 1.4 * math.cos(a), L.p[2] + 1.4 * math.sin(a), L.p[3] - 0.9 - L.ground }, 0.8 + 0.8 * k, nil, 0.35) end
	end
	if o.n > 0 then return end
	shake(0.08 + 0.3 * k)
	if not b.scared then b.scared = true; call("TASK::TASK_COWER", "h,i32,h,i32->", o.e, 1500, me(), 0); sound("strain", 0.5, L.p) end
	if L.ground < 1.6 and (k > 0.3 and not b.crack or k > 0.75 and b.crack == 1) then
		b.crack = (b.crack or 0) + 1
		local g = { L.p[1], L.p[2], L.p[3] - 1 - L.ground }
		Fx.crack({ g[1], g[2], g[3] + 0.02 }, { 0, 0, 1 }, 0.5 + 0.4 * b.crack, false)
		Fx.bits(g, 2 + 2 * b.crack, 1.4, 3, g[3])
		sound("touch", 0.8, g)
		shake(0.5)
	end
end

X.tick = function(cam, dt)
	local o, t = L.fight, now()
	X.eye = X.eye or cam
	if not exists(o.e) then over(o, "they are gone from the game"); return end
	local raw = (pad("X") or key("F")) and not pad("RB")
	if raw and not X.raw then o.press = t; beat(o, t); o.asked = (o.asked or 0) + 1; table.insert(o.taps, t) end
	while o.taps[1] and t - o.taps[1] > 0.75 do table.remove(o.taps, 1) end
	o.downT = raw and (X.raw and o.downT or t) or nil
	X.raw = raw
	local held = raw or o.byB and o.n == 0 and BTN.low.raw
	if BTN.slam.hit then o.slam = t end
	local lb = pad("LB") or key("G")
	if lb and not X.lb then o.grabT = t end
	X.lb = lb
	local rt = pad("RT") or E.Pad.vk(1)
	if rt and not X.rt then o.grabT, o.hurl = t, true end
	X.rt = rt
	if o.grabT and t - o.grabT < 1.5 and not (o.blow and o.blow.on) and not o.go and not o.down and t >= o.lastT + o.stops then
		local e = o.e
		o.owe, o.debt = nil, nil
		over(o, "LB")
		L.seize.after(cam, e)
		local g = L.seize.o
		if o.hurl and g and g.e == e then g.hurl = true end
		if o.hurl then say("RT: %s", g and "into the hand, and thrown" or "the hand could not take them") end
		place()
		return
	end
	local quit = BTN.fast.hit and "L3" or (BTN.jump.hit or o.n > 0 and BTN.low.hit) and "a button"
	if quit then o.quit = { why = quit, t = t } end
	if L.clinch.tick(t) then o.limpT = 0; limp(o, t) end
	if L.clinch.o then o.p, o.v, o.was = coords(o.e) or o.p, L.v, nil
	elseif exists(o.e) and o.n > 0 then flies(o, t, dt); o.wasLimp = o.wasLimp or yes("PED::IS_PED_RAGDOLL", o.e)
	else
		o.p, o.v = coords(o.e) or o.p, velocity(o.e) or { 0, 0, 0 }
		if o.hand then
			o.v = { 0, 0, 0 }
			setVelocity(o.e, scale(minus(o.hand, o.p), 8))
			stands(o, o.blow and o.blow.line or o.line, 0.05, 0, 14)
		end
	end
	if o.down then falls(o, t, dt)
	elseif o.done then
		if o.quit then over(o, o.quit.why); if o.quit.why == "L3" then E.heroOn(cam, "press") end
		elseif o.owe and o.press and o.press > o.lastT and t > o.upT + 0.18 and E.groundUnder(o.p, 8) > 0.6 then
			say("off the ground again, %.1f m up", E.groundUnder(o.p, 12))
			o.done, o.dive, o.why, o.owe, o.press, o.missed = nil, nil, nil, nil, nil, nil
			swing(o, LIFT, t)
		elseif o.owe and t > o.upT + 0.3 and (E.groundUnder(o.p, 8) < 0.6 or t > o.upT + 2.6) or not o.owe and (t > o.done or o.dive and (len(minus(o.dive, L.p)) < 0.8 or len(stick(X.eye)) > 0.5 and t > o.lastT + 0.7)) then over(o, o.why or "the last blow") end
	elseif not o.blow and t >= (L.clinch.o and (L.clinch.o.letT or o.busyT or 0) or o.lastT + o.stops + (o.n == 1 and 0.22 or o.close and 0.05 / haste(o) ^ 2 or 0.06 + 0.16 * o.heavy)) then
		local low = E.groundUnder(o.p, 3)
		o.lies = low < 1 and not L.clinch.o and len(o.v) < 6 and (o.lies or t) or nil
		if o.slam and t - o.slam < 0.7 then o.slam, o.press = nil, nil; L.clinch.off(); o.limpT = 0; limp(o, t); swing(o, DOWN, t)
		elseif o.press and t - o.press < 0.9 then
			o.press = nil
			local row = hasty(o) and not o.stuck
			local next_ = row and ((o.row_ or 0) < many(o) and CLOSE[(o.row_ or 0) % #CLOSE + 1] or (X.count + math.floor(o.n / 6)) % 2 == 0 and KICK or LIFT) or o.row[(o.n - 1) % #o.row + 1]
			if next_ == CHOP and E.groundUnder(o.p, 40) < 30 then next_ = HOOK end
			swing(o, L.clinch.picks(o, row and (o.row_ or 0) < many(o), haste(o), E.groundUnder(o.p, 40)) or next_, t)
		elseif L.clinch.o and t - o.lastT > 1.3 then L.clinch.off(); o.limpT = 0; limp(o, t)
		elseif o.lies and t - o.lies > 0.3 then over(o, "they lie on the ground")
		elseif t - o.lastT > 7 then over(o, "too long")
		elseif o.quit and t - o.quit.t < 1 then over(o, o.quit.why); if o.quit.why == "L3" then E.heroOn(cam, "press") end end
	end
	if L.fight ~= o then place(); E.flightClip(false); return end

	local b = o.blow
	local v, lean, free_ = L.v, 0, false
	local most_ = b and (o.n == 0 and C.wind or C.wind_air) or 0
	if b and b.wait and not b.on then b.clipT = math.min(b.clipT, t) end
	if b then b.wait = false end
	if o.n > 0 and not L.clinch.o and not (o.go or o.stuck or o.down or o.done) and (b or o.close or t > o.lastT + 0.35 and o.v[3] < 25) then
		local since = t - o.lastT - o.stops
		stands(o, b and b.line or unit(flat(minus(o.p, L.p)), L.f), 0.1 + (o.close and 0.4 * math.exp(-9 * since) or 0), 0, (b or o.close) and 14 or 5)
	end
	if b and b.b.sends and held and (b.held or 0) < most_ and (b.held and not b.on or not b.held and b.on and b.from + (t - b.clipT) * b.rate >= b.b.wind) and t < b.hitT then
		if not b.held then
			b.from, b.clipT, b.on = b.b.wind, t, false
			b.hitT = t + (b.b.hit - b.from) / b.rate
		end
		if L.clinch.o then b.still = true end
		later(b, t, dt)
		X.winds(o, b, t, b.held / most_)
	elseif b and not b.b.x and not b.on and t >= b.clipT and held and (not o.close or t - (o.downT or t) > 0.16) and b.b ~= DOWN and (b.held or 0) < most_ then
		later(b, t, dt)
		X.winds(o, b, t, b.held / most_)
	end
	if L.stop and t < L.stop then v = { 0, 0, 0 }
	elseif o.follow then v, o.follow = o.follow, nil
	elseif L.clinch.o and (not b or b.wait) then
		v = scale(v, math.exp(-3.5 * dt))
		if b then L.clinch.waits(v, t) end
	elseif b and b.wait and not (b.b.x and b.held < BRIEF) and (o.n > 0 or o.hand) and grips(o, b, t, dt) then v = b.gripV; o.v = v
	elseif b and b.wait then
		local goal = along(along(meet(o, b, b.hitT), b.line, -0.35), { 0, 0, 1 }, -0.1)
		if o.n == 0 and L.ground < 3 then goal[3] = o.p[3] - 0.4 end
		v = along(o.n > 0 and o.v or { 0, 0, 0 }, minus(goal, L.p), 13)
	elseif b then
		if not b.on and (t >= b.clipT or b.held) then
			b.on = true
			local was = Anim.rate
			Anim.rate = (was or 1) * b.rate
			local ok, why
			Anim.mix.most = b.b.x and 0.7 * (b.b.hit - (b.from or 0)) or nil
			if b.b.x then ok, why = pcall(act, b.b.clip, math.min(b.held and 0.05 or b.b.fast and 0.09 or 0.14, Anim.mix.most), clamp(((b.from or 0) + (t - b.clipT) * b.rate) / Anim.of(b.b.clip).s, 0, 0.6), true)
			else ok, why = pcall(act, b.b.clip, (o.close and 0.11 or 0.08) / b.rate, clamp((t - b.clipT) * b.rate / Anim.of(b.b.clip).s, 0, 0.3), true) end
			Anim.rate, Anim.mix.most = was, nil
			if not ok then L.frame.fault("fight", why) end
		end
		local u = clamp((t - b.t0) / (b.hitT - b.t0), 0, 1)
		local e, e0 = math.min(u / 0.85, 1) ^ 1.6, b.u
		b.u = e
		free_ = u >= 1
		local left = minus(meet(o, b, t), L.p)
		if e0 >= 1 then v = scale(left, 1 / math.max(dt, 0.004))
		else
			v = along(scale(left, (e - e0) / (1 - e0) / dt), b.v0, b.held and 0 or (1 - e) ^ 2)
		end
	elseif o.last == DOWN then
		if t > o.lastT + o.stops + 0.2 then
			local goal = o.dive
			if not goal then
				local down = E.groundUnder(L.p, 140)
				goal = down < 139 and along({ L.p[1], L.p[2], L.p[3] - down + 3.4 }, o.line, 0.35 * down - 3.2) or along({ o.p[1], o.p[2], o.p[3] + 3.4 }, o.line, -3.2)
			end
			local gap = minus(goal, L.p)
			local step = minus(scale(unit(gap), math.min(85, 6 * len(gap))), v)
			local most = (o.dives and 560 or 300) * dt
			v = along(v, len(step) > most and scale(step, most / len(step)) or step, 1)
		end
	elseif o.n > 0 and not o.done and t >= (o.chase or 0) then
		if o.chase then o.chase = nil; dust({ L.p[1], L.p[2], L.p[3] - 0.9 }, 1.6, 1, 0.45); sound("whoosh", 1, L.p) end
		local want = { 0, 0, 0 }
		if E.groundUnder(o.p, 8) > 5 or o.v[3] > 2 then
			local gap = minus(along({ o.p[1], o.p[2], o.p[3] - 0.5 }, o.line, -4), L.p)
			local g, fast = scale(gap, 5), 45 + 110 * o.heavy
			if len(g) > fast then g = scale(g, fast / len(g)) end
			want = along(g, o.v, 1)
		end
		local step = minus(want, v)
		local most = ((o.n == 1 or o.heavy > 0.3) and 330 or 240) * dt
		v = along(v, len(step) > most and scale(step, most / len(step)) or step, 1)
	else v = scale(v, math.exp(-6 * dt)) end
	if b and b.on and b.b.x and not L.clinch.o and t >= b.hitT - L.clinch.TAKE and len(minus(L.clinch.meets(o, b, t), L.p)) < 1.4 + 0.02 * len(L.v) then L.clinch.takes(o, t, b.hitT) end
	if len(v) > 210 and not free_ then v = scale(v, 210 / len(v)) end
	L.move.lead("fight", v)
	local was = L.p
	local n = math.max(1, math.ceil(len(v) * dt / 1.2))
	Hit.wall = nil
	for _ = 1, n do L.p = slide(L.p, scale(v, dt / n), true) end
	L.ground, L.water = E.groundUnder(L.p, 140), E.waterUnder(L.p)
	local deep = b and b.wait and o.n == 0 and -0.4 or 0
	if L.ground < deep then L.p[3] = L.p[3] - L.ground + deep end
	if L.clinch.o then
		local q, _, far = ray(L.p, along(L.p, L.f, 1.15), SOLID, o.e)
		if q then L.p = slide(L.p, scale(L.f, -math.min(1.15 - far, 4 * dt)), true) end
	end

	local to = b and b.b ~= DOWN and b.u > 0.6 and b.line or flat(minus(o.p, L.p))
	if L.clinch.o then to = b and b.line or L.f end
	if len(to) > 0.3 then
		L.spinT = clamp(wrap(yawOf(unit(to)) - L.yaw) * 18, -16, 16)
		face(L.yaw + L.spinT * dt)
	end
	local go = scale(minus(L.p, was), 1 / dt)
	if b then lean = b.wait and o.n > 0 and not L.clinch.o and 0.35 or (b.on or b.b == UP or o.close) and b.b.lean or clamp(0.35 + dot(go, L.f) * 0.014, 0.3, 1.2)
	elseif t < o.lastT + (o.close and 0.4 or 0.22) and o.n > 0 and o.last ~= DOWN then lean = o.last.lean
	elseif L.clinch.o then lean = 0
	elseif o.last == DOWN then lean = t < o.lastT + 0.4 and -0.1 or clamp(len(go) * 0.02, 0.1, 0.9)
	elseif o.done then lean = 0.15
	else lean = clamp(dot(go, L.f) * 0.02, -0.15, 1.2) end
	spring(L.a, L.av, { lean, clamp(dot(go, { L.f[2], -L.f[1], 0 }) * 0.015, -0.4, 0.4), 0 }, 190, 1, dt)
	L.at = { L.a[1], L.a[2], L.a[3] }
	L.turnOver(dt)
	place()
	local busy = o.last and bodyBusy(o.last.clip, 0.3)
	if L.clinch.o and not (b and (b.wait or b.on)) then if not bodyBusy(o.last.clip, 0.05) then act("xheld", 0.15) end
	elseif b and b.wait and b.b.x then
		if not b.froze then
			b.froze = true
			local was = Anim.rate
			Anim.rate, Anim.mix.most = 0.03, 0.0018
			local ok, why = pcall(act, b.b.clip, 0.06 * 0.03, clamp(b.from / Anim.of(b.b.clip).s, 0, 0.6), true)
			Anim.rate, Anim.mix.most = was, nil
			if not ok then L.frame.fault("fight", why) end
		end
	elseif b and (b.wait or o.n == 0 and not b.on and b.b == UP and len(minus(o.p, L.p)) < 3) then act(o.n == 0 and not o.hand and "fcharge" or "fwind", o.n == 0 and 0.07 or 0.12)
	elseif not (b and b.on or busy or o.close or o.dives and bodyBusy("gpush", 0.1)) then
		if o.dive and len(minus(o.dive, L.p)) < 4 then E.flightClip(false) else act("frush", b and 0.12 or 0.25) end
	end
	if b and t >= b.hitT then lands(o, t) end
end

X.watch = function()
	if X.on and L.fight ~= X.on then free(X.on, "the body does something else") end
	if X.hand and L.fight ~= X.hand then free(X.hand) end
	if L.pass.o and not L.hero then L.pass.off() end
	local o = X.loose
	if o then
		if L.fight or now() > o.till or not exists(o.e) or Hit.mine[o.e] then X.loose = nil else flies(o, now(), E.S.dt or 0.02) end
	end
end
return X
end
