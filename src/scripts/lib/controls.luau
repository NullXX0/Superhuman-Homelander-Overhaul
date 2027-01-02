-- Mod-local controls. No writes to game bindings, launchers or save games.
local rows = {
    {"laser", "Heat vision", "Q", "RB", 3},
    {"upper", "Uppercut", "R", "B", 1},
    {"jab", "Punch on foot", "F", "", 1},
    {"neck", "Neck grab on foot", "G", "", 1},
    {"lift", "Telekinetic lift", "RMB", "LT", 3},
    {"fire", "Throw / thunderclap", "LMB", "RT", 3},
    {"aux", "Crush / bullet shield", "C", "RS", 3},
    {"run", "Speed run", "L CTRL", "LS", 1},
    {"flight", "Toggle flight", "K", "", 3},
    {"rise", "Jump / climb", "SPACE", "A", 3},
    {"low", "Descend / land", "L CTRL", "B", 2},
    {"fast", "Shift up", "L SHIFT", "LS", 2},
    {"hit", "Aerial punch", "F", "X", 2},
    {"hold", "Aerial grab / carry", "G", "LB", 2},
    {"slam", "Slam / board", "Z", "Y", 2},
    {"view", "Camera mode", "F7", "", 3},
    {"forward", "Move forward", "W", false, 3},
    {"back", "Brake / reverse", "S", false, 3},
    {"left", "Move left", "A", false, 3},
    {"right", "Move right", "D", false, 3},
}
local keys = {
    ["LMB"] = 1,
    ["RMB"] = 2,
    ["MMB"] = 4,
    ["MOUSE 4"] = 5,
    ["MOUSE 5"] = 6,
    ["BACKSPACE"] = 8,
    ["ENTER"] = 13,
    ["CAPS"] = 20,
    ["SPACE"] = 32,
    ["PG UP"] = 33,
    ["PG DN"] = 34,
    ["HOME"] = 36,
    ["LEFT"] = 37,
    ["UP"] = 38,
    ["RIGHT"] = 39,
    ["DOWN"] = 40,
    ["DEL"] = 46,
    ["NUM *"] = 106,
    ["NUM +"] = 107,
    ["NUM -"] = 109,
    ["NUM ."] = 110,
    ["NUM /"] = 111,
    ["L SHIFT"] = 160,
    ["R SHIFT"] = 161,
    ["L CTRL"] = 162,
    ["R CTRL"] = 163,
    ["L ALT"] = 164,
    ["R ALT"] = 165,
    [";"] = 186,
    ["="] = 187,
    [","] = 188,
    ["-"] = 189,
    ["."] = 190,
    ["/"] = 191,
    ["~"] = 192,
    ["["] = 219,
    ["\\"] = 220,
    ["]"] = 221,
    ["'"] = 222,
    ["0"] = 48,
    ["1"] = 49,
    ["2"] = 50,
    ["3"] = 51,
    ["4"] = 52,
    ["5"] = 53,
    ["6"] = 54,
    ["7"] = 55,
    ["8"] = 56,
    ["9"] = 57,
    ["A"] = 65,
    ["B"] = 66,
    ["C"] = 67,
    ["D"] = 68,
    ["E"] = 69,
    ["F"] = 70,
    ["G"] = 71,
    ["H"] = 72,
    ["I"] = 73,
    ["J"] = 74,
    ["K"] = 75,
    ["L"] = 76,
    ["M"] = 77,
    ["N"] = 78,
    ["O"] = 79,
    ["P"] = 80,
    ["Q"] = 81,
    ["R"] = 82,
    ["S"] = 83,
    ["T"] = 84,
    ["U"] = 85,
    ["V"] = 86,
    ["W"] = 87,
    ["X"] = 88,
    ["Y"] = 89,
    ["Z"] = 90,
    ["NUM 0"] = 96,
    ["NUM 1"] = 97,
    ["NUM 2"] = 98,
    ["NUM 3"] = 99,
    ["NUM 4"] = 100,
    ["NUM 5"] = 101,
    ["NUM 6"] = 102,
    ["NUM 7"] = 103,
    ["NUM 8"] = 104,
    ["NUM 9"] = 105,
    ["F1"] = 112,
    ["F2"] = 113,
    ["F3"] = 114,
    ["F4"] = 115,
    ["F6"] = 117,
    ["F7"] = 118,
    ["F8"] = 119,
    ["F9"] = 120,
    ["F10"] = 121,
    ["F11"] = 122,
    ["F12"] = 123,
}
local labels = {
    ["DPAD_UP"] = "D-UP",
    ["DPAD_DOWN"] = "D-DOWN",
    ["DPAD_LEFT"] = "D-LEFT",
    ["DPAD_RIGHT"] = "D-RIGHT",
    ["LS"] = "L3",
    ["RS"] = "R3",
}
local coords = {
    ["solid"] = {4, 4, 8, 8},
    ["SUPERHUMAN"] = {22, 4, 402, 48},
    ["HOMELANDER     /     CONTROLS"] = {430, 4, 430, 31},
    ["POWER"] = {866, 4, 105, 28},
    ["KEYBOARD + MOUSE"] = {977, 4, 282, 28},
    ["GAMEPAD"] = {1265, 4, 143, 28},
    ["OFF"] = {1414, 4, 57, 28},
    ["+"] = {1477, 4, 27, 22},
    ["LEFT STICK"] = {1510, 4, 147, 28},
    ["Reset all bindings"] = {1663, 4, 231, 35},
    ["Press one or two buttons together, then release."] = {4, 58, 620, 35},
    ["Waiting for release"] = {630, 58, 249, 35},
    ["Press Enter or A again to restore all defaults."] = {885, 58, 573, 35},
    ["Arrows / D-pad   Move      Enter / A   Change      Del / X   Clear"] = {4, 99, 806, 35},
    ["F5 / B   Close      Home / Y   Reset all"] = {816, 99, 475, 32},
    ["Esc / F5   Cancel      Hold buttons together for a combo"] = {1297, 99, 712, 35},
    ["Saved"] = {4, 140, 84, 29},
    ["Save failed. Previous controls kept."] = {94, 140, 450, 35},
    ["Already assigned to"] = {550, 140, 259, 35},
    ["Choose up to two buttons."] = {815, 140, 347, 35},
    ["Release all buttons first."] = {1168, 140, 311, 29},
    ["Choose the other device column."] = {1485, 140, 425, 29},
    ["Control settings"] = {4, 181, 209, 35},
    ["1 / 3"] = {219, 181, 63, 31},
    ["2 / 3"] = {288, 181, 68, 31},
    ["3 / 3"] = {362, 181, 68, 31},
    ["Use F5 when standing on foot with powers idle."] = {436, 181, 613, 35},
    ["Esc / F5 or B   Cancel"] = {1055, 181, 273, 32},
    ["No changes"] = {1334, 181, 158, 35},
    ["Select a binding to change it."] = {1498, 181, 378, 35},
    ["LMB"] = {1882, 181, 65, 28},
    ["RMB"] = {1953, 181, 68, 28},
    ["MMB"] = {4, 222, 77, 28},
    ["MOUSE 4"] = {87, 222, 129, 28},
    ["MOUSE 5"] = {222, 222, 129, 28},
    ["BACKSPACE"] = {357, 222, 160, 28},
    ["ENTER"] = {523, 222, 92, 28},
    ["CAPS"] = {621, 222, 75, 28},
    ["SPACE"] = {702, 222, 90, 28},
    ["PG UP"] = {798, 222, 88, 28},
    ["PG DN"] = {892, 222, 93, 28},
    ["HOME"] = {991, 222, 91, 28},
    ["LEFT"] = {1088, 222, 66, 28},
    ["UP"] = {1160, 222, 44, 28},
    ["RIGHT"] = {1210, 222, 89, 28},
    ["DOWN"] = {1305, 222, 97, 28},
    ["DEL"] = {1408, 222, 57, 28},
    ["NUM *"] = {1471, 222, 95, 28},
    ["NUM +"] = {1572, 222, 102, 28},
    ["NUM -"] = {1680, 222, 94, 28},
    ["NUM ."] = {1780, 222, 90, 28},
    ["NUM /"] = {1876, 222, 95, 31},
    ["L SHIFT"] = {4, 259, 103, 28},
    ["R SHIFT"] = {113, 259, 106, 28},
    ["L CTRL"] = {225, 259, 93, 28},
    ["R CTRL"] = {324, 259, 96, 28},
    ["L ALT"] = {426, 259, 78, 28},
    ["R ALT"] = {510, 259, 81, 28},
    [";"] = {597, 259, 15, 26},
    ["="] = {618, 259, 27, 20},
    [","] = {651, 259, 15, 15},
    ["-"] = {672, 259, 19, 17},
    ["."] = {697, 259, 15, 12},
    ["/"] = {718, 259, 21, 31},
    ["~"] = {745, 259, 27, 18},
    ["["] = {778, 259, 17, 32},
    ["\\"] = {801, 259, 21, 31},
    ["]"] = {828, 259, 17, 32},
    ["'"] = {851, 259, 15, 28},
    ["0"] = {872, 259, 24, 28},
    ["1"] = {902, 259, 19, 28},
    ["2"] = {927, 259, 24, 28},
    ["3"] = {957, 259, 24, 28},
    ["4"] = {987, 259, 24, 28},
    ["5"] = {1017, 259, 24, 28},
    ["6"] = {1047, 259, 24, 28},
    ["7"] = {1077, 259, 23, 28},
    ["8"] = {1106, 259, 24, 28},
    ["9"] = {1136, 259, 24, 28},
    ["A"] = {1166, 259, 27, 28},
    ["B"] = {1199, 259, 25, 28},
    ["C"] = {1230, 259, 25, 28},
    ["D"] = {1261, 259, 28, 28},
    ["E"] = {1295, 259, 23, 28},
    ["F"] = {1324, 259, 22, 28},
    ["G"] = {1352, 259, 28, 28},
    ["H"] = {1386, 259, 29, 28},
    ["I"] = {1421, 259, 16, 28},
    ["J"] = {1443, 259, 19, 28},
    ["K"] = {1468, 259, 26, 28},
    ["L"] = {1500, 259, 22, 28},
    ["M"] = {1528, 259, 34, 28},
    ["N"] = {1568, 259, 29, 28},
    ["O"] = {1603, 259, 29, 28},
    ["P"] = {1638, 259, 24, 28},
    ["Q"] = {1668, 259, 30, 31},
    ["R"] = {1704, 259, 26, 28},
    ["S"] = {1736, 259, 23, 28},
    ["T"] = {1765, 259, 23, 28},
    ["U"] = {1794, 259, 28, 28},
    ["V"] = {1828, 259, 26, 28},
    ["W"] = {1860, 259, 35, 28},
    ["X"] = {1901, 259, 26, 28},
    ["Y"] = {1933, 259, 25, 28},
    ["Z"] = {1964, 259, 24, 28},
    ["NUM 0"] = {4, 297, 99, 28},
    ["NUM 1"] = {109, 297, 94, 28},
    ["NUM 2"] = {209, 297, 99, 28},
    ["NUM 3"] = {314, 297, 99, 28},
    ["NUM 4"] = {419, 297, 99, 28},
    ["NUM 5"] = {524, 297, 99, 28},
    ["NUM 6"] = {629, 297, 99, 28},
    ["NUM 7"] = {734, 297, 98, 28},
    ["NUM 8"] = {838, 297, 99, 28},
    ["NUM 9"] = {943, 297, 99, 28},
    ["F1"] = {1048, 297, 33, 28},
    ["F2"] = {1087, 297, 38, 28},
    ["F3"] = {1131, 297, 38, 28},
    ["F4"] = {1175, 297, 38, 28},
    ["F6"] = {1219, 297, 38, 28},
    ["F7"] = {1263, 297, 37, 28},
    ["F8"] = {1306, 297, 38, 28},
    ["F9"] = {1350, 297, 38, 28},
    ["F10"] = {1394, 297, 49, 28},
    ["F11"] = {1449, 297, 44, 28},
    ["F12"] = {1499, 297, 49, 28},
    ["LT"] = {1554, 297, 37, 28},
    ["RT"] = {1597, 297, 40, 28},
    ["LB"] = {1643, 297, 39, 28},
    ["RB"] = {1688, 297, 42, 28},
    ["L3"] = {1736, 297, 38, 28},
    ["R3"] = {1780, 297, 41, 28},
    ["D-UP"] = {1827, 297, 75, 28},
    ["D-DOWN"] = {1908, 297, 128, 28},
    ["D-LEFT"] = {4, 331, 97, 28},
    ["D-RIGHT"] = {107, 331, 120, 28},
    ["Heat vision"] = {233, 331, 150, 29},
    ["Uppercut"] = {389, 331, 126, 34},
    ["Punch on foot"] = {521, 331, 188, 29},
    ["Neck grab on foot"] = {715, 331, 242, 35},
    ["Telekinetic lift"] = {963, 331, 185, 29},
    ["Throw / thunderclap"] = {1154, 331, 267, 35},
    ["Crush / bullet shield"] = {1427, 331, 261, 32},
    ["Speed run"] = {1694, 331, 137, 35},
    ["Toggle flight"] = {1837, 331, 171, 35},
    ["Jump / climb"] = {4, 372, 174, 35},
    ["Descend / land"] = {184, 372, 199, 32},
    ["Shift up"] = {389, 372, 107, 35},
    ["Aerial punch"] = {502, 372, 167, 35},
    ["Aerial grab / carry"] = {675, 372, 239, 35},
    ["Slam / board"] = {920, 372, 174, 32},
    ["Camera mode"] = {1100, 372, 187, 29},
    ["Move forward"] = {1293, 372, 188, 29},
    ["Brake / reverse"] = {1487, 372, 199, 32},
    ["Move left"] = {1692, 372, 130, 29},
    ["Move right"] = {1828, 372, 148, 35},
}
local pads = {"A","B","X","Y","LT","RT","LB","RB","LS","RS","DPAD_UP","DPAD_DOWN","DPAD_LEFT","DPAD_RIGHT"}

