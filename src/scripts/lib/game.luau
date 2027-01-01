-- Superhuman 1.0.0. Copyright (c) 2026 the author of Superhuman. No reuploads, resale or use in other mods without permission: LICENSE.txt

return function(E)
local calls, call, len, minus, log, now, unit, along, dot = E.calls, E.call, E.len, E.minus, E.log, E.now, E.unit, E.along, E.dot
local CARRIER_MODEL, CFG, clamp, J = E.CARRIER_MODEL, E.CFG, E.clamp, E.J

local NOBODY = string.rep("\0", 16)
local ped_ = nil
local function me() return ped_ end
local function meet(ped) ped_ = ped end
local there, turn = {}, -1
local function exists(e)
	if e == nil or e == NOBODY then return false end
	if turn ~= calls.turn then turn = calls.turn; table.clear(there) end
	if there[e] then return true end
	if call("ENTITY::DOES_ENTITY_EXIST", "h->b", e) ~= true then return false end
	there[e] = true
	return true
end
local function coords(e)
	local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
	if not x then return nil end
	return { x, y, z }
end
local function velocity(e)
	local x, y, z = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, -1)
	return { x or 0, y or 0, z or 0 }
end
local function setVelocity(e, v) call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e, v[1], v[2], v[3]) end
local function setCoords(e, p) call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, p[1], p[2], p[3], false, false, true, -1.0) end
local Move = { warp = false, off = 0 }
Move.to = function(e, p, fast)
	fast = fast or Move.e ~= e or not Move.last or len(minus(p, Move.last)) > 6
	if not Move.warp and Move.last and Move.e == e then
		local c = coords(e)
		Move.off = c and len(minus(c, Move.last)) > 0.4 and Move.off + 1 or 0
		if Move.off >= 3 then Move.warp = true; log("check: the soft step is not taken, back to jumps") end
	end
	Move.e, Move.last = e, p
	call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, p[1], p[2], p[3], false, false, Move.warp or fast, -1.0)
end
local function setRotation(e, x, y, z) call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", e, x, y, z, 2, false) end
local function push(e, v)
	call("ENTITY::APPLY_FORCE_TO_ENTITY", "h,i32,v3,v3,i32,b,b,b,b,b->", e, 1, v[1], v[2], v[3], 0, 0, 0, 0, false, true, true, false, true)
