-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt



return function(E)
local call, now, log, me, J, L, Hit, Tk = E.call, E.now, E.log, E.me, E.J, E.L, E.Hit, E.Tk
local len, minus, exists, coords, velocity, ray, isPed = E.len, E.minus, E.exists, E.coords, E.velocity, E.ray, E.isPed
local C = {
	most = 12,
	known = 40,
	least = 25,
	longest = 40,
	sees = 28,
	back = 11,
	swoop = 25,
	close = 3.6,
	gone = 24,
	calm = 7,
	apart = 9,
	trip = 0.45,
	armed_brave = 0.35,
	voices = 3,
	heard = 55,
	kneel = 0,
}
local KINDS = { run = 34, beg = 30, curl = 18, back = 18 }
local LINES = {
	run = { first = { "still 0.5, cry, run 3.5, trip, glance 0.9, run 9", "flinch 0.7, cry, run 5, glance 1, run 4, trip, run 8", "gasp 1.8, look 0.7, cry, run 12" },
		again = { "cry, run 4, trip, glance 0.7, run 9", "flinch 0.5, cry, run 12", "cry, duck 0.9, run 5, glance 0.8, run 8" } },
	beg = { first = { "still 0.6, cry, kneel 3.5, duck 2.2, kneel 4, hoarse, duck 3, kneel 3", "gasp 1.6, cry, kneel 4.5, away 1.6, kneel 3.5, hoarse, duck 4", "flinch 0.6, cry, duck 2, kneel 5, duck 2.5, hoarse, kneel 4" },
		again = { "cry, kneel 4, duck 3, kneel 3.5, duck 3", "cry, duck 1.5, kneel 6, hoarse, duck 3", "flinch 0.4, cry, away 1.4, kneel 5, duck 4" } },
	curl = { first = { "still 0.7, mute, duck 5, hoarse, look 0.8, duck 5", "flinch 0.5, cry, duck 6, hoarse, duck 4", "gasp 1.4, duck 4.5, cry, look 0.7, duck 6" },
		again = { "cry, duck 7, hoarse, duck 4", "flinch 0.4, cry, duck 5, look 0.6, duck 5", "mute, still 0.4, duck 4, cry, duck 5" } },
	back = { first = { "still 0.8, hands 2, away 1.6, cry, hands 1.6, away 1.4, run 10", "look 0.8, mute, hands 2.4, away 1.8, hoarse, hands 1.5, cry, run 9, glance 0.8, run 5", "gasp 1.3, hands 1.8, cry, away 1.5, hands 1.2, run 9" },
		again = { "cry, hands 1.2, away 1.3, run 10", "flinch 0.5, hands 1.6, cry, run 6, trip, run 7", "cry, look 0.5, away 1.2, hands 1, run 11" } },
	brave = { first = { "still 0.5, curse, fight 4, duck 1.4, cry, fight 3, run 9", "look 0.6, cry, away 1.4, fight 4.5, duck 1.8, run 10" },
		again = { "cry, fight 3, run 5, fight 2.5, run 8", "curse, fight 3.5, duck 1.2, cry, run 10" } },
	swoop = { "cry, duck 1.5, run 8", "duck 1.8, cry, look 0.6, run 7", "cry, run 3, duck 1.2, run 7" },
	up = { "gasp 1.6, look 0.6, cry, run 9", "cry, run 5, glance 0.8, run 6", "still 0.3, cry, duck 2, run 9" },
	leave = { "look 0.7, run 9", "still 0.5, look 0.5, run 8", "look 1, away 1.5, run 7" },
	story = { "look 1, run 9", "still 0.6, run 10" },
}
local CURSES = { 0xA2BF3AD2, 0x7544FF0B }
local GASP, KNEEL = 0xCFC20DF1, C.kneel
local X = { who = {}, order = {}, busy = {}, used = {}, at = nil, lookI = 0, voiceT = 0, gasps = 0, gasped = 0, said = 0 }
local function yes(name, e) return call(name, "h->b", e) == true end
local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: dread, " .. string.format(...)) end end
local function about(s) return s * (0.8 + 0.4 * math.random()) end
local function drop(list, x) for i = #list, 1, -1 do if list[i] == x then table.remove(list, i) end end end
local function read(x)
	local out = {}
	if type(x) ~= "string" then for k, v in pairs(x) do out[k] = read(v) end; return out end
	for a, s in string.gmatch(tostring(x), "(%a+)%s*([%d%.]*)") do out[#out + 1] = { a, tonumber(s) or 0 } end
	return out
end
LINES = read(LINES)
local function model(e) return tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)) end
local function mine(e)
	return e ~= nil and e ~= me() and exists(e) and isPed(e) and yes("PED::IS_PED_HUMAN", e) and not yes("PED::IS_PED_A_PLAYER", e) and not yes("ENTITY::IS_ENTITY_DEAD", e)
		and Hit.street(e) and e ~= call("PLAYER::_GET_PARTNER_PED", "->h") and not L.street.cop(e)