return function()
local M, input = {}, vise.input
local store = "homelander_controls_v1"
local defaults, ids, legal, assigned = {}, {}, {{},{}}, {}
local kb, gp = input.is_key_down, input.pad_is_down
for name in pairs(keys) do legal[1][name]=true end
for _,name in ipairs(pads) do legal[2][name]=true end
local function slot(id,col) return id..col end
for i,row in ipairs(rows) do
    ids[row[1]]=i
    for c=1,2 do defaults[slot(row[1],c)]=row[c+2] end
end
local function pieces(value)
    if not value or value=="" then return nil end
    return string.match(value,"^([^|]+)|?(.*)$")
end
local function conflict(map,i,c,value)
    if not value or value=="" then return end
    for j,r in ipairs(rows) do
        if j~=i and bit32.band(rows[i][5],r[5])~=0 and map[slot(r[1],c)]==value then return j end
    end
end
local function decode(saved)
    local map=table.clone(defaults)
    if type(saved)~="table" then return map end
    for _,row in ipairs(rows) do
        for c=1,2 do
            local k=slot(row[1],c)
            local s=saved[k]
            if map[k]~=false and type(s)=="string" and #s<24 then
                local a,b=pieces(s)
                if s=="" or a and legal[c][a] and (b=="" and s==a or legal[c][b] and a<b) then map[k]=s end
            end
        end
    end
    for i,row in ipairs(rows) do
        for c=1,2 do if conflict(map,i,c,map[slot(row[1],c)]) then return table.clone(defaults) end end
    end
    return map