end
local limp = buffer.create(0x80)
local weak = {}
local function knock(e, n)
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, true)
	if n % 3 < 2 then
		buffer.fill(limp, 0, 0)
		buffer.writeu32(limp, 0, n % 3 == 0 and 0x4349E22B or 0xE7A8CDF1)
		buffer.writei32(limp, 4, 2500)
		buffer.writei32(limp, 8, 5000)
		if n % 3 == 1 then buffer.writeu32(limp, 12, 0xAEF795DB) end
		call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", e, limp)
	elseif not weak[e] then
		weak[e] = { hp = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", e), t = now() }
		call("TASK::TASK_KNOCKED_OUT", "h,i32,b->", e, 0, false)
	end
end
local function heal()
	for e, w in pairs(weak) do
		if now() > w.t then
			if w.hp and w.hp > 0 and exists(e) and call("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true then
				call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", e, w.hp, NOBODY, false, false)
			end
			weak[e] = nil
		end
	end
end
local function isPed(e) return call("ENTITY::IS_ENTITY_A_PED", "h->b", e) == true end
local function isCar(e) return call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) == true end
local function delete(e)
	there[e] = nil
	local b = buffer.create(16)
	buffer.writestring(b, 0, e, 16)
	call("ENTITY::DELETE_ENTITY", "buf->", b)
end
local Guard = { flags = 0x3EFFF, t = 0 }
-- Build 1.0.2.1 uses different bit positions for proofs and ragdoll causes.
local PROOFS, IMPACTS = 0x05, 0x21 -- bullet + explosion
local NO_BULLET_REACTION, BULLET_CHANCE = 38, 7
local BLAST_FLAGS = {16,59} -- DontReactFromExplosions, DisableExplosionReactions
-- GET/SET_ENTITY_CAN_BE_DAMAGED are a matched pair in the 1.0.2.1 profile.
-- The other god-mode setter has no corresponding getter in this profile.
local function groundDamage(g,brace)
 if not brace and not g.blocked then return end
 local damageable=call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",g.e)
 if brace and damageable==true then
  g.blocked=true
  call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED","h,b->",g.e,false)
 elseif not brace and g.blocked then
  if damageable~=true then call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED","h,b->",g.e,true) end
  g.blocked=nil
 end
end
-- Keep hit motion separate from damage proofs. PCF 210 limits damage
-- animations to the upper body. Combat float 69 controls stumbling on fire.
local UPPER_ONLY, STUMBLE = 210,69
-- Ground-only experiment. Flag IDs and task observations from iDannyMZ,
-- Superman-GTA6 8813add, No knockback. Flag 59 and attribute 38 are
-- already covered by updateReactions. Never cancel the player's tasks.
local FIRM={[26]=true,[200]=false,[242]=true,[476]=true,[484]=true,
 [689]=true,[690]=true,[722]=true,[805]=true,[867]=true}
local function firm(g,active,t)
 local baseline=active and E.Pad and E.Pad.vk and E.Pad.vk(0x23)==true or false
 if g.baseline~=baseline then
  g.baseline,g.impact,g.lastPose=baseline,nil,nil
 end
 if not active or baseline then
  if g.previous then
   for id,old in pairs(g.previous) do
    if call("PED::GET_PED_CONFIG_FLAG","h,i32->b",g.e,id)==FIRM[id] then
     call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",g.e,id,old)
    end
   end
   g.previous,g.refresh=nil,nil
  end
  return
 end
 if g.refresh and t<g.refresh then return end
 g.refresh=t+.5
 g.previous=g.previous or {}
 local applied=0
 for id,wanted in pairs(FIRM) do
  local current=call("PED::GET_PED_CONFIG_FLAG","h,i32->b",g.e,id)
  if type(current)=="boolean" and current~=wanted then
   g.previous[id]=current
   call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",g.e,id,wanted)
   current=call("PED::GET_PED_CONFIG_FLAG","h,i32->b",g.e,id)
  end
  if current==wanted then applied+=1 end
 end
 if g.applied~=applied and (Guard.match~=applied or t>=(Guard.matchAfter or 0)) then
  log(string.format("impact10: firm %d/10 flags confirmed",applied))
  Guard.match,Guard.matchAfter=applied,t+8
 end
 g.applied=applied
end
local function bodyResponse(g,active,t)
 firm(g,active,t)
 local e=g.e
 if not active then
  if g.requested then call("PED::_SET_BLOCK_PED_REACTIONS","h,b->",e,false) end
  if g.upper then call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",e,UPPER_ONLY,false) end
  if g.stumble and call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,STUMBLE)==0 then
   call("PED::SET_COMBAT_FLOAT","h,i32,f32->",e,STUMBLE,g.stumble)
  end
  g.upper,g.requested,g.stumble,g.nextBody=nil,nil,nil,nil
  return
 end
 -- This native is a per-ped request. The profile has no readback for it.
 -- Do not suppress global events, cancel tasks or reposition the player.
 call("PED::_SET_BLOCK_PED_REACTIONS","h,b->",e,true)
 g.requested=true
 if g.nextBody and t<g.nextBody then return end
 g.nextBody=t+.20
 local p=call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,STUMBLE)
 -- The player returned -1 on every sample in hl.9. Explicitly override
 -- that value as well, then put it back exactly on exit if we still own 0.
 if type(p)=="number" and (p==-1 or (p>0 and p<math.huge)) then
  g.stumble=p
  call("PED::SET_COMBAT_FLOAT","h,i32,f32->",e,STUMBLE,0)
 end
 if call("PED::GET_PED_CONFIG_FLAG","h,i32->b",e,UPPER_ONLY)==false then
  g.upper=true
  call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",e,UPPER_ONLY,true)
 end
 local readback=call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,STUMBLE)
 if readback~=g.stumbleRead or t>=(Guard.bodyNote or 0) then
  g.stumbleRead=readback
  Guard.bodyNote=t+8
  log(string.format("impact10: reaction block requested, upperOnly %s, stumble %s (prior %s)",
   tostring((call("PED::GET_PED_CONFIG_FLAG","h,i32->b",e,UPPER_ONLY))),
   tostring(readback),tostring(g.stumble or p)))
 end
