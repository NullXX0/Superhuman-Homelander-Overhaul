-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt






return function(E)
local call, log, clamp = E.call, E.log, E.clamp
local KIND, WHERE = 0x29EB2A7, 0x10
local RED, WHITE, CYLINDER = 0x333FC632, 0x067FA8F3, 0x94FDAE17
local MOST = 24

local function new()
local T = { here = {}, before = {}, RED = RED, WHITE = WHITE }
T.able = function()
	if T.ok ~= nil then return T.ok end
	T.ok = false
	local base = tonumber(call("VISE::_GAME_IMAGE_BASE", "->u64"))
	local fine, d = pcall(vise.memory.read, base and base + KIND or 0, 24)
	if not (base and fine and d and buffer.readu32(d, WHERE) == 0x474B79D6 and buffer.readu32(d, WHERE + 4) == 0x5BEAAD65) then
		log("tube: another build of the game: no beam, only its light and what it burns")
		return false
	end
	local at = base + KIND
	local s = buffer.create(0x60)
	buffer.writeu32(s, 0, at % 4294967296)
	buffer.writeu32(s, 4, math.floor(at / 4294967296))
	buffer.writeu32(s, 8, CYLINDER)
	T.s, T.ok = s, true
	return true
end
local function drop(list)
	for i = #list, 1, -1 do
		if call("GRAPHICS::_REMOVE_MARKER", "i32->i32", list[i]) == nil and not T.dead then T.dead, T.made = true, nil; log("tube: they cannot be taken away: no more of them") end
		list[i] = nil
	end
end
T.put = function(a, d, l, w, colour, solid)
	if not T.able() or T.dead or #T.here >= MOST or solid < 0.01 or l < 0.001 then return false end
	local s = T.s
	buffer.writef32(s, 0x18, a[1]); buffer.writef32(s, 0x1C, a[2]); buffer.writef32(s, 0x20, a[3])
	buffer.writeu32(s, 0x28, colour)
	buffer.writef32(s, 0x38, math.acos(clamp(d[3], -1, 1)))
	buffer.writef32(s, 0x3C, 0)
	buffer.writef32(s, 0x40, math.atan2(d[1], -d[2]))
	buffer.writef32(s, 0x48, w); buffer.writef32(s, 0x4C, w); buffer.writef32(s, 0x50, l); buffer.writef32(s, 0x54, 1)
	buffer.writef32(s, 0x58, clamp(solid, 0, 1))
	local h = call("GRAPHICS::_CREATE_MARKER", "sbuf->i32", s)
	if not h or h == 0 or h == -1 then
		T.fullT = E.now()
		T.miss = (T.miss or 0) + 1
		if T.miss == 1 then log("tube: the game made no cylinder (" .. tostring(h) .. ")") end
		if T.miss == 30 then T.dead = true; log("tube: " .. (T.made and "no room for more now" or "it never does") .. ": no beam, only its light") end
		return false
	end
	T.miss = 0
	if not T.made then T.made = true; log(string.format("tube: the first cylinder is number %d, %.2f m long, %.3f m wide", h, l, w)) end
	T.here[#T.here + 1] = h
	return true
end
T.short = function() return T.fullT ~= nil and E.now() - T.fullT < 60 end
T.next = function()
	drop(T.before)
	T.here, T.before = T.before, T.here
end
T.off = function()
	drop(T.here); drop(T.before)
	if T.made then T.dead, T.miss = nil, 0 end
end
return T
end
local T = new()
T.new = new
return T
end