end
local ok,saved=pcall(function()return vise.storage.get(store)end)
local map=decode(ok and saved)
local open,muted,waiting,index,col=false,false,false,1,1
local releaseDeadline=0
local keysDown,buttonsDown,raw,previous={},{},{},{}
local capture,confirm,combo,notice,other,untilT,menuWas
local air,run,flightWas,flightEdge=false,false,false,false
local combos,blocked={},{}
local function rebuild()
    table.clear(assigned);table.clear(combos);table.clear(blocked)
    for _,r in ipairs(rows) do
        for c=1,2 do
            local k=slot(r[1],c)
            local a,b=pieces(map[k])
            if a then
                local bind={a,b,c,r[5],k}
                assigned[k]=bind
                if b~="" then table.insert(combos,bind) end
            end
        end
    end
end
rebuild()
local function physical(name,c)
    local cache=c==1 and keysDown or buttonsDown
    if cache[name]==nil then
        if c==1 then cache[name]=kb(keys[name])==true else cache[name]=gp(name)==true end
    end
    return cache[name]
end
local function held(id,c)
    if muted then return false end
    local b=assigned[slot(id,c)]
    if not b or not physical(b[1],c) then return false end
    if b[2]~="" then return physical(b[2],c) end
    return not blocked[c..b[1]]