end

-- Compare displacement of the player with movement of each shoulder relative
-- to the pelvis. Nearby impacts, camera turns and ordinary steps can coincide.
local function sampleBody(g,t)
 -- Sample before the brace/pose checks: a blast can briefly lift the ped.
 -- 5 = EXP_TAG_CAR. The vehicle may be outside the old 8m detection radius.
 local car=false
 local wasBraced=g.braced

 local a=g.impact
 -- Check for short explosions even during an active bullet sample.
 local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",g.e,true)
 if type(z)~="number" then return end
 car=call("FIRE::IS_EXPLOSION_IN_SPHERE","i32,v3,f32->b",5,x,y,z,24)==true
 if car and not g.carSeen then
  local close=call("FIRE::IS_EXPLOSION_IN_SPHERE","i32,v3,f32->b",5,x,y,z,8)
  log(string.format("impact12: car blast detected, within 8m %s, braced %s",tostring(close),tostring(wasBraced)))
 end
 g.carSeen=car
 if not g.braced and not car and not (a and a.blast) then g.lastPose,g.impact=nil,nil;return end
 local prev=g.lastPose
 local count=call("MISC::_GET_NUMBER_OF_BULLETS_IMPACTED_ENTITY","h,b,b->i32",g.e,false,false)
 local blast,bullet,hit=false,false,false
 if prev and t>=prev.t and t-prev.t<=.17 and (not a or not a.blast) then
  blast=car or call("FIRE::IS_EXPLOSION_IN_SPHERE","i32,v3,f32->b",-1,x,y,z,24)==true
  if a and blast then
   a.blast=true
   a.kind=a.kind..(car and " + car blast" or " + near blast")
   a.stop=t+.52
  end
 end
 if a and g.poseAfter and t<g.poseAfter then return end
 if not a and prev and t>=prev.t and t-prev.t<=.17 then
  hit=type(count)=="number" and type(prev.count)=="number" and count>prev.count
  bullet=hit or call("MISC::HAS_BULLET_IMPACTED_IN_AREA","v3,f32,b,b->b",x,y,z,1.5,false,false)==true
  if not blast and not bullet and t-prev.t<.075 then return end
 end
 g.poseAfter=t+.025
 local b=E.L and E.L.bone
 local h=b and b("SKEL_Pelvis")
 local left=h and b("SKEL_L_UpperArm")
 local right=h and b("SKEL_R_UpperArm")
 local function relative(v)
  if v then return {v[1]-h[1],v[2]-h[2],v[3]-h[3]} end
 end
 local pose={x=x,y=y,t=t,count=count,l=relative(left),r=relative(right)}
 g.lastPose=pose
 if not prev or t-prev.t>.17 or t<prev.t then g.impact=nil;return end
 if not a then
  if not blast and not bullet then return end
  a={start=prev,blast=blast,kind=car and "car blast" or blast and "near blast" or hit and "bullet count" or "near bullet",
    stop=t+.52,root=0,l=-1,r=-1,walk=false}
  g.impact=a
 end
 if a.task139~=true then a.task139=call("TASK::GET_IS_TASK_ACTIVE","h,i32->b",g.e,139) end
 if a.task288~=true then a.task288=call("TASK::GET_IS_TASK_ACTIVE","h,i32->b",g.e,288) end
 local p=a.start
 local dx,dy=x-p.x,y-p.y
 a.root=math.max(a.root,math.sqrt(dx*dx+dy*dy))
 local function peak(old,u,v)
  if not u or not v then return old end
  return math.max(old,math.sqrt((u[1]-v[1])^2+(u[2]-v[2])^2+(u[3]-v[3])^2))
 end
 a.l=peak(a.l,p.l,pose.l)
 a.r=peak(a.r,p.r,pose.r)
 if E.BTN and E.BTN.move then
  local mx,my=E.BTN.move()
  a.walk=a.walk or (mx or 0)^2+(my or 0)^2>.12^2
 end
 if t>=a.stop then
  local function cm(v) return v<0 and "NA" or string.format("%.1f",v*100) end
  log(string.format("impact12: %s, movement input %s, peak XY %s cm, shoulder L/R %s/%s cm, stumble %s, test %s, tasks 139/288 %s/%s",
   a.kind,tostring(a.walk),cm(a.root),cm(a.l),cm(a.r),tostring(g.stumbleRead),g.baseline and "baseline" or "firm",tostring(a.task139),tostring(a.task288)))
  g.impact=nil
 end
