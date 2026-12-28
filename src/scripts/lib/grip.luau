-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
local call, now = E.call, E.now
local dot, len, unit, along, minus, flat, clamp = E.dot, E.len, E.unit, E.along, E.minus, E.flat, E.clamp
local exists, coords, velocity, ray, sort, sizeOf = E.exists, E.coords, E.velocity, E.ray, E.sort, E.sizeOf
local Near, Hit = E.Near, E.Hit

local CFG = E.CFG.hand
local THROUGH = 95
local NAME = { ped = "person", car = "car", obj = "thing" }
local X = { near = {}, asked = {}, turn = 0, nearT = 0, seeT = 0, deaf = {}, deafT = 0, left = {}, room = { press = 60, hold = 24, let = 30 } }

X.say = function(what, ...)
	X.room[what] = X.room[what] - 1
	if X.room[what] >= 0 then E.log("grip: " .. string.format(...)) end
end
local function mine(e) return E.made[e] or Hit.mine[e] or e == E.me() end
local function sees(a, b)
	local q, n, _, e = ray(a, b, THROUGH)
	for _ = 1, 5 do
		if not (q and e and mine(e)) then break end
		q, n, _, e = ray(a, b, THROUGH, e)
	end
	if q and e and mine(e) then q, n, _, e = ray(a, b, 1) end
	return q, n, q and len(minus(q, a)) or nil, e
end
local function start(cam, body) return along(cam.p, cam.f, math.max(0, dot(minus(body, cam.p), cam.f))) end
X.point = function(cam, body, range) local a = start(cam, body); return (sees(a, along(a, cam.f, range))) end
local function middle(kind, r, p) return { p[1], p[2], p[3] + (kind == "obj" and 0.5 * r or kind == "car" and 0.2 or 0.2) } end
local function beside(cam, kind, r, p)
	local d = minus(p, cam.p)
	local z = dot(d, cam.f)
	if z < 0.5 then return nil end
	local w = along(d, cam.f, -z)
	local gap
	if kind == "ped" and r <= 0.8 then gap = math.min(len({ w[1], w[2], w[3] + clamp(-w[3], -1.1, 0.55) }) - 0.25, len({ w[1], w[2], w[3] - 0.2 }) - 0.45)
	elseif kind == "car" then gap = len({ w[1], w[2], w[3] * 1.7 }) - 0.55 * math.min(r, 6) - 0.3 * math.max(r - 6, 0)
	else gap = len(w) - 0.6 * r end
	return math.deg(math.atan2(math.max(0, gap), z))
end
local function clear(a, head, o)
	local p, how = o.p, o.kind == "ped" and 7 or 4
	local function free(from, to)
		local q, _, l = ray(from, to, 1, nil, how)
		return not q or l > len(minus(to, from)) - math.min(o.r, 5) - 0.6
	end
	return free(a, p) or free(head, p) or o.kind == "ped" and free(a, { p[1], p[2], p[3] + 0.5 })
end
local rails = {}
X.train = function(e)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	if not model then return false end
	if rails[model] == nil then rails[model] = call("VEHICLE::IS_THIS_MODEL_A_TRAIN", "u64->b", model) == true end
	return rails[model]