end
function M.down(id,c)
    if c then return held(id,c) end
    return held(id,1) or held(id,2)
end
local keyMap={Q="laser",C="aux",F="hit",G="hold",Z="slam",SPACE="rise",W="forward",S="back",A="left",D="right",R="upper"}
local padMap={RB="laser",RS="aux",X="hit",LB="hold",Y="slam",A="rise",B="low",LS="fast",LT="lift",RT="fire"}
local vkMap={[1]="fire",[2]="lift",[0xA0]="fast",[0xA2]="low",[0x76]="view"}
function M.read(kind,n,default)
    if muted then return false end
    if kind=="game" then
        if map.rise1~=defaults.rise1 or map.rise2~=defaults.rise2 then return false end
        return default(n)
    end
    local id
    if kind=="key" then id=keyMap[n] elseif kind=="pad" then id=padMap[n] else id=vkMap[n] end
    if run and id=="fast" then id="run" end
    if id then return held(id,kind=="pad" and 2 or 1) end
    return default(n)
end
function M.tap(n,default)
    if muted then return false end
    if n=="K" then return flightEdge end
    return default(n)
end
local function message(msg,j)
    notice,other,untilT=msg,j,vise.time.clock()+2.6
end
local function save(nextMap)
    local delta={schema=1}
    for k,s in pairs(nextMap) do if s~=defaults[k] then delta[k]=s end end
    local good,result=pcall(function()return vise.storage.set(store,delta)end)
    if not good or result~=true then message("Save failed. Previous controls kept.");return end
    map=nextMap;rebuild();message("Saved")
    vise.log("control: controls15: saved bindings")