end
local function releaseGround()
 local g=Guard.foot
 Guard.foot,Guard.footPed=nil,nil
 if not g or not exists(g.e) then return end
 local e=g.e
 bodyResponse(g,false)
 groundDamage(g,false)
 if g.proofs~=0 then
  local bits=call("ENTITY::GET_ENTITY_PROOFS","h->u32",e)
  if type(bits)=="number" and bit32.btest(bits,g.proofs) then
   call("ENTITY::SET_ENTITY_PROOFS","h,u32,b->",e,bit32.band(bits,bit32.bnot(g.proofs)),false)
  end
 end
 if g.attr then call("PED::SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",e,NO_BULLET_REACTION,false) end
 if g.chance and call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,BULLET_CHANCE)==0 then
  call("PED::SET_COMBAT_FLOAT","h,i32,f32->",e,BULLET_CHANCE,g.chance)
 end
 for id in pairs(g.flags) do call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",e,id,false) end
 call("PED::CLEAR_RAGDOLL_BLOCKING_FLAGS","h,u32->",e,IMPACTS)
 if g.braced then call("PED::SET_PED_CAN_RAGDOLL","h,b->",e,true) end
end
local function updateReactions(g,t)
 local e=g.e
 if call("PED::_GET_PED_COMBAT_ATTRIBUTE","h,i32->b",e,NO_BULLET_REACTION)==false then
  g.attr=true
  call("PED::SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",e,NO_BULLET_REACTION,true)
 end
 local chance=call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,BULLET_CHANCE)
 if type(chance)=="number" and chance~=0 and chance==chance then
  g.chance=chance
  call("PED::SET_COMBAT_FLOAT","h,i32,f32->",e,BULLET_CHANCE,0)
 end
 for _,id in ipairs(BLAST_FLAGS) do
  if call("PED::GET_PED_CONFIG_FLAG","h,i32->b",e,id)==false then
   g.flags[id]=true
   call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",e,id,true)
  end
 end
 if not g.noted and t>=(Guard.noteAfter or 0) then
  g.noted,Guard.noteAfter=true,t+5
  log(string.format("impact10: canDamage %s, reaction chance %s, explosion flags %s/%s, braced %s, proofs %s",
   tostring((call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",e))),
   tostring((call("PED::GET_COMBAT_FLOAT","h,i32->f32",e,BULLET_CHANCE))),
   tostring((call("PED::GET_PED_CONFIG_FLAG","h,i32->b",e,16))),
   tostring((call("PED::GET_PED_CONFIG_FLAG","h,i32->b",e,59))),tostring(g.braced),
   tostring((call("ENTITY::GET_ENTITY_PROOFS","h->u32",e)))))
 end
end
-- The flight shield would releaseGround() before EXPLODE_VEHICLE,
-- then again on the delayed shockwave. Retain protection when already active.
Guard.keepFootForBlast=function(source)
 local g=Guard.foot
 if not g or not g.braced or g.e~=me() or Guard.me or Guard.ours then return false end
 local can=call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",g.e)
 local bits=call("ENTITY::GET_ENTITY_PROOFS","h->u32",g.e)
 if can~=false or type(bits)~="number" or not bit32.btest(bits,4) then return false end
 local t=now()
 if not g[source] or t>=g[source] then
  g[source]=t+.65
  log("impact12: kept foot protection for "..source)
 end
 return true
end
Guard.ground=function(walking)
 local e=me()
 local active=walking and e and not Guard.me and not Guard.ours
 if active and (call("ENTITY::IS_ENTITY_DEAD","h->b",e)==true or
  call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")==true or call("CAMERA::IS_SCREEN_FADED_OUT","->b")==true) then active=false end
 if Guard.foot and (not active or Guard.foot.e~=e) then releaseGround() end
 if not active then return end
 local g=Guard.foot
 if not g then
  g={e=e,proofs=0,flags={},braced=false}
  Guard.foot,Guard.footPed=g,e
 end
 -- Match the flight lock while standing or walking.
 local brace=call("ENTITY::IS_ENTITY_IN_AIR","h->b",e)~=true and call("PED::IS_PED_JUMPING","h->b",e)~=true
  and call("PED::IS_PED_FALLING","h->b",e)~=true and call("PED::IS_PED_CLIMBING","h->b",e)~=true
  and call("PED::IS_PED_SWIMMING","h->b",e)~=true
 groundDamage(g,brace)
 local bits=call("ENTITY::GET_ENTITY_PROOFS","h->u32",e)
 if type(bits)=="number" and bit32.band(bits,PROOFS)~=PROOFS then
  g.proofs=bit32.bor(g.proofs,bit32.band(PROOFS,bit32.bnot(bits)))
  call("ENTITY::SET_ENTITY_PROOFS","h,u32,b->",e,bit32.bor(bits,PROOFS),false)
 end
 if brace or g.braced then call("PED::SET_PED_CAN_RAGDOLL","h,b->",e,not brace) end
 g.braced=brace
 call("PED::SET_RAGDOLL_BLOCKING_FLAGS","h,i32->",e,IMPACTS)
 local t=now()
 bodyResponse(g,brace,t)
 if not g.check or t>=g.check then
  g.check=t+.25
  updateReactions(g,t)
 end
 sampleBody(g,t)
end
Guard.hold = function()
 if Guard.footPed then releaseGround() end
	if not me() or not exists(me()) then return end
	if call("PED::IS_PED_RAGDOLL", "h->b", me()) == true then
		if not Guard.flies then
			call("PED::SET_PED_CAN_RAGDOLL", "h,b->", me(), true)
			call("PED::CLEAR_RAGDOLL_BLOCKING_FLAGS", "h,u32->", me(), Guard.flags)
		end
		return true
	end
	if Guard.me ~= me() then
		Guard.me, Guard.was = me(), call("ENTITY::GET_ENTITY_PROOFS", "h->u32", me()) or 0
		if Guard.was == 0xFFFF then Guard.was = 0 end
	end
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", me(), false)
	call("PED::SET_PED_CAN_RAGDOLL_FROM_PLAYER_IMPACT", "h,b->", me(), false)
	call("PED::SET_RAGDOLL_BLOCKING_FLAGS", "h,i32->", me(), Guard.flags)
	call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", me(), 0xFFFF, false)
	return false
end
Guard.free = function()
	local e = Guard.me
	Guard.me = nil
	if not e or not exists(e) then return end
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", e, true)
	call("PED::SET_PED_CAN_RAGDOLL_FROM_PLAYER_IMPACT", "h,b->", e, true)
	call("PED::CLEAR_RAGDOLL_BLOCKING_FLAGS", "h,u32->", e, Guard.flags)
	call("ENTITY::SET_ENTITY_PROOFS", "h,u32,b->", e, Guard.was or 0, false)
end
local function invincible(on)
 if on and Guard.footPed then releaseGround() end
	local id = call("PLAYER::PLAYER_ID", "->i32") or 0
	if on or Guard.ours then call("PLAYER::SET_PLAYER_INVINCIBLE", "i32,b->", id, on) end
	Guard.ours = on
	if on then Guard.hold() else Guard.free() end
end
local SOLID = 1 + 2 + 16
local rHit, rPos, rNor, rEnt = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local loads = {}
local function cast(a, b, flags, skip, how)
	local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
		a[1], a[2], a[3], b[1], b[2], b[3], flags, skip or me(), how or 4)
	if not id then return nil end
	buffer.fill(rHit, 0, 0)
	buffer.fill(rEnt, 0, 0)
	call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, rHit, rPos, rNor, rEnt, 0)
	if buffer.readu8(rHit, 0) == 0 then return nil end
	local p = { buffer.readf32(rPos, 0), buffer.readf32(rPos, 4), buffer.readf32(rPos, 8) }
	local n = { buffer.readf32(rNor, 0), buffer.readf32(rNor, 4), buffer.readf32(rNor, 8) }
	local e = buffer.readstring(rEnt, 0, 16)
	if e == NOBODY then e = nil end
	return p, n, len(minus(p, a)), e
end
local function loaded(e)
	for _ = 1, 3 do
		if not e or e == NOBODY then return false end
		if loads[e] then return true end
		if call("ENTITY::IS_ENTITY_ATTACHED", "h->b", e) ~= true then return false end
		e = call("ENTITY::GET_ENTITY_ATTACHED_TO", "h->h", e)
	end
	return false
end
local function ray(a, b, flags, skip, how)
	local p, n, far, e = cast(a, b, flags, skip, how)
	if not e or next(loads) == nil or flags < 0 or bit32.band(flags, 12) ~= 0 or not loaded(e) then return p, n, far, e end
	local from, but, dir = a, skip, unit(minus(b, a))
	for _ = 1, 5 do
		if but then
			from = along(p, dir, 0.05)
			if dot(minus(b, from), dir) <= 0 then return nil end
		else but = e end
		p, n, far, e = cast(from, b, flags, but, how)
		if not p then return nil end
		if not loaded(e) then return p, n, len(minus(p, a)), e end
	end
	if bit32.band(flags, 1) == 0 then return nil end
	return cast(a, b, 1, skip, how)
end

E.cast = cast

local dimA, dimB = buffer.create(32), buffer.create(32)
local sizes = {}
local function modelRadius(e)
	local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
	if not model then return nil end
	local m = sizes[model]
	if m then
		buffer.copy(dimA, 0, m, 0, 32)
		buffer.copy(dimB, 0, m, 32, 32)
		return buffer.readf32(m, 64)
	end
	buffer.fill(dimA, 0, 0)
	buffer.fill(dimB, 0, 0)
	call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, dimA, dimB)
	local d = {}
	for i = 0, 2 do d[i + 1] = buffer.readf32(dimB, i * 4) - buffer.readf32(dimA, i * 4) end
	local r = len(d) / 2
	if r > 0.02 and r < 60 then
		m = buffer.create(68)
		buffer.copy(m, 0, dimA, 0, 32)
		buffer.copy(m, 32, dimB, 0, 32)
		buffer.writef32(m, 64, r)
		sizes[model] = m
		return r
	end
	return nil
