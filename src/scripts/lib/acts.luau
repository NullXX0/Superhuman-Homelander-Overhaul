-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local call, J, me = E.call, E.J, E.me
local X = { dead = {}, tried = {}, took = {} }

X.acts = {
	look = { t = 4 },
	flinch = { t = 1.1, ["else"] = "look" },
	duck = { t = 1.3 },
	hands = { t = 4, ["else"] = "duck" },
	turn = { t = 0.8, free = true },
	stand = { t = 1.2, free = true },
	run = { t = 8 },
	away = { t = 7, free = true },
	come = { t = 5, free = true },
	leave = { t = 0.5, free = true },
	film = { t = 9, scene = 0xF7356024, free = true, up = "filmup" },
	filmup = { t = 9, scene = 0x8DCC66AD, free = true, ["else"] = "film" },
	selfie = { t = 6, scene = 0x966B6182, free = true, ["else"] = "film" },
	phone = { t = 9, scene = 0x924F0761, free = true },
	cheer = { t = 5, scene = 0x739EC644, free = true },
	worry = { t = 7, scene = 0x151CCB19, free = true },
	arms = { t = 7, scene = 0x03F4C5C7, free = true },
	arms2 = { t = 7, scene = 0x240964F6, free = true, ["else"] = "arms" },
	breathe = { t = 5, scene = 0xCFC20DF1, free = true },
	ill = { t = 5, scene = 0xCEAEE720, free = true },
}
X.words = {
	shock = { "GENERIC_SHOCKED_HIGH" },
	fright = { "GENERIC_FRIGHTENED_HIGH" },
	cheer = { 0x8A9AE125 },
	curse = { 0xA2BF3AD2, 0x7544FF0B },
	hello = { 0x9123729A },
	thanks = { 0x697B520F },
}
X.kinds = {
	gaper = 40,
	coward = 20,
	filmer = 15,
	fan = 10,
	brave = 6,
	grump = 9,
}
X.events = {
	rise = { level = 0, r = 26, love = 0.1,
		gaper = { "look 4", "stand 1, look 5", "look 3, arms 7", "say shock, look 5" },
		coward = { "flinch, look 3, away", "flinch, say shock, look 4" },
		filmer = { "look 1.5, film 10", "stand 0.8, film 9, look 3" },
		fan = { "look 1.5, say cheer, cheer 6", "look 1, cheer 4, film 7" },
		brave = { "look 3, arms2 7" },
		grump = { "look 3, leave", "look 2, say curse, arms 5" } },
	hover = { level = 0, r = 22,
		gaper = { "look 5", "look 6", "look 3, arms 8", "stand 1.5, look 5, leave" },
		coward = { "look 2, away", "worry 5, away" },
		filmer = { "film 12", "look 1.5, film 10, phone 6" },
		fan = { "look 1, cheer 5, film 8", "come 3, selfie 7" },
		brave = { "come 4, arms2 6", "look 2, say hello, arms 6" },
		grump = { "arms 7, leave", "look 2, say curse, leave" } },
	pass = { level = 0, r = 20,
		gaper = { "look 3", "look 2, say shock, look 3" },
		coward = { "duck, away", "duck, breathe 4" },
		filmer = { "look 1, film 7" },
		fan = { "look 1, cheer 4" },
		brave = { "look 3" },
		grump = { "look 1.5, say curse, look 2" } },
	dash = { level = 0, r = 26, love = 0.1,
		gaper = { "flinch, look 4", "stand 0.8, say shock, look 5", "duck, look 4" },
		coward = { "duck, breathe 4", "flinch, away" },
		filmer = { "flinch, film 7", "look 1.5, film 8, phone 5" },
		fan = { "look 1, cheer 5", "say cheer, look 5" },
		brave = { "look 4", "look 2, arms2 6" },
		grump = { "duck, say curse, look 3", "look 2, leave" } },
	land = { level = 0, r = 20, love = 0.1,
		gaper = { "look 4", "stand 0.8, look 4", "look 2, arms 7" },
		coward = { "flinch, away", "look 2, away" },
		filmer = { "stand 0.8, film 9", "look 1, film 8, phone 5" },
		fan = { "stand 1, come 4, selfie 6, leave", "look 1, say cheer, cheer 5" },
		brave = { "look 1.5, say hello, arms2 6" },
		grump = { "look 2, leave" } },
	fight = { level = 2, r = 32, fear = 0.3,
		gaper = { "duck, run", "flinch, look 2, run", "say shock, look 2, run" },
		coward = { "say fright, run", "duck, run" },
		filmer = { "flinch, film 9, run", "duck, film 10" },
		fan = { "flinch, look 3, cheer 4" },
		brave = { "flinch, look 4, arms 5" },
		grump = { "duck, say curse, run" } },
	slam = { level = 1, r = 30, loud = true, fear = 0.4,
		gaper = { "flinch, look 4", "duck, look 5", "flinch, say shock, stand 1, look 4" },
		coward = { "duck, run", "say fright, run" },
		filmer = { "duck, look 1.5, film 10" },
		fan = { "flinch, stand 0.8, look 2, cheer 5" },
		brave = { "flinch, look 3, arms 7" },
		grump = { "flinch, look 2, say curse, arms2 5" } },
	lift = { level = 0, r = 22, love = 0.05,
		gaper = { "look 5", "stand 1.2, look 5", "say shock, look 5", "look 3, arms 7" },
		coward = { "flinch, away", "flinch, look 2, run" },
		filmer = { "look 1.5, film 11" },
		fan = { "look 2, say cheer, cheer 5", "look 1.5, film 9" },
		brave = { "look 3, arms2 8" },
		grump = { "look 3, say curse, away" } },
	owner = { level = 1, r = 14,
		gaper = { "stand 0.8, say shock, worry 9", "flinch, worry 8, phone 8", "hands 3, worry 7" } },
	person = { level = 2, r = 24, fear = 1,
		gaper = { "flinch, look 2.5, run", "say shock, stand 1, run", "hands 3, run" },
		coward = { "say fright, run", "duck, run" },
		filmer = { "flinch, look 1.5, film 6, run" },
		fan = { "flinch, look 4, away" },
		brave = { "look 1.5, say curse, arms 6", "hands 4, look 4" },
		grump = { "say curse, away", "flinch, phone 9" } },
	free = { level = 0, r = 18, love = 2,
		gaper = { "look 2, cheer 4", "look 4", "breathe 3, look 3" },
		coward = { "look 3, away" },
		filmer = { "film 8" },
		fan = { "say cheer, cheer 6" },
		brave = { "look 2, say thanks, arms2 5" },
		grump = { "arms 5, leave" } },
	save = { level = 0, r = 45, love = 3,
		gaper = { "look 2, cheer 5", "say shock, look 3, cheer 5", "look 4, cheer 4" },
		coward = { "look 4", "breathe 4, look 4" },
		filmer = { "film 12", "look 1, film 11, cheer 4" },
		fan = { "say cheer, cheer 8", "look 1, say cheer, cheer 6, film 6" },
		brave = { "look 2, cheer 5", "say hello, look 5" },
		grump = { "look 4, arms 5", "look 3, cheer 3" } },
	throw = { level = 1, r = 26, loud = true, fear = 0.3,
		gaper = { "duck, look 4", "flinch, look 4", "duck, say shock, look 3" },
		coward = { "duck, run", "say fright, run" },
		filmer = { "duck, film 9", "flinch, film 10" },
		fan = { "flinch, look 2, cheer 5" },
		brave = { "flinch, look 4" },
		grump = { "duck, say curse, away" } },
	burn = { level = 1, r = 22, fear = 0.3,
		gaper = { "duck, look 3", "flinch, look 4", "hands 3, away" },
		coward = { "say fright, run", "duck, run" },
		filmer = { "flinch, film 9" },
		fan = { "flinch, look 4" },
		brave = { "look 4" },
		grump = { "duck, say curse, away" } },
	glow = { level = 1, r = 18, fear = 0.1,
		gaper = { "flinch, look 4", "stand 1, look 4", "look 2, away" },
		coward = { "flinch, run", "duck, away" },
		filmer = { "look 1, film 9" },
		fan = { "look 1.5, say cheer, look 4" },
		brave = { "look 3, arms2 5" },
		grump = { "look 1.5, away" } },
	burst = { level = 1, r = 24, loud = true, fear = 0.2,
		gaper = { "duck, look 4", "flinch, look 4" },
		coward = { "duck 2, run" },
		filmer = { "duck, film 8" },
		fan = { "duck, look 1.5, cheer 5" },
		brave = { "flinch, look 4" },
		grump = { "duck, say curse, away" } },
	kill = { level = 2, r = 32, fear = 3,
		gaper = { "say fright, run", "duck 1.6, run", "hands 3, run", "flinch, run" },
		coward = { "say fright, run", "duck 2.5, run" },
		filmer = { "flinch, run", "duck 2, phone 8, run" },
		fan = { "stand 1, run" },
		brave = { "hands 4, run", "duck 2, run" },
		grump = { "say fright, run", "run" } },
	clap = { level = 1, r = 30, loud = true, fear = 0.2,
		gaper = { "duck 1.6, look 4", "flinch, look 4", "duck 1.4, ill 4, look 2" },
		coward = { "duck 2, run" },
		filmer = { "duck 1.4, film 8" },
		fan = { "duck, look 2, cheer 4" },
		brave = { "flinch, arms 6" },
		grump = { "duck 1.4, say curse, look 3" } },
	met = { level = 0, r = 12,
		gaper = { "look 3", "look 2, arms 6", "look 4, leave" },
		coward = { "look 1.5, away" },
		filmer = { "film 7, leave", "selfie 6, leave" },
		fan = { "say hello, come 5, selfie 5, leave", "say cheer, cheer 4", "come 4, film 5, leave" },
		brave = { "look 1.5, say hello, look 2" },
		grump = { "look 2, say curse, leave" } },
	shy = { level = 1, r = 12,
		gaper = { "look 1.5, away", "stand 0.8, away", "flinch, away" },
		coward = { "say fright, run", "hands 2.5, run", "flinch, run" },
		filmer = { "look 1, away, film 6", "phone 7, away" },
		fan = { "look 3, away" },
		brave = { "arms 7", "look 2, say curse, arms2 6" },
		grump = { "say curse, away" } },
	spot = { level = 0, r = 15,
		gaper = { "turn, arms 9", "turn, stand 4", "turn, arms2 8, phone 6" },
		filmer = { "turn, film 9" },
		coward = { "turn, worry 6, leave" } },
}