end
local function armed(e) return call("WEAPON::IS_PED_ARMED", "h,i32->b", e, 7) == true end
local function kindOf(e)
	if armed(e) and math.random() < C.armed_brave then return "brave" end
	local n = 100 - (KINDS[X.last] or 0)
	n = n * math.random()
	for k, part in pairs(KINDS) do if k ~= X.last then n = n - part; if n <= 0 then X.last = k; return k end end end
	return "run"
end
local function forget(o) X.who[o.e] = nil; drop(X.order, o); drop(X.busy, o) end
local function block(o, on)
	if o.blocked == on then return end
	o.blocked = on
	if exists(o.e) then call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", o.e, on) end
end
local function apartFrom(e, till)
	local w = L.crowd.who[e]
	if not w then L.crowd.seated(e); w = L.crowd.who[e] end
	if w then
		w.level, w.nextT = 2, till
		if w.line then w.i, w.stepT = 99, 0 end
	end
	if Tk.seen_ then Tk.seen_[e] = till end
end
local function over(o, t, hard)
	drop(X.busy, o)
	block(o, false)
	if o.stage == "on" and (o.act == "fight" or not hard and o.act ~= "run" and o.d < C.sees) and exists(o.e) then call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", o.e, me(), 0, 0) end
	o.line, o.stage, o.act, o.scream, o.how = nil, nil, nil, nil, nil
	o.calmT = t + C.calm * (0.8 + 0.6 * math.random())
end
local function scene(o, id, s) call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", o.e, id, math.floor(1000 * s), true, 0, -1, false); o.scenario = true end
local ACT = {
	still = function(o, s) call("TASK::TASK_STAND_STILL", "h,i32->", o.e, math.floor(1000 * s)) end,
	flinch = function(o) call("TASK::TASK_EVASIVE_ANIM", "h,h,i32->", o.e, me(), 0x2081) end,
	look = function(o, s) call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", o.e, me(), 0, 0, 0, J("default_shocked"), s, 0, 4) end,
	hands = function(o, s)
		o.up = not o.up
		if o.up then call("TASK::TASK_COWER", "h,i32,h,i32->", o.e, math.floor(1000 * math.max(s, 1.6)), me(), 0)
		else call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", o.e, me(), 0, 0, 0, J("default_shocked"), s, 0, 4) end
	end,
	duck = function(o, s) call("TASK::TASK_COWER", "h,i32,h,i32->", o.e, math.floor(1000 * s), me(), 0) end,
	run = function(o) call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", o.e, me(), 0, 0) end,
	fight = function(o) call("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", o.e, me(), 0, 0, 0, 0) end,
	away = function(o)
		local x, y = o.p[1] - X.at[1], o.p[2] - X.at[2]
		local l = math.max(math.sqrt(x * x + y * y), 0.1)
		call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", o.e, o.p[1] + 9 * x / l, o.p[2] + 9 * y / l, o.p[3], 1, E.NOBODY, false, 0, -1)
	end,
}
ACT.glance = ACT.look
ACT.kneel = function(o, s) scene(o, KNEEL, s) end
ACT.gasp = function(o, s)
	if X.gasps >= 4 and X.gasped == 0 then ACT.still(o, s) else scene(o, GASP, s); o.proofT = now() + 0.9 end