end

local made = {}
local function newSlot(models, first, lo, hi) return { models = models, k = first, lo = lo, hi = hi, tries = 0, phase = "idle", t = -9 } end
local function slotNext(s, wait)
	s.k = s.k % #s.models + 1
	s.tries = s.tries + 1
	s.phase = s.tries > #s.models * 2 and "none" or "idle"
	s.t = now() + wait
	if s.phase == "none" then log("no luck with " .. s.models[1] .. " and the like, trying again in 20 s") end
end
local asked = 0
local function findMade(at, key)
	for _, mission in ipairs({ true, false }) do
		local e = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", at[1], at[2], at[3], 1, key, 0, mission)
		if exists(e) and not made[e] then return e end
	end
	return nil
end
local function slotTick(s, at)
	local t = now()
	if s.phase == "ready" then
		if not exists(s.e) then s.e = nil; s.used = false; s.phase = "idle"; s.t = t end
	elseif s.phase == "none" then
		if t > s.t + 20 then s.phase, s.tries = "idle", 0 end
	elseif s.phase == "idle" then
		if t < s.t then return end
		s.key = string.sub(s.models[s.k], 1, 2) == "0x" and s.models[s.k] or vise.mm3_64(s.models[s.k])
		if call("STREAMING::IS_MODEL_VALID", "u64->b", s.key) == false then
			log(s.models[s.k] .. " is not in this game")
			slotNext(s, 0)
			return
		end
		if call("STREAMING::HAS_MODEL_LOADED", "u64->b", s.key) ~= true then
			call("STREAMING::REQUEST_MODEL", "u64->", s.key)
			s.t = t + 0.1
			return
		end
		asked = asked + 1
		s.at = { at[1] + (asked % 5 - 2) * 2.5, at[2] + (math.floor(asked / 5) % 5 - 2) * 2.5, at[3] - 8 }
		if call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", s.key, s.at[1], s.at[2], s.at[3], false) == 1 then
			s.phase, s.t = "wait", t
		else
			s.t = t + 0.25
		end
	elseif s.phase == "wait" then
		local e = findMade(s.at, s.key)
		if e or t - s.t > 5 then
			if e then
				call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
				call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", e, false)
				call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", e, false, false, false)
				call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, true)
				local r = modelRadius(e)
				if s.lo and not (r and r >= s.lo and r <= s.hi) then
					log(s.models[s.k] .. " does not fit, radius " .. tostring(r))
					delete(e)
					slotNext(s, 0)
					return
				end
				s.e, s.r = e, r
				made[e] = true
				s.phase = "ready"
				s.tries = 0
				log(s.models[s.k] .. " is ready, radius " .. tostring(r))
			else
				log(s.models[s.k] .. " did not come")
				slotNext(s, 1)
			end
		end
	end