local MOVES = {
	look = function(e, s) call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", e, me(), 0, 0, 0, J("default_shocked"), s, 0, 4) end,
	flinch = function(e) call("TASK::TASK_EVASIVE_ANIM", "h,h,i32->", e, me(), 0x2081) end,
	duck = function(e, s) call("TASK::TASK_COWER", "h,i32,h,i32->", e, math.floor(1000 * s), me(), 0) end,
	hands = function(e, s)
		if math.random() < 0.5 then call("TASK::TASK_COWER", "h,i32,h,i32->", e, math.floor(1000 * math.max(s, 1.6)), me(), 0)
		else call("TASK::TASK_REACT", "h,h,v3,u32,f32,f32,i32->", e, me(), 0, 0, 0, J("default_shocked"), s, 0, 4) end
	end,
	turn = function(e, s, at) call("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", e, at[1], at[2], at[3], math.floor(1000 * s)) end,
	stand = function(e, s) call("TASK::TASK_STAND_STILL", "h,i32->", e, math.floor(1000 * s)) end,
	run = function(e) call("TASK::TASK_FLEE_PED", "h,h,i32,u64->", e, me(), 0, 0) end,
	leave = function(e) call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", e, 10, 10) end,
	come = function(e, s, _, o)
		call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,v3,f32,i32,f32,b,b,b,b,b->", e, me(), o.side * 2.1, 0.5, 0, 1.6, math.floor(1000 * s), 0.75, true, false, false, false, false)
	end,
	away = function(e, _, at, o)
		local x, y = o.p[1] - at[1], o.p[2] - at[2]
		local l = math.max(math.sqrt(x * x + y * y), 0.1)
		call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", e, o.p[1] + 16 * x / l, o.p[2] + 16 * y / l, o.p[3], 1, E.NOBODY, false, 0, -1)
	end,
}
X.name = function(act, high)
	local a = X.acts[act]
	if high and a.up then act = a.up end
	for _ = 1, 3 do
		if not X.dead[act] then break end
		act = X.acts[act]["else"] or "look"
	end
	return act