end
ACT.trip = function(o)
	Tk.fling(o.e, 0, 450, 1000)
	o.stage, o.sinceT, o.upT, o.tripped = "wait", now(), nil, true
end
local function voice(o, t)
	if not o.scream or t < o.cryT or t < X.voiceT or o.d > C.heard then return end
	if (call("AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", o.e) or 0) ~= 0 then o.cryT = t + 0.15 + 0.25 * math.random(); return end
	X.voiceT = t + 1 / C.voices * (0.7 + 0.6 * math.random())
	Tk.cry(o.e, o.curse and CURSES[math.random(#CURSES)] or nil)
	o.curse, o.left, o.cryT = nil, o.left - 1, t + 0.6 + 0.7 * math.random()
	if o.left <= 0 then o.left, o.cryT = math.random(2, 3), t + (o.scream == "hoarse" and 4.5 or 2.2) + 1.8 * math.random() end
end
local function pick(lines, t)
	local n = #lines
	local i = math.random(n)
	for _ = 1, n do if (X.used[lines[i]] or 0) < t then break end; i = i % n + 1 end
	X.used[lines[i]] = t + 14
	return lines[i]
end
local function lineOf(o, t, set)
	if t - L.crowd.storyT < 5 then return pick(LINES.story, t) end
	local kind = o.kind
	if kind == "brave" and (o.n > 1 or not armed(o.e)) then kind = "beg" end
	return pick(LINES[kind][set], t)
end
local function play(o, line, t, wait) o.line, o.i, o.stepT, o.stage, o.act = line, 0, t + (wait or 0), "on", nil end
local function begin(o, t, line, wait)
	drop(X.busy, o)
	if #X.busy >= C.most then return false end
	X.busy[#X.busy + 1] = o
	o.tillT, o.nextT, o.left, o.cryT, o.scream, o.tripped, o.backT, o.alone = t + C.least + (C.longest - C.least) * math.random(), 0, math.random(2, 3), 0, nil, nil, 0, nil
	if line then play(o, line, t, wait) else o.stage, o.sinceT, o.upT = "wait", t, nil end
	apartFrom(o.e, t + 3)
	return true
end
local function spoken(e)
	for _, list in ipairs({ L.combo.set, Tk.woke }) do for _, w in ipairs(list) do if w.e == e then return true end end end
	return false
end
local function lies(e) return yes("PED::IS_PED_RAGDOLL", e) or yes("TASK::IS_PED_GETTING_UP", e) or yes("ENTITY::IS_ENTITY_IN_AIR", e) end
local function waits(o, t)
	if t - o.sinceT > 26 then return false end
	if spoken(o.e) or lies(o.e) then o.upT = nil; return true end
	o.upT = o.upT or t
	if t - o.upT < 0.2 or t - o.sinceT < 0.4 then return true end
	block(o, true)
	if o.how then
		o.tillT = t + C.least + (C.longest - C.least) * math.random()
		say("%s, let go (%s), for the %d. time: %.0f m off", o.kind, o.how, o.n, o.d)
		play(o, o.how ~= "feet" and o.kind ~= "brave" and o.kind ~= "beg" and math.random() < 0.5 and pick(LINES.up, t) or lineOf(o, t, o.n > 1 and "again" or "first"), t)
		o.how = nil
	elseif o.tripped and o.line then o.stage, o.stepT = "on", t
	else play(o, pick(LINES.up, t), t) end
	return true
end
local OTHER = { hands = "look", kneel = "look", duck = "look", flinch = "still", look = "still", gasp = "still" }
local function apart(o, act, t)
	for _, w in ipairs(OTHER[act] and X.busy or {}) do
		if w ~= o and w.act == act and w.p and t < w.stepT and len(minus(w.p, o.p)) < C.apart then return OTHER[act] end
	end
	return act
end
local function stepOn(o, t)
	for _ = 1, 4 do
		local s = o.line[o.i + 1]
		if not s then return false end
		local act, secs = s[1], about(s[2])
		if act == "cry" or act == "hoarse" then o.scream = act; o.cryT = math.min(o.cryT, t + 0.1)
		elseif act == "mute" then o.scream = nil
		elseif act == "curse" then o.scream, o.curse, o.cryT = "hoarse", true, t
		else
			if act == "trip" and (math.random() > C.trip or o.d > C.gone * 1.5 or len(velocity(o.e)) < 2) then act = nil end
			if act == "fight" and not armed(o.e) then act = "run" elseif act == "kneel" and KNEEL == 0 then act = "hands" end
			if act then
				act, o.i = apart(o, act, t), o.i + 1
				if o.scenario then o.scenario = nil; call("TASK::CLEAR_PED_TASKS", "h,b,b->", o.e, false, false) end
				block(o, act ~= "fight")
				o.act, o.stepT = act, t + secs
				ACT[act](o, secs)
				return true
			end
		end
		o.i = o.i + 1
	end
	return true
end
local function think(o, t)
	local e = o.e
	if not exists(e) or model(e) ~= o.model then forget(o); return true end
	if Hit.mine[e] then drop(X.busy, o); o.blocked, o.stage, o.line, o.calmT = nil, nil, nil, t + 2; return true end
	if yes("ENTITY::IS_ENTITY_DEAD", e) then block(o, false); forget(o); return true end
	if not Hit.street(e) then block(o, false); forget(o); return true end
	if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) == true then o.act = "run"; return false end
	local p = coords(e)
	if not p then return false end
	local d = len(minus(p, X.at))
	local nearer = o.d and d < o.d - 0.02
	o.p, o.d = p, d
	apartFrom(e, t + 3)
	if o.stage == "wait" then return waits(o, t) end
	if yes("PED::IS_PED_RAGDOLL", e) then o.stage, o.sinceT, o.upT, o.tripped = "wait", t, nil, nil; return true end
	voice(o, t)
	if o.proofT and t > o.proofT then
		o.proofT, X.gasps = nil, X.gasps + 1
		if call("PED::IS_PED_USING_SCENARIO_HASH", "h,u32->b", e, GASP) == true then X.gasped = X.gasped + 1 end
		if X.gasps <= 4 then log(string.format("check: dread, out of breath: the game took it %d times of %d", X.gasped, X.gasps)) end
	end
	if t > o.tillT then return false end
	local low = o.act == "duck" or o.act == "hands" or o.act == "kneel"
	if low and d > C.gone and not o.alone then o.alone = true; play(o, pick(LINES.leave, t), t, 0.6 + math.random()); return true end
	if low and o.act ~= "duck" and not (o.act == "hands" and o.up) and d < C.close and nearer and t > o.backT then
		o.backT = t + 4
		o.i = math.max(o.i - 1, 0)
		o.act, o.stepT = "away", t + about(1.2)
		ACT.away(o)
		return true
	end
	if t < o.stepT or stepOn(o, t) then return true end
	if d > C.gone and o.act == "run" then return false end
	play(o, lineOf(o, t, "again"), t)
	return true
end
local function behind(e, p)
	local h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", e) or 0
	local x, y = X.at[1] - p[1], X.at[2] - p[2]
	return (-math.sin(h) * x + math.cos(h) * y) / math.max(math.sqrt(x * x + y * y), 0.1) < -0.3
end
local function known(o, t)
	local e = o.e
	if not exists(e) or model(e) ~= o.model then forget(o); return end
	if o.inHand and Hit.mine[e] then o.handT = t elseif o.inHand and t - o.handT > 3 then o.inHand = nil end
	if o.stage or o.inHand or Hit.mine[e] or t < o.calmT or #X.busy >= C.most then return end
	local p = coords(e)
	local d = p and len(minus(p, X.at)) or 999
	if d > C.sees then return end
	local fast = len(velocity(me())) > C.swoop
	if d > C.back and not fast and behind(e, p) or ray({ p[1], p[2], p[3] + 0.6 }, { X.at[1], X.at[2], X.at[3] + 0.5 }, 1) then return end
	if not mine(e) or spoken(e) or lies(e) or call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", e, false, false, true) == true then o.calmT = t + 3; return end
	o.p, o.d = p, d
	if begin(o, t, fast and t - L.crowd.storyT > 5 and pick(LINES.swoop, t) or lineOf(o, t, "again"), 0.1 + 0.25 * math.random()) then
		block(o, true)
		say("%s knows the hero again, %.0f m off%s", o.kind, d, fast and ", shot past" or "")
	end
end

X.held = function(e)
	local o = X.who[e]
	if o and o.inHand then return end
	if o and model(e) ~= o.model then forget(o); o = nil end
	if not mine(e) then return end
	if not o then
		if #X.order >= C.known then for _, w in ipairs(X.order) do if not w.stage and not w.inHand then forget(w); break end end end
		o = { e = e, model = model(e), kind = kindOf(e), n = 0, calmT = 0, d = 0 }
		X.who[e], X.order[#X.order + 1] = o, o
	end
	drop(X.busy, o)
	o.handT = now()
	o.n, o.inHand, o.stage, o.line, o.act, o.scream, o.scenario, o.blocked = o.n + 1, true, nil, nil, nil, nil, nil, nil
end
X.free = function(e, how)
	local o = X.who[e]
	if not o then X.held(e); o = X.who[e] end
	if not o or o.stage == "wait" then return end
	o.inHand, o.how, o.blocked = nil, how or "fall", nil
	X.at = X.at or coords(me())
	if not begin(o, now()) then o.how = nil; o.calmT = now() + 1.5 end
end
X.has = function(e) local o = X.who[e]; return o ~= nil and (o.inHand or o.stage ~= nil) or false end
X.meek = function(e) local o = X.who[e]; return o ~= nil and o.n > 1 end
X.left = function() return #X.busy end
X.tick = function(t)
	if #X.order == 0 then return end
	X.at = coords(me()) or X.at
	if not X.at then return end
	if not L.on and t > (X.awayT or 0) then
		X.awayT = t + 0.3
		local why = L.rights.away()
		if why == "cutscene" or why == "faded out" or why == "the game leads" or why == "dead" then X.off(why); X.calmT = t + 3 end
	end
	if t < (X.calmT or 0) then return end
	local most = 4
	for i = #X.busy, 1, -1 do
		local o = X.busy[i]
		if o and t >= o.nextT and most > 0 then
			most, o.nextT = most - 1, t + 0.12 + 0.05 * math.random()
			local fine, on = pcall(think, o, t)
			if not fine then L.frame.fault("dread", on); on = false end
			if not on then over(o, t) end
		end
	end
	for _ = 1, math.min(3, #X.order) do
		X.lookI = X.lookI % math.max(#X.order, 1) + 1
		if X.order[X.lookI] then known(X.order[X.lookI], t) end
	end
end
X.off = function(why, soft)
	if soft or why == "the traces are gone" then return end
	for i = #X.busy, 1, -1 do local o = X.busy[i]; if o then pcall(over, o, now(), true) end end
	X.busy = {}
	for _, o in ipairs(X.order) do o.inHand, o.stage = nil, nil end
	if why == "another character" then X.who, X.order = {}, {} end
end
return X
end
