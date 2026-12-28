-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local L, now, len, minus, plus, along, unit, dot, clamp, smooth, ray = E.L, E.now, E.len, E.minus, E.plus, E.along, E.unit, E.dot, E.clamp, E.smooth, E.ray
local SOLID = 1
local X = { clean = {}, walls = {}, blocked = 0, since = 0, checkT = 0, cleanT = 0, count = 0, hitT = -9 }
local ALL = {}
for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do
	local n = math.abs(x) + math.abs(y) + math.abs(z)
	if n == 1 or n == 3 then ALL[#ALL + 1] = unit({ x, y, z }) end
end end end
local function open(a, b) return not ray(a, b, SOLID) and not ray(b, a, SOLID) end
local function roomy(p)
	for i = 1, 3 do
		local d = { i == 1 and 0.9 or 0, i == 2 and 0.9 or 0, i == 3 and 1.2 or 0 }
		if not open(minus(p, d), plus(p, d)) then return false end
	end
	return true
end
local function ways(p, far)
	local n = 0
	for _, d in ipairs(ALL) do if open(p, along(p, d, far)) then n = n + 1 end end
	return n
end
local function sky(p) return open(p, { p[1], p[2], p[3] + 60 }) end
local function goal(p)
	for i = #X.clean, math.max(#X.clean - 4, 1), -1 do
		local c = X.clean[i]
		if len(minus(c, p)) < 150 and roomy(c) and ways(c, 4) >= 3 then return c, "where they were" end
	end
	for _, r in ipairs({ 4, 9, 16 }) do
		for _, d in ipairs(ALL) do
			local q = along(p, d, r)
			if d[3] > -0.1 and sky(q) and roomy(q) then return q, "close by" end
		end
	end
	local q = ray({ p[1], p[2], p[3] + 150 }, { p[1], p[2], p[3] - 5 }, SOLID)
	return { p[1], p[2], (q and q[3] or p[3] + 20) + 3 }, "over it"
end
local function anew(p, t) X.anchor, X.since, X.blocked, X.walls = p, t, 0, {} end
local function leave(t, why)
	local to, where = goal(L.p)
	X.count = X.count + 1
	E.log(string.format("shut in at %.0f %.0f %.0f (%s): out to %.1f m from here, %s", L.p[1], L.p[2], L.p[3], why, len(minus(to, L.p)), where))
	if L.hero then E.heroOff("brake") end
	L.state.go("hover")
	L.stun, L.hurt = nil, nil
	X.go = { flight = L.t0, from = L.p, to = to, t0 = t, s = clamp(len(minus(to, L.p)) / 40, 0.2, 0.6) }
	E.sound("whoosh", 0.7, L.p)
end
X.off = function() X.go = nil end
X.carry = function()
	local o, t = X.go, now()
	if o and o.flight ~= L.t0 then o, X.go = nil, nil end
	if not o then return false end
	local u = clamp((t - o.t0) / o.s, 0, 1)
	L.p = along(o.from, minus(o.to, o.from), smooth(u))
	L.move.lead("out", { 0, 0, 0 })
	if u >= 1 then
		X.go, X.clean, X.link = nil, { L.p }, L.p
		L.move.lead("out", along({ 0, 0, 1 }, unit(minus(o.to, o.from), L.f), 3))
		anew(L.p, t)
	end
	return true
end
X.watch = function(dt, hit, w, clear)
	local t, p = now(), L.p
	if X.t0 ~= L.t0 then X.t0, X.go, X.clean, X.link = L.t0, nil, {}, p; anew(p, t) end
	if hit > 0 then X.hitT = t end
	if t > X.cleanT then
		X.cleanT = t + 0.15
		local far = len(minus(p, X.link))
		if far > 150 then X.link, X.clean = p, {}
		elseif clear or far > 0.05 and (open(X.link, p) or far > 10 and t - X.hitT > 3 or sky(p)) then X.link = p end
		local last = X.clean[#X.clean]
		if hit <= 0 and X.link == p and (not last or len(minus(p, last)) > 0.8) and roomy(p) then
			X.clean[#X.clean + 1] = p
			if #X.clean > 12 then table.remove(X.clean, 1) end
		end
	end
	if len(minus(p, X.anchor)) > 2.5 then anew(p, t); return end
	if hit > 0 and w then
		X.blocked = X.blocked + dt
		local new = true
		for _, n in ipairs(X.walls) do if dot(n, w.n) > 0.5 then new = false end end
		if new then X.walls[#X.walls + 1] = w.n end
	elseif X.blocked > 0 then X.blocked = math.max(0, X.blocked - 0.3 * dt); if X.blocked == 0 then anew(p, t); return end end
	if #X.walls < 2 or X.blocked < 0.5 or t - X.since < 1.2 or t < X.checkT then return end
	X.checkT = t + 0.3
	if X.link == p or open(X.link, p) then return end
	local free = ways(p, 4)
	if free <= 5 then leave(t, free .. " ways free of 14")
	elseif #X.walls > 2 and t - X.since > 3 and X.blocked > 1.6 then leave(t, "every way is a blow") end
	return X.go ~= nil
end
return X
end