end
local function assign(value)
    local r=rows[index]
    if not r[col+2] then return end
    local k=slot(r[1],col)
    if map[k]==value then message("No changes");return end
    local j=conflict(map,index,col,value)
    if j then message("Already assigned to",j);return end
    local nextMap=table.clone(map);nextMap[k]=value;save(nextMap)
end

-- Native sprite sheet. Works independently of the optional overlay plugin.
local texture,hash
local name="cpw_controls15"
local function ensure()
    if texture then return true end
    local key,why=vise.gameui.picture_load("@/assets/controls.png",name)
    if type(key)~="string" then vise.log("control: controls15: texture unavailable "..tostring(why));return false end
    texture,hash=key,vise.joaat(name)
    return true
end
local white={245,246,248}
local mutedInk={164,180,201}
local gold={245,195,106}
local red={183,34,53}
local function sprite(word,x,y,w,h,rgb,alpha)
    local a=coords[word]
    vise.native.call("0x9F47B86CD5A28148","u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->",
        texture,hash,(x+w/2)/1920,(y+h/2)/1080,w/1920,h/1080,0,rgb[1],rgb[2],rgb[3],alpha or 255,
        a[1]/2048,a[2]/1024,(a[1]+a[3])/2048,(a[2]+a[4])/1024)
