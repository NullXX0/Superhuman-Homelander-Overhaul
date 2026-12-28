-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt


return function(E)
	local CFG, Fx = E.CFG, E.Fx
	local now, note, clamp, along, ray, dust, ring = E.now, E.note, E.clamp, E.along, E.ray, E.dust, E.ring
	local PI, BEND, SLOTS = math.pi, 1.7, 16
	local X = { list = {}, told = {} }
	X.clock = function(reach, clap)
		return { t0 = now(), T = clap and 0.03 + reach / CFG.clap_speed or 0.12 + reach / CFG.surge_speed, bend = clap and 1.15 or BEND, near = 0.8, reach = math.max(reach, 1.5) }
	end
	X.at = function(o, t) return o.near + (o.reach - o.near) * (1 - (1 - clamp((t - o.t0) / o.T, 0, 1)) ^ o.bend) end
	X.due = function(o, d) return o.T * (1 - (1 - clamp((d - o.near) / (o.reach - o.near), 0, 1)) ^ (1 / o.bend)) end
	local function slot(a) return math.floor((a % (2 * PI)) / (2 * PI / SLOTS)) end
	local CRUSHED = { hard = true, dust = { 0.16, 0.145, 0.13 }, haze = 1 }
	local function puff(o, p, size, a)
		if o.stone then Fx.marks.dust(p, size * 1.15, a, CRUSHED); return end
		if o.g.wet then dust(p, size, 1, a) else Fx.marks.dust(p, size, a, o.g) end end
	local function rider(o, kind, a, size, secs, k)
		local s = Fx.source(kind, { o.c[1], o.c[2], o.c[3] + 0.15 }, size, secs, a - PI / 2)
		if X.told[kind] == nil then X.told[kind] = true; note("the wave asks for " .. kind .. ": " .. (s and "it runs" or "not there")) end
		if not s then return end
		s.turn = a - PI / 2
		s.path = function(t)
			local r = X.at(o, t) * k
			if o.shut[slot(a)] then r = math.min(r, o.shut[slot(a)]) end
			return { o.c[1] + math.cos(a) * r, o.c[2] + math.sin(a) * r, (o.z[slot(a)] or o.c[3]) + 0.2 }
		end
	end
	X.go = function(o)
		local c = X.clock(o.reach, o.clap)
		for n, x in pairs(c) do o[n] = x end
		o.stone = not o.dir and not o.clap and (o.g.hard or o.g.firm) or nil
		o.z, o.shut, o.met, o.next, o.turn = {}, {}, {}, 1.3, math.random() * PI
		o.mid, o.half = o.dir and math.atan2(o.dir[2], o.dir[1]) or 0, o.dir and 0.62 or PI
		if #X.list >= 3 then table.remove(X.list, 1) end
		X.list[#X.list + 1] = o
		if not o.g.wet and not o.dir then
			for i = 1, 5 do puff(o, { o.c[1] + 0.8 * math.cos(1.257 * i), o.c[2] + 0.8 * math.sin(1.257 * i), o.c[3] + 0.3 }, 1.5 + 1.1 * o.k, 0.5) end
		end
		local n = o.dir and 7 or 14
		for i = 1, n do
			local a = o.mid + o.half * (2 * (i - 0.5) / n - 1) + (math.random() - 0.5) * 0.2
			if not o.g.wet and (o.dir or not (o.g.hard or o.g.firm)) then rider(o, o.dir and "ent_amb_dust" or "wheel_disp_dirt_dry", a, (1.1 + 1.5 * o.k) * (0.8 + 0.4 * math.random()), o.T * 1.2, 0.9 + 0.1 * math.random()) end
			if o.g.wet and i % 2 == 0 then rider(o, "exp_grd_fire_hydrant_jet_mist", a, 0.6 + 0.8 * o.k, o.T, 0.95)
			elseif i % 4 == 1 and o.g.burns then rider(o, "ent_amb_wind_grass", a, 1, o.T + 0.9, 1)
			elseif i % 4 == 3 and o.g.litter then rider(o, "ent_amb_wind_leaves", a, 1, o.T + 0.9, 0.9) end
		end
		return o
	end
	local function band(o, r)
		local far = r / o.reach
		local size = (1 + 0.065 * r) * (0.75 + 0.45 * o.k)
		local n = math.floor(clamp(2 * o.half * r / (1.1 * size), 5, o.dir and 16 or 40))
		local alpha, asked = (o.stone and 1.35 or 1) * CFG.surge_dust * (1 - 0.6 * far) * (o.stone and 1 or 0.7 + 0.3 * o.k), {}
		o.turn = o.turn + 0.5
		for i = 1, n do
			local a = o.mid + o.half * (2 * ((i + (o.dir and -0.5 or o.turn)) % n) / n - 1)
			local s, q = slot(a), r + (math.random() - 0.5) * 0.7 * size
			local x, y = o.c[1] + math.cos(a) * q, o.c[2] + math.sin(a) * q
			if not asked[s] and not o.shut[s] then
				asked[s] = true
				local z = o.z[s] or o.c[3]
				local _, n_, wall = ray({ o.c[1], o.c[2], o.c[3] + 1 }, { x, y, z + 1.2 }, 1)
				if wall and n_[3] < 0.5 then
					o.met[s] = (o.met[s] or 0) + 1
					if o.met[s] > 1 then o.shut[s] = math.max(wall - 0.3, 0.5) end
				else o.met[s] = nil end
				if not o.g.wet then
					local f = ray({ x, y, z + 1.3 + 0.5 * size }, { x, y, z - 1.6 - 0.6 * size }, E.SOLID)
					o.z[s] = f and f[3] or nil
				else o.z[s] = z end
				if not o.shut[s] and not o.z[s] then o.shut[s] = r end
			end
			if not o.shut[s] then
				local z = o.z[s] or o.c[3]
				puff(o, { x, y, z + 0.12 }, size, alpha)
				if o.stone and i % math.max(math.floor(n / 6), 1) == 0 then Fx.puff("ent_dst_concrete", { x, y, z + 0.15 }, 0.7 + 0.6 * o.k, 0.9) end
				if i % 2 == 0 or o.stone and Fx.near.ease > 0.8 then puff(o, { x, y, z + 0.55 * size }, size * 0.85, alpha * 0.55) end
			end
		end
		o.next = r + 1.2 * size
	end
	local function hang(o)
		for i = 1, o.dir and 5 or 9 do
			local a, r = o.mid + o.half * (2 * math.random() - 1), o.reach * (0.4 + 0.55 * math.random())
			if not o.shut[slot(a)] then
				Fx.after(0.12 * i, function() if Fx.near.spare() then puff(o, { o.c[1] + math.cos(a) * r, o.c[2] + math.sin(a) * r, (o.z[slot(a)] or o.c[3]) + 0.5 }, 1.9 + 1.1 * o.k, 0.3) end end)
			end
		end
	end
	X.tick = function(t)
		for i = #X.list, 1, -1 do
			local o = X.list[i]
			local r, rows = X.at(o, t), 0
			while o.next <= r and rows < (o.clap and o.dir and 4 or 2) do band(o, o.next); rows = rows + 1 end
			if t - o.t0 >= o.T and o.next > r then hang(o); table.remove(X.list, i) end
		end
	end
	X.cone = function(o, from, dir, k)
		local d = 1.5
		while d < math.min(o.reach, 46) do
			local far, at = d / o.reach, along(from, dir, d)
			local wide = 0.3 + 0.42 * d
			Fx.after(X.due(o, d), function() ring(at, dir, wide, 0.5 + 0.1 * d, math.floor(clamp(2 * PI * wide / (0.7 + 0.1 * d), 8, 20)), (0.3 + 0.26 * k) * (1 - 0.6 * far)) end)
			d = d * 1.32 + 0.9
		end
	end
	X.off = function() X.list = {} end
	return X
end
