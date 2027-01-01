-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local CFG, log, call, BTN, clamp, len, minus, L, Hit, now, dust = E.CFG, E.log, E.call, E.BTN, E.clamp, E.len, E.minus, E.L, E.Hit, E.now, E.dust
local coords, sound, shake, rumble, exists, me, J, unit, Tk, Fx = E.coords, E.sound, E.shake, E.rumble, E.exists, E.me, E.J, E.unit, E.Tk, E.Fx
local loopStart, loopStop, Anim = E.loopStart, E.loopStop, E.Anim

local C = CFG.crush
-- The native manager provides the pieces. No duplicate bodies from the clone pool.
CFG.piece.on=false
local X = { k = 0, on = false, said = 0 }
local BLOOD = { { 0.45, "BigHitByVehicle" }, { 0.7, "SCR_Torture" }, { 1, "Explosion_Large" } }

local function say(...) X.said = X.said + 1; if X.said <= 60 then log("check: crush, " .. string.format(...)) end end
local function yes(n, e) return call(n, "h->b", e) == true end
local function bent(e) return call("VEHICLE::_GET_VEHICLE_PERMANENT_DEFORMATION", "h->f32", e) or -1 end
X.asks = function() return BTN.rs.down and BTN.rs.what == "crush" end

local waiting={}
pcall(function()
	vise.events.on("storylab.crush5.accepted",function(key)
		local o=waiting[key]
		if o then o.accepted=true end
	end)
end)
-- Keep the normal carry solver in control throughout the squeeze.
X.freeImpact=function() return false end
local function eligible(m)
	return m.kind=="car" and not m.gone and m.phase=="hold" and not m.deaf and not m.rail
		and not m.wild and not m.glued and Hit.mine[m.e] and exists(m.e)
		and not yes("FIRE::IS_ENTITY_ON_FIRE",m.e) and not Hit.saint(m.e)
end
local function metal(m,o,t)
	if o.dead or not eligible(m) then return end
	local e=m.e
	if type(e)~="string" or #e~=16 then return end
	local stage=math.min(24,math.floor(o.k*24))
	if stage<=o.dents then return end
	o.dents=stage
	Hit.spare(e,2)
	if Hit.saved[e] then Hit.saved[e].crushed=true end
	if not o.key then o.key=string.gsub(e,".",function(c) return string.format("%02x",string.byte(c)) end) end
	local ok=pcall(function() vise.events.emit("storylab.metal",o.key..string.format("%02x",stage)) end)
	if not ok and not o.warned then o.warned=true;log("metal10: event unavailable") end
	-- Leave the panels attached so the original body can fold.
	if stage>=4+o.part*4 and o.part<6 then
		o.part+=1
		Hit.glass(e,({6,7,0,1,2,3})[o.part])
		if o.part>2 then call("VEHICLE::SET_VEHICLE_TYRE_BURST","h,i32,b,f32->",e,({0,1,4,5})[o.part-2],true,1000) end
		sound("crunch",.85,m.p,e)
		shake(.11)
		rumble(.12,.45)
	end
	if stage==24 then
		o.dead=true
		if ok and L.powerLine then L.powerLine("crush",e) end
		local orig=Hit.saved[e]
		if orig then Hit.wears(e,math.min(orig.body,.18)) end
		local before=o.bent
		log(string.format("metal10: full hold, native deformation %.5f -> %.5f",before,bent(e)))
		Fx.after(.65,function()
			if exists(e) then log(string.format("metal10: settled native deformation %.5f -> %.5f",before,bent(e))) end
		end)
	end
end

local function lives(o, dt)
	o.live = o.live + dt
	if o.live >= C.live then return 0.7 end
	if o.live < C.only then return 0.1 * o.live / C.only end
	return 0.1 + 0.6 * (o.live - C.only) / math.max(C.live - C.only, 0.1)
end
local function spared()
	for e, o in pairs(X.left) do
		if o.live and o.k > 0 and o.k < 0.7 then
			if exists(e) then say("a person let go alive after %.1f s", o.live) end
			o.k, o.live, o.cried, o.blood = 0, 0, nil, nil
		end
	end
end
local function joint(e, n) local x, y, z = call("PED::GET_PED_BONE_COORDS", "h,u32,v3->v3", e, E.boneTag(n), 0, 0, 0); return x and { x, y, z } end
local function bone(e,n)
	local b=call("PED::GET_PED_BONE_INDEX","h,i32->i32",e,E.boneTag(n))
	if not b or b<1 or b>=1024 then return nil end
	return b