end
X.play = function(e, act, s, at, o)
	local a = X.acts[act]
	if a.scene then
		call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", e, a.scene, math.floor(1000 * s), true, 0, -1, false)
		return true
	end
	MOVES[act](e, s, at, o)
	return false
end
X.proof = function(e, act)
	local yes = call("PED::IS_PED_USING_SCENARIO_HASH", "h,u32->b", e, X.acts[act].scene) == true
	X.tried[act], X.took[act] = (X.tried[act] or 0) + 1, (X.took[act] or 0) + (yes and 1 or 0)
	if X.tried[act] <= 3 or X.tried[act] % 20 == 0 then E.log(string.format("check: crowd, %s: the game took it %d times of %d", act, X.took[act], X.tried[act])) end
	if X.tried[act] == 4 and X.took[act] == 0 then X.dead[act] = true; E.log("check: crowd, " .. act .. " is never taken: from now on " .. (X.acts[act]["else"] or "look")) end
end

X.read = function(line)
	local out = {}
	for part in string.gmatch(line, "[^,]+") do
		local a, b = string.match(part, "^%s*(%w+)%s*(%S*)")
		if a == "say" then out[#out + 1] = { "say", b } else out[#out + 1] = { a, tonumber(b) or X.acts[a].t } end
	end
	return out
end
for _, ev in pairs(X.events) do
	for kind in pairs(X.kinds) do
		for i, line in ipairs(ev[kind] or {}) do ev[kind][i] = X.read(line) end
	end
end
return X
end