end
local function saint(e, kind) return kind == "car" and Hit.saint(e) and not X.train(e) end
local function reason(e)
	if Hit.mine[e] then return "in the hand" end
	if not exists(e) then return "gone" end
	if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, false) == true then return "in a car that was just thrown" end
	if not Hit.street(e) then return "of the story, kind " .. tostring(call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", e)) end
	return "just thrown, or did not come"
end

local function nearest(u, v) return u.d < v.d end
local function tell(o)
	local long = o.kind == "ped" and E.beast(o.e)
	if long then o.beast, o.small = true, long < CFG.beast; if o.small then o.r = math.min(o.r, math.max(long, 0.1)) end end
	return o
end
local PORTION = 18
local function fill(i, at, r, from, slowly)
	local all, list, seen = {}, {}, {}
	for _, e in ipairs(Near.list(at, r, i == 11 and 2 or i > 2 and 3 or i)) do
		local p = e ~= E.me() and coords(e)
		if p then all[#all + 1] = { e = e, d = len(minus(p, from)) } end
	end
	table.sort(all, nearest)
	local n = 0
	local function weighs(most)
		while most > 0 do
			n, most = n + 1, most - 1
			local x = all[n]
			if not x or #list >= 60 then return true end
			local what, kind = sort(x.e)
			if what and kind == "ped" and call("PED::IS_PED_A_PLAYER", "h->b", what) == true then what = nil end
			if what and not seen[what] then
				seen[what] = true
				local o = { e = what, kind = kind, r = sizeOf(what, kind) }
				tell(o)
				if i ~= 11 or o.r > 5 then list[#list + 1] = o end
			elseif i == 1 and not what then list[#list + 1] = { e = x.e, kind = "ped", r = 0.8, why = reason(x.e) } end
		end
		return false
	end
	if slowly then X.job = { t = now(), i = i, weighs = weighs, list = list, near = X.near } else weighs(999); X.near[i] = list end
end
local function ask(i, cam, body, reach, slowly)
	X.job = nil
	if slowly then X.askedI = i else X.asked[i] = now() end
	if i == 5 then fill(11, along(body, cam.f, 0.65 * CFG.reach_big), 0.45 * CFG.reach_big, body, slowly); return end
	reach = math.min(reach, 120)
	if i <= 2 then fill(i, along(body, cam.f, 0.5 * reach), 0.5 * reach + 5, body, slowly)
	elseif i == 3 then fill(3, along(body, cam.f, 8), 14, body, slowly)
	elseif X.spot and len(minus(X.spot, body)) > 16 then fill(4, X.spot, 9, X.spot, slowly)
	else X.near[4] = nil end
end

local WIDE = { ped = CFG.near_ped, car = CFG.near_car, obj = CFG.near_thing }
local function better(u, v) return u.s < v.s end
local function weigh(cam, body, reach)
	local a, ahead = start(cam, body), unit(flat(cam.f), { 0, 1, 0 })
	local q, _, l, hit = sees(a, along(a, cam.f, math.max(reach, CFG.reach_big) + 6))
	X.spot = q and l <= reach + 6 and q or nil
	local what, kind = nil, nil
	if hit then what, kind = sort(hit) end
	local front = l or math.max(reach, CFG.reach_big) + 6
	local own = call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
	local _, _, _, floor = ray(body, { body[1], body[2], body[3] - 2.5 }, 18)
	local all, got, somebody = {}, {}, false
	local function add(o)
		local p = not got[o.e] and (o.e ~= floor or o.e == what and o.kind ~= "ped" and o.r > 5) and not Hit.mine[o.e] and exists(o.e) and coords(o.e)
		if not p then return end
		got[o.e] = true
		p = middle(o.kind, o.r, p)
		local d, z = minus(p, body), dot(minus(p, a), cam.f)
		local x = { e = o.e, kind = o.kind, r = o.r, beast = o.beast, small = o.small, why = o.why, p = p, d = len(d), off = beside(cam, o.kind, o.r, p) or 180 }
		if x.d > reach + x.r and not (x.kind == "car" and x.r > 5 and x.d <= CFG.reach_big + x.r and (x.e == what or x.off <= 2)) then return end
		all[#all + 1] = x
		x.under = o.e == what or x.off <= 0 and z < front + (x.kind == "ped" and 0.6 or math.min(x.r, 6))
		local huge = x.kind == "obj" and x.r > CFG.biggest
		if x.why or huge and not (x.e == what and x.r <= CFG.biggest_seen) or x.small or x.e == own and not x.under then return end
		local wide = (WIDE[x.kind] + math.min(40 / math.max(z, 1.6), 25)) * (X.want and X.want.e == x.e and CFG.keep or 1) * (X.open or 1)
		local s
		if x.kind ~= "obj" and not x.beast and x.off <= wide then somebody = true end
		x.huge = huge
		if huge then s = 1 + 0.05 * math.min(x.d, 60)
		elseif x.under then s = (x.kind == "ped" and -140 or x.e == what and -120 or x.kind == "car" and -110 or -100) + 0.12 * x.d
		elseif x.off <= wide then
			s = x.off + 0.12 * x.d - (x.kind == "ped" and 10 or x.kind == "car" and 5 or x.r <= 0.26 and -4 or 1.5 * math.min(x.r, 3)) - (X.want and X.want.e == x.e and 4 or 0)
		elseif x.d <= CFG.ball and dot(d, ahead) > 0.3 * x.d then s = 60 + x.d - (x.kind == "ped" and 10 or 0) end
		if s and x.beast then s = x.under and -90 + 0.12 * x.d or s + 300 end
		x.s = s
	end
	for i = 1, 4 do for _, o in ipairs(X.near[i] or {}) do add(o) end end
	for _, o in ipairs(X.near[11] or {}) do add(o) end
	if what and not got[what] then add(tell({ e = what, kind = kind, r = sizeOf(what, kind) })) end
	local order = {}
	for _, x in ipairs(all) do if x.s then order[#order + 1] = x end end
	if somebody then for _, x in ipairs(order) do if x.huge then x.s = x.s + 200 end end end
	table.sort(order, better)
	return all, order, a, { body[1], body[2], body[3] + 0.6 }
end
local function free(x, a, head)
	if saint(x.e, x.kind) then x.why = "a car of the story"
	elseif x.kind == "obj" and x.r > CFG.biggest and (call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", x.e) or 0) >= 7 then x.why = "a big thing of the story"
	elseif not x.under and not clear(a, head, x) then x.why = "behind a wall" end
	if x.why then X.deaf[x.e] = now() + 0.4 end
	return x.why == nil
end
X.watch = function(cam, body, reach)
	local t, o = now(), X.job
	if o then
		if o.near ~= X.near or t - o.t > 1 then X.job = nil
		elseif o.weighs(PORTION) then X.near[o.i], X.asked[X.askedI], X.job = o.list, t, nil
		elseif t - (X.wantT or 0) < 0.12 then return end
	elseif t >= X.nearT then
		X.nearT, X.turn = t + 0.05, X.turn % 5 + 1
		ask(X.turn, cam, body, reach, true)
		X.late = not X.late
		if X.late then return end
	end
	X.late = false
	if t < X.seeT then return end
	X.seeT = t + 0.05
	if t > X.deafT then X.deafT, X.deaf = t + 5, {} end
	local _, order, a, head = weigh(cam, body, reach)
	local best, looks = nil, 0
	for _, x in ipairs(order) do
		if (X.deaf[x.e] or 0) < t then
			looks = looks + 1
			if free(x, a, head) then best = x; break end
			if looks >= 5 then break end
		end
	end
	X.want, X.wantT = best, t
end

X.take = function(cam, body, reach)
	E.calls.fresh()
	for i = 1, 4 do if i == 1 or now() - (X.asked[i] or -9) > 0.8 then ask(i, cam, body, reach) end end
	if now() - (X.asked[5] or -9) > 1.2 then ask(5, cam, body, reach) end
	local all, order, a, head = weigh(cam, body, reach)
	local shown = X.want and now() - (X.wantT or -9) < 0.3 and X.want.e
	local main
	for _, x in ipairs(order) do if x.e == shown and free(x, a, head) then main = x; break end end
	for i = 1, main and 0 or math.min(#order, 12) do if free(order[i], a, head) then main = order[i]; break end end
	local own = call("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
	local list, n, taken = {}, { ped = 0, car = 0, obj = 0 }, {}
	local function take(x) taken[x.e] = true; list[#list + 1] = x; n[x.kind] = n[x.kind] + 1 end
	local function most(kind) return kind == "ped" and CFG.peds or kind == "car" and main.kind == "car" and CFG.cars or kind == "obj" and main.kind ~= "car" and CFG.things or 0 end
	local function fits(x, look)
		return not x.why and not x.small and (x.beast or false) == (main.beast or false) and (look and x.kind == "ped" and x.s and x.s < 50 or x.m <= CFG.round)
			and (x.kind == "ped" or x.r <= (x.kind == "car" and CFG.truck or CFG.biggest)) and x.e ~= own
	end
	X.left, X.main, X.from, X.head = {}, main and main.e, a, head
	if main then
		take(main)
		for _, x in ipairs(all) do x.m = len(minus(x.p, main.p)) - math.min(main.r, 5) - x.r end
		table.sort(all, function(u, v) return u.m < v.m end)
		for _, kind in ipairs({ "ped", "car", "obj" }) do
			local looks = 0
			for round = 1, kind == "ped" and 2 or 1 do
				for _, x in ipairs(round == 1 and kind == "ped" and order or all) do
					if n[kind] >= most(kind) or looks >= 12 then break end
					if x.kind == kind and not taken[x.e] and fits(x, round == 1) then
						looks = looks + 1
						if free(x, a, head) then take(x) end
					end
				end
			end
		end
		for _, x in ipairs(order) do
			x.fits = most(x.kind) > 0 and fits(x, true)
			if not taken[x.e] and not x.why and #X.left < 16 then X.left[#X.left + 1] = x end
		end
	end
	local seen, lost = { ped = 0, car = 0, obj = 0 }, {}
	for _, x in ipairs(all) do
		seen[x.kind] = seen[x.kind] + (x.beast and 0 or 1)
		if (x.kind == "ped" and not x.beast or x.kind == "car" and not main) and not taken[x.e] then lost[#lost + 1] = x end
	end
	table.sort(lost, function(u, v) return u.off < v.off end)
	local no = ""
	for i = 1, math.min(#lost, 3) do
		local x = lost[i]
		no = no .. string.format("; not the %s %.0f m away, %.0f deg beside: %s", x.kind == "car" and string.format("%s of radius %.1f", X.train(x.e) and "train" or "car", x.r) or "person", x.d, x.off,
			x.why or x.kind == "ped" and n.ped >= CFG.peds and "no place left" or "too far from the crosshair")
	end
	if not main and now() - (X.noT or -9) < 1 then X.want = nil; return list end
	X.noT = not main and now() or nil
	X.say("press", "%s; %d people, %d cars, %d things come of %d, %d, %d within %.0f m%s", main and string.format("%s %s, %.0f m away, %.1f deg beside", main.beast and "beast" or NAME[main.kind], main.e == shown and "as shown" or "not shown before", main.d, main.off) or "nothing",
		n.ped, n.car, n.obj, seen.ped, seen.car, seen.obj, reach, no)
	X.want = nil
	return list
end
X.next = function(body, held)
	local n, alone = { ped = 0, car = 0, obj = 0 }, #held == 0
	for _, m in ipairs(held) do n[m.kind] = (n[m.kind] or 0) + 1 end
	for i = 1, #X.left do
		local x = X.left[i]
		local what, kind = sort(x.e)
		local at = what == x.e and not Hit.mine[what] and coords(what)
		if at and (alone or x.fits and n[kind] < (kind == "ped" and CFG.peds or kind == "car" and CFG.cars or CFG.things)) and len(minus(at, body)) < CFG.reach + 40 then
			x.kind, x.p = kind, middle(kind, x.r, at)
			local head = { body[1], body[2], body[3] + 0.6 }
			if free(x, E.plus(X.from, minus(head, X.head)), head) then table.remove(X.left, i); return x end
		end
	end
	return nil
end
X.bolt = function(m, after)
	local model = m.kind == "obj" and (m.model or call("ENTITY::GET_ENTITY_MODEL", "h->u64", m.e))
	if model then
		model = tostring(model)
		X.firm = X.firm or {}
		if X.firm[model] and not Hit.gives[model] then Hit.fixed[model] = true end
		X.firm[model] = true
	end
	X.say("hold", "a %s of radius %.1f is part of the map (static %s, bolted %s, dynamic %s, %.0f m away), given up after %.2f s", NAME[m.kind], m.r, tostring(call("ENTITY::IS_ENTITY_STATIC", "h->b", m.e)), tostring(m.bolted), tostring(m.dynamic), m.far0 or 0, after)
end

X.pack = function(list)
	local order = {}
	for i, m in ipairs(list) do order[i] = m end
	table.sort(order, function(u, v) return u.r > v.r end)
	local low, high = { 0, 0, 0 }, { 0, 0, 0 }
	for i, m in ipairs(order) do
		m.room = m.kind == "ped" and math.max(0.8, 0.85 * m.r) or m.kind == "car" and 0.8 * m.r or 0.72 * m.r + 0.14
		local best, at = nil, { 0, 0, 0 }
		for k = 0, i > 1 and 13 or -1 do
			local z = 1 - (2 * k + 1) / 14
			local w, turn = math.sqrt(1 - z * z), 2.4 * k + i
			local dir = unit({ math.cos(turn) * w, math.sin(turn) * w, 0.8 * z })
			local s = 0
			for _ = 1, 4 do
				local open = true
				for q = 1, i - 1 do
					local o = order[q]
					local b, g = dot(dir, o.off), o.room + m.room + 0.15
					local c = b * b - dot(o.off, o.off) + g * g
					if c > 0 then
						c = math.sqrt(c)
						if s > b - c and s < b + c - 1e-4 then s, open = b + c, false end
					end
				end
				if open then break end
			end
			if not best or s < best then best, at = s, along({ 0, 0, 0 }, dir, s) end
		end
		m.off = at
		for q = 1, 3 do low[q], high[q] = math.min(low[q], at[q] - m.room), math.max(high[q], at[q] + m.room) end
	end
	local c, r = { (low[1] + high[1]) / 2, (low[2] + high[2]) / 2, (low[3] + high[3]) / 2 }, 0
	for _, m in ipairs(order) do
		m.off = minus(m.off, c)
		r = math.max(r, len(m.off) + m.room)
	end
	return r
end

local FAR = { { 1, 62, 22 }, { 2, 88, 32 }, { 1, 102, 22 }, { 2, 145, 32 }, { 1, 142, 22 }, { 2, 202, 32 } }
local function far(i, at)
	local list = {}
	for _, e in ipairs(Near.list(at, FAR[i][3], FAR[i][1])) do
		local what, kind = sort(e)
		if what and kind ~= "obj" and #list < 30 then list[#list + 1] = { e = what, kind = kind, r = sizeOf(what, kind) } end
	end
	X.near[4 + i] = list
end
X.look = function(cam, body)
	local t = now()
	if t < X.nearT then return end
	X.nearT = t + 0.06
	for _ = 1, 8 do
		X.turn = X.turn % 8 + 1
		if X.turn <= 2 then ask(X.turn, cam, body, 62); return end
		local i = X.turn - 2
		if not X.goal or X.goal.far > FAR[i][2] - FAR[i][3] then far(i, along(start(cam, body), cam.f, FAR[i][2])); return end
		X.near[4 + i] = nil
	end
end
X.aim = function(cam, body)
	local t = now()
	local a = start(cam, body)
	local q, n, l, e = sees(a, along(a, cam.f, CFG.range))
	local what, kind = sort(e)
	local who = what and kind ~= "obj" and not saint(what, kind) and what or nil
	if not who then
		local best
		for i = 1, 10 do
			for _, o in ipairs(i ~= 3 and i ~= 4 and X.near[i] or {}) do
				local p = o.kind ~= "obj" and not o.why and (X.deaf[o.e] or 0) < t and not Hit.mine[o.e] and exists(o.e) and coords(o.e)
				if p then
					p = middle(o.kind, o.r, p)
					local off, had = beside(cam, o.kind, o.r, p), X.who == o.e
					if off and dot(minus(p, a), cam.f) > 1.5 and off < (had and CFG.lose or CFG.grip) and (not best or off - (had and 0.8 or 0) < best) then
						if clear(a, a, { p = p, r = o.r, kind = o.kind }) and not saint(o.e, o.kind) then best, who = off, o.e else X.deaf[o.e] = t + 0.6 end
					end
				end
			end
		end
	end
	if who and call("ENTITY::IS_ENTITY_DEAD", "h->b", who) == true and who ~= what then who = nil end
	X.who = who
	X.goal = { p = q or along(a, cam.f, CFG.range), n = q and n or nil, e = who, far = l or CFG.range, none = q == nil, f = cam.f }
	return X.goal
end
X.at = function(g, from, speed, r)
	local p = g.e and exists(g.e) and coords(g.e)
	if p then
		p = { p[1], p[2], p[3] + 0.15 }
		return along(p, velocity(g.e), len(minus(p, from)) / speed), g.e
	end
	return g.n and along(g.p, g.n, math.min(0.45 * r, 1.2)) or g.p, nil
end
X.off = function() X.near, X.asked, X.deaf, X.goal, X.who, X.want, X.left, X.spot = {}, {}, {}, nil, nil, nil, {}, nil end
return X
end