end
local function head(m,o,c)
	local e=m.e
	if o.head or not CFG.sever.on then return false end
	local p=bone(e,"SKEL_Head") and joint(e,"SKEL_Head")
	if p and (len(minus(p,c))>4 or len(minus(p,L.p))<1.2) then p=nil end
	o.head=true
	-- Fixed-position hanging disables collisions. Restore them for the hit as on release.
	if m.hung then
		Tk.unhang(m)
		m.asked,m.lent,m.tries,m.kick=nil,nil,0,now()
		call("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",e,true,true,false)
	end
	if m.human and type(e)=="string" and #e==16 and Hit.street(e) then
		local hex=string.gsub(e,".",function(c) return string.format("%02x",string.byte(c)) end)
		o.hex=hex
		waiting[hex]=o
		o.sent=pcall(function() vise.events.emit("storylab.crush5",hex) end)
	end
	if p then L.impact.burst(p,unit(minus(p,L.p),{0,0,1})) end
	return p~=nil
end
local function flesh(m, o, t)
	local e, c = m.e, coords(m.e)
	if not c then return end
	if not o.cried and o.k > 0.05 then o.cried = true; if not m.dead and m.human then Tk.cry(e, "GENERIC_FRIGHTENED_HIGH") end end
	if o.k < 1 and t > (o.nextT or 0) then
		o.nextT = t + 0.3 - 0.2 * o.k
		o.s = -(o.s or 1)
		local a, k = 2 * math.pi * math.random(), 1.5 + 3 * o.k
		for _, z in ipairs({ 0.45, -0.45 }) do
			local q = k * (z > 0 and 1 or -1)
			call("ENTITY::APPLY_FORCE_TO_ENTITY", "h,i32,v3,v3,i32,b,b,b,b,b->", e, 1, math.cos(a) * q, math.sin(a) * q, 0, 0, 0, z, 0, false, true, true, false, true)
		end
		if o.k > 0.3 then sound("body", 0.3 + 0.4 * o.k, c); rumble(0.06, 0.2 + 0.4 * o.k) end
	end
	for i = (o.blood or 0) + 1, #BLOOD do
		if o.k < BLOOD[i][1] then break end
		o.blood = i
		call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", e, J(BLOOD[i][2]), 0, 1)
		sound("crunch", 0.5 + 0.2 * i, c)
		if i == 2 and Hit.street(e) then
			local wasDead=yes("ENTITY::IS_ENTITY_DEAD",e)
			local hit=head(m,o,c)
			-- Give the script-thread request time to run before the stock fallback.
			Fx.after(o.sent and .14 or .02,function()
				if o.hex and waiting[o.hex]==o then waiting[o.hex]=nil end
				if not exists(e) or e==me() or not Hit.street(e) then return end
				local down=yes("ENTITY::IS_ENTITY_DEAD",e)
				local fallback=hit and not o.accepted and not down and m.human
				if fallback then call("PED::EXPLODE_PED_HEAD","h,u32->",e,0xF6F083A9) end
				log(string.format("crush6: requested %s, accepted %s, dead before fallback %s, direct head %s",tostring(o.sent==true),tostring(o.accepted==true),tostring(down),tostring(fallback)))
				Fx.after(.06,function()
					if not exists(e) or e==me() or not Hit.street(e) then return end
					if not yes("ENTITY::IS_ENTITY_DEAD",e) then call("PED::APPLY_DAMAGE_TO_PED","h,i32,i32,h,b,u32->",e,1000,0,me(),false,J("WEAPON_UNARMED")) end
					if not wasDead then L.crowd.event("kill",c,nil,e) end
					if not m.hung and exists(e) then m.dead=yes("ENTITY::IS_ENTITY_DEAD",e) end
				end)
			end)
		elseif i == 3 then
			say("full crush, human %s, dead %s", tostring(m.human), tostring(yes("ENTITY::IS_ENTITY_DEAD",e)))
			Fx.after(1.2, function() if exists(e) then call("GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED", "h->", e) end end)
		end
	end
end
local function thing(m, o)
	if o.k < 0.6 or o.broken then return end
	o.broken, m.broke = true, true
	call("OBJECT::BREAK_ALL_OBJECT_FRAGMENT_BONES", "h->", m.e)
	sound("rubble", 0.6, m.p)