end
local function show(s, on) call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", s.e, on) end
local carrier = newSlot({ CARRIER_MODEL }, 1)
local bits = {}
for i = 1, 16 do bits[i] = newSlot(CFG.bit_models, (i - 1) % #CFG.bit_models + 1, 0.03, 0.42) end
local slabs = {}
for i = 1, 18 do slabs[i] = newSlot(CFG.chunk_models, i % 3 + 1, 0.05, 0.42) end

local Near = { kinds = { 2, 1, 3, 0 }, told = 0, tried = {}, clouds = 0 }
Near.ease, Near.live, Near.owe, Near.drawn, Near.cut, Near.born = 1, 0, 0, 0, 0, 0
Near.sees = function(at, f, t)
	local was = Near.eye
	if was and t > was.t then
		local gone, dt = dot(minus(at, was.p), f), t - was.t
		Near.quick = dt < 0.2 and gone / dt > 25
	end
	if not was or t > was.t then Near.eye = { p = at, f = f, t = t } end
end
Near.lets = function(p, size)
	local eye = Near.eye
	if not eye or now() - eye.t > 0.1 then return true end
	local a = dot(minus(p, eye.p), eye.f)
	if a < -(size + (Near.quick and 1 or 12)) or a > 80 and size / a < 0.005 then Near.cut = Near.cut + 1; return false end
	return true
end
Near.spare = function()
	if Near.ease >= 1 then return true end
	if Near.live > 700 * Near.ease then Near.cut = Near.cut + 1; return false end
	Near.owe = Near.owe + Near.ease
	if Near.owe < 1 then Near.cut = Near.cut + 1; return false end
	Near.owe = Near.owe - 1
	return true
end
Near.pace = function(t)
	local d = Near.paceT and t - Near.paceT
	Near.paceT = t
	if not d or d <= 0 or d > 0.25 then return end
	Near.long = Near.long and Near.long + 0.15 * (d - Near.long) or d
	Near.usual = Near.usual and Near.usual + 0.002 * (d - Near.usual) or d
	local want = clamp(1 - 0.6 * (Near.long - clamp(1.2 * Near.usual, 0.02, 0.03)) / 0.013, 0.4, 1)
	Near.ease = Near.ease + clamp(want - Near.ease, -6 * d, d)
	if want == 1 and Near.ease > 0.98 then Near.ease = 1 end
	Near.live = Near.live * math.exp(-d / 1.5) + Near.born
	Near.drawn, Near.born = Near.drawn + Near.born, 0
end
Near.list = function(p, r, kind)
	local out = {}
	local set = call("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if type(set) ~= "number" then return out end
	call("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", p[1], p[2], p[3], r, set, kind)
	local n = call("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set)
	for i = 0, math.min(type(n) == "number" and n or 0, 256) - 1 do
		local item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
		local e = type(item) == "number" and call(kind == 2 and "MISC::_GET_VEHICLE_FROM_INDEXED_ITEM" or "MISC::_GET_ENTITY_FROM_ITEM", "i32->h", item) or nil
		if e and e ~= NOBODY and not made[e] then out[#out + 1] = e end
	end
	call("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
	if Near.told < 12 then Near.told = Near.told + 1; log("around: list " .. kind .. " within " .. math.floor(r) .. " m has " .. tostring(n) .. ", " .. #out .. " of them real") end
	return out
end

local Cam = { w = 0, fast = 0 }
local packT = -1
local function dust(p, size, shade, alpha)
	if not Near.lets(p, size) then return end
	local pack = J("ent_core")
	if packT ~= calls.turn then
		if call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", pack) ~= true then
			call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", pack)
			return
		end
		packT = calls.turn
	end
	Near.clouds, Near.born = Near.clouds + 1, Near.born + 1
	call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", pack)
	local s = shade or 0.6
	call("GRAPHICS::SET_PARTICLE_FX_NON_LOOPED_COLOUR", "f32,f32,f32->", s * 0.97, s, math.min(1, s * 1.04))
	call("GRAPHICS::SET_PARTICLE_FX_NON_LOOPED_ALPHA", "f32->", alpha or 0.8)
	call("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32",
		J("ent_col_dust_gen"), p[1], p[2], p[3], 0, 0, 0, size * CFG.dust_size, false, false, false, true, 0)
end
local function shake(k)
	if Cam.id then Cam.jolt = math.max(Cam.jolt or 0, CFG.shake * k); return end
	if CFG.shake * k > 0.01 then call("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", vise.joaat("JOLT_SHAKE"), CFG.shake * k) end
end
local function rumble(seconds, k)
	if k > 0.2 then Cam.felt = now() + seconds elseif now() < (Cam.felt or 0) then return end
	local power = math.floor(clamp(255 * k * CFG.rumble, 0, 255))
	if power > 0 then call("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, math.floor(seconds * 1000), power) end
end

E.NOBODY, E.me, E.meet, E.exists, E.coords, E.velocity, E.setVelocity = NOBODY, me, meet, exists, coords, velocity, setVelocity
E.setCoords, E.Move, E.setRotation, E.push, E.limp, E.knock, E.heal, E.isPed = setCoords, Move, setRotation, push, limp, knock, heal, isPed
E.isCar, E.delete, E.Guard, E.invincible, E.SOLID, E.loads, E.ray, E.dimA, E.dimB = isCar, delete, Guard, invincible, SOLID, loads, ray, dimA, dimB
E.modelRadius, E.made, E.newSlot, E.slotTick, E.show, E.carrier, E.bits, E.slabs = modelRadius, made, newSlot, slotTick, show, carrier, bits, slabs
E.Near, E.Cam, E.dust, E.shake, E.rumble = Near, Cam, dust, shake, rumble
end