end
local function rect(x,y,w,h,c,a) sprite("solid",x,y,w,h,c,a) end
local function text(s,x,y,scale,color,center)
    local a=coords[s];local w,h=a[3]*scale,a[4]*scale
    sprite(s,center and x-w/2 or x,y-h/2,w,h,color)
end
local function binding(value,x,y,selected)
    local ink=selected and white or value=="" and mutedInk or white
    local a,b=pieces(value)
    if not a then text(value==false and "LEFT STICK" or "OFF",x,y,.62,mutedInk,true);return end
    a,b=labels[a] or a,labels[b] or b
    if b=="" then text(a,x,y,.76,ink,true);return end
    local scale=math.min(.70,208/(coords[a][3]+coords[b][3]+36))
    local offset=x+(coords[a][3]-coords[b][3])*scale/2
    text(a,offset-(coords[a][3]+34)*scale/2,y,scale,ink,true)
    text("+",offset,y,scale,gold,true)
    text(b,offset+(coords[b][3]+34)*scale/2,y,scale,ink,true)
end
local function draw()
    local page=math.ceil(index/7)
    rect(490,148,940,784,{10,16,27},248)
    rect(490,148,940,6,red)
    rect(522,182,5,68,gold)
    text("SUPERHUMAN",543,204,.94,white)
    text("HOMELANDER     /     CONTROLS",545,245,.60,gold)
    text(page.." / 3",1356,219,.82,mutedInk,true)
    text("POWER",532,301,.60,mutedInk)
    text("KEYBOARD + MOUSE",1013,301,.62,col==1 and gold or mutedInk,true)
    text("GAMEPAD",1272,301,.62,col==2 and gold or mutedInk,true)
    for n=1,7 do
        local i=(page-1)*7+n
        local y=355+60*(n-1)
        local r=rows[i]
        if r then
            local active=i==index
            rect(514,y-28,892,56,active and {41,53,73} or {21,30,45})
            if active then rect(514,y-28,4,56,gold) end
            text(r[2],532,y,.80,active and white or mutedInk)
            for c=1,2 do
                local x=c==1 and 1013 or 1272
                local chosen=active and col==c
                if chosen then rect(x-122,y-24,244,48,red) end
                if chosen and capture then text("Waiting for release",x,y,.67,white,true)
                else binding(map[slot(r[1],c)],x,y,chosen) end
            end
        else
            rect(514,y-28,892,56,index==i and red or {21,30,45})
            text("Reset all bindings",532,y,.80,white)
        end
    end
    local messageText=confirm and "Press Enter or A again to restore all defaults." or capture and "Press one or two buttons together, then release." or notice or "Select a binding to change it."
    text(messageText,532,780,.73,gold)
    if other and not confirm and not capture then text(rows[other][2],772,780,.73,white) end
    rect(520,814,880,1,mutedInk,95)
    if capture then text("Esc / F5   Cancel      Hold buttons together for a combo",532,863,.72,white)
    elseif confirm then text("Esc / F5 or B   Cancel",532,863,.72,white)
    else
        text("Arrows / D-pad   Move      Enter / A   Change      Del / X   Clear",532,850,.70,white)
        text("F5 / B   Close      Home / Y   Reset all",532,891,.70,mutedInk)
    end
end

local disabled={}
for s in string.gmatch("ATTACK ATTACK2 AIM ENTER COVER RELOAD CAMERA_ZOOM LOOK_BEHIND JUMP DUCK SPRINT MELEE_ATTACK MELEE_ATTACK_LIGHT MELEE_ATTACK_HEAVY MELEE_BLOCK MELEE_GRAPPLE SELECT_WEAPON SELECT_ITEM_WHEEL QUICK_THROW_AIM MOVE_LR MOVE_UD PHONE PHONE_UP PHONE_DOWN PHONE_LEFT PHONE_RIGHT PHONE_SELECT PHONE_CANCEL FRONTEND_ACCEPT FRONTEND_CANCEL","%S+") do
    table.insert(disabled,vise.joaat("INPUT_"..s))
end
local function clear()
    capture,confirm,combo,notice,other=nil,nil,nil,nil,nil