end

X.tick = function(g, dt)
	local t = now()
	if g ~= X.g then X.off(); X.g, X.left = g, {} end
	local may = C.time > 0 and (L.on or L.footCast) and BTN.grab.down and not g.windT and not g.go and not g.haul and not L.seize.o and not L.deep.on and Tk.there()
	local full = may and X.asks()
	if BTN.rs.hit and BTN.rs.what == "crush" then if may or (L.on or L.footCast) and not Tk.there() then rumble(0.08, 0.3) else BTN.no() end end
	X.fullT = full and (X.fullT or t) or nil
	local on = X.fullT ~= nil and t - X.fullT > C.wait
	if on ~= X.on then
		X.on, X.t0 = on, t
		if on then
			sound("strain", 0.7, L.p)
			say("begins with %d in the grip, the right stick", #g.list)
		else spared(); X.open = X.k; if X.k > 0.3 and not g.go and not g.windT then sound("letgo", 0.5, L.p) end end
	end
	if on then X.k = math.min(X.k + dt / (X.slow and math.max(C.time, C.live) or C.time), 1) else X.k = math.max(X.k - dt / 0.45, 0) end
	if on then
		X.hum = X.hum or loopStart("charge", 0.7)
		local busy = X.k < 1
		for _, o in pairs(X.left) do busy = busy or not o.story and o.k < 1 end
		X.force = (X.force or 0) + ((busy and 0.15 + 0.75 * X.k or 0.12) - (X.force or 0)) * E.ease(5, dt)
		if X.hum then X.hum.level = X.force end
		if busy and t > (X.buzzT or 0) then X.buzzT = t + 0.1; rumble(0.12, 0.08 + 0.35 * X.k) end
		X.slow = nil
		for _, m in ipairs(g.list) do
			if exists(m.e) and not m.gone and m.phase == "hold" then
				local o = X.left[m.e]
				if not o then
					local pop, story = call("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->u32", m.e) or 0, nil
					if m.kind == "ped" then story = not Hit.street(m.e) else story = pop == 7 or pop >= 8 and not Hit.lone(m.e) or m.kind == "car" and Hit.saint(m.e) end
					o = { k = 0, dents = 0, fires = 0, part = 0, story = story, bent = m.kind == "car" and bent(m.e) or 0, live = m.kind == "ped" and m.human and not m.dead and 0 or nil }
					X.left[m.e] = o
				end
				if not o.story and m.e ~= me() then
					if o.live and not m.dead and o.k < 0.7 then
						o.k, X.slow = lives(o, dt), true
					else o.k = math.min(o.k + dt / C.time * (m.kind == "ped" and 1.35 or 1 / (1 + 0.6 * (m.heavy or 0))), 1) end
					if m.kind == "car" then metal(m, o, t) elseif m.kind == "ped" then flesh(m, o, t) else thing(m, o) end
				end
			end
		end
	elseif X.hum then loopStop(X.hum); X.hum = nil end
end
X.tight = function() return 1 - 0.18 * X.k end
X.shivers = function(m)
	local o = X.on and X.left[m.e]
	if m.kind=="car" or not o or o.story or o.k >= 1 then return nil end
	local t, a = now(), 45 * X.k
	return { a * math.sin(t * 61 + (m.seed or 0)), a * math.sin(t * 53 + 2 * (m.seed or 0)), a * math.sin(t * 71) }
end
local function clip(shut, held, opens)
	if X.on then
		if X.k >= 0.99 then return held, 0.12, nil end
		return shut, 0.16, clamp(X.k, 0, 0.95)
	end
	if opens and X.k > 0.02 and X.open and X.open > 0.08 then return opens, 0.08, clamp(1 - X.open, 0, 0.9) end
end
X.pose = function()
	if not Anim.of("fcrush").ready then return nil end
	local id, blend, phase = clip("fcrush", "fcrushl", "funcrush")
	return id and string.sub(id, 2), blend, phase
end
X.hero = function()
	if not Anim.of("hcrush").ready then return nil end
	return clip("hcrush", "hcrushl")
end
X.off = function()
	if X.hum then loopStop(X.hum); X.hum = nil end
	X.k, X.on, X.fullT, X.open, X.g, X.force = 0, false, nil, nil, nil, 0
end
X.C = C
L.crush = X
log("metal10: vehicle squeeze loaded, NPC bridge v6")
end