end
local function close()
    clear();open=false;waiting=true;releaseDeadline=vise.time.clock()+1.25
end
local function edge(n) return raw[n] and not previous[n] end
local function menu(toggle)
    previous,raw=raw,previous;table.clear(raw)
    local any=false
    for k,code in pairs(keys) do
        if kb(code) then raw[k]=true;any=true end
    end
    for _,k in ipairs(pads) do
        if gp(k) then raw["pad:"..k]=true;any=true end
    end
    raw.esc=kb(27)
    if waiting then
        if not any and not raw.esc and not menuWas then waiting=false
        elseif not open and vise.time.clock()>releaseDeadline then
            waiting=false
            for c=1,2 do
                for k in pairs(legal[c]) do
                    if raw[c==1 and k or "pad:"..k] then blocked[c..k]={k,c} end
                end
            end
        end
        return
    end
    if toggle or edge("esc") or (not capture and edge("pad:B")) then
        if capture or confirm then clear();waiting=true else close() end
        return
    end
    if capture then
        local current={}
        for name in pairs(legal[col]) do
            if raw[col==1 and name or "pad:"..name] then table.insert(current,name) end
        end
        if #current>2 then clear();message("Choose up to two buttons.");waiting=true
        elseif #current>0 then
            table.sort(current)
            if not combo or #current>#combo then combo=current end
        elseif combo then
            local value=table.concat(combo,"|")
            clear();assign(value);waiting=true
        elseif any then clear();message("Choose the other device column.");waiting=true end
        return
    end
    local accept=edge("ENTER") or edge("pad:A")
    if confirm then
        if accept then clear();save(table.clone(defaults));waiting=true end
        return
    end
    local up,down=edge("UP") or edge("pad:DPAD_UP"),edge("DOWN") or edge("pad:DPAD_DOWN")
    if up or down then
        index=(index-1+(up and -1 or 1))%(#rows+1)+1;clear()
    elseif edge("RIGHT") or edge("LEFT") or edge("pad:DPAD_LEFT") or edge("pad:DPAD_RIGHT") then
        col=3-col;clear()
    elseif edge("HOME") or edge("pad:Y") or accept and index>#rows then
        clear();confirm=true;waiting=true
    elseif index<=#rows and rows[index][col+2] then
        if accept then clear();capture=true;waiting=true
        elseif edge("DEL") or edge("pad:X") then assign("") end
    end
end
local function update(canOpen,inAir,running)
    air,run=inAir,running
    table.clear(keysDown);table.clear(buttonsDown)
    local hot=kb(0x74) or gp("BACK") and gp("DPAD_RIGHT")
    local toggle=hot and not menuWas
    menuWas=hot
    if toggle and not open and not waiting and canOpen and ensure() then
        clear();open=true;waiting=true
        vise.log("control: controls15: menu opened")
    end
    if open and not canOpen then close() end
    muted=open or waiting
    if muted then
        for _,h in ipairs(disabled) do vise.native.call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,h,true) end
        if untilT and vise.time.clock()>untilT then notice,other,untilT=nil,nil,nil end
        menu(toggle)
        if open then draw() end
        flightEdge,flightWas=false,false
        return
    end
    for k,b in pairs(blocked) do if not physical(b[1],b[2]) then blocked[k]=nil end end
    for _,b in ipairs(combos) do
        if bit32.band(b[4],air and 2 or 1)~=0 and physical(b[1],b[3]) and physical(b[2],b[3]) then
            blocked[b[3]..b[1]]={b[1],b[3]};blocked[b[3]..b[2]]={b[2],b[3]}
        end
    end
    local now=M.down("flight")
    flightEdge,flightWas=now and not flightWas,now
end
function M.tick(...)
    local ok,err=pcall(update,...)
    if not ok then
        open,muted,waiting=false,false,false
        clear()
        if not M.failed then vise.log("control: controls15: "..tostring(err));M.failed=true end
    end
    return muted
end
function M.shutdown()
    if texture then pcall(vise.gameui.picture_release,texture);texture=nil end
end
return M
end
