local fallen,alarms,record={},0,2000
local t,key,mission,dead,broken=0,false,false,false,false
local tickFn,unload,hud
local function id(i) return string.format('%016d',i) end
local n,x,go,hit,clear=0,22,0,0,0
local vise={log=print,on_tick=function(f) tickFn=f end,on_unload=function(f) unload=f end,input={just_pressed=function(k) return k=='F3' and key end},gameui={mission_flag=function() return mission end},ui={on_hud=function(f) hud=f end,draw_rect=function()end,draw_text=function()end,viewport_size=function()return 1920,1080 end},native={handle_valid=function(h)return h~=id(0) end}}
local rates,blood,plays,stops,moves={},{[id(6)]=true},0,0,0
local beds=0
vise.storage={get=function()return record end,set=function(_,v)record=v;return true end}
vise.audio={listener=function()end,move=function()moves+=1 end,playing=function()return true end,stop=function(v)if v==10 then return end;if v==9 then beds-=1;return end;assert(v==7);stops+=1 end,play_at=function(file) if file=="horde040/warning.opus" then alarms+=1;return 10 end;if file:match("night030/") then beds+=1;return 9 end;assert(file:match('zombie020/[1-6].opus'));plays+=1;return 7 end}
local hour,minute,second,paused,wa,wb,blend,frozen=17,43,27,false,87,89,.25,false
-- test counter declared before audio callbacks
vise.joaat=function(k)return k=='FOG' and 15 or 16 end
local function restored()assert(hour==17 and minute==43 and second==27 and not paused and wa==87 and wb==89 and blend==.25 and not frozen)end
function vise.native.call(name,s,h,b,c,d,e,f,out)
 local a=name:split('::')[2]
 if a=='GET_CLOCK_HOURS' then return hour elseif a=='GET_CLOCK_MINUTES' then return minute elseif a=='GET_CLOCK_SECONDS' then return second
 elseif a=='_IS_CLOCK_PAUSED' then return paused elseif a=='PAUSE_CLOCK' then paused=h
 elseif a=='SET_CLOCK_TIME' then hour,minute,second=h,b,c
 elseif a=='GET_CURR_WEATHER_STATE' then buffer.writeu32(h,0,wa);buffer.writeu32(b,0,wb);buffer.writef32(c,0,blend)
 elseif a=='SET_CURR_WEATHER_STATE' then wa,wb,blend,frozen=h,b,c,d
 elseif a=='_GET_WEATHER_TYPE_FROZEN' then return frozen elseif a=='_SET_WEATHER_TYPE_FROZEN' then frozen=h
 elseif a=='GET_GAME_TIMER' then return t elseif a=='GET_PLAYER_PED' then return id(1)
 elseif a=='DOES_ENTITY_EXIST' then return true elseif a=='IS_ENTITY_DEAD' then return fallen[h]~=nil or (dead and h==id(1)) elseif a=="GET_PED_SOURCE_OF_DEATH" then return fallen[h]
 elseif a=='GET_ENTITY_COORDS' then return h==id(1) and 0 or x,0,0
 elseif a=='GET_CLOSEST_PED' then if broken then error('mock fault') end;n=n%45+1;buffer.writestring(out,0,id(n));return true
 elseif a=='IS_PED_A_PLAYER' then return h==id(2) elseif a=='IS_PED_HUMAN' then return h~=id(3)
 elseif a=='IS_ENTITY_A_MISSION_ENTITY' then return h==id(4) elseif a=='GET_VEHICLE_PED_IS_USING' then return h==id(5) and id(42) or id(0)
 elseif a=='GET_FINAL_RENDERED_CAM_COORD' or a=='GET_FINAL_RENDERED_CAM_ROT' then return 0,0,0
 elseif a=='_IS_BLOODY' then return blood[h]==true
 elseif a=='APPLY_PED_BLOOD_DAMAGE_BY_ZONE' then assert(not blood[h]);blood[h]=true
 elseif a=='CLEAR_PED_BLOOD_DAMAGE' then blood[h]=nil
 elseif a=='SET_PED_MOVE_RATE_OVERRIDE' then rates[h]=b
 elseif a=='_CLEAR_PED_MOVE_RATE_OVERRIDE' then rates[h]=nil
 elseif a=='IS_PED_IN_COMBAT' then return false
 elseif a=='TASK_GO_TO_ENTITY' then assert(tonumber(h)>5);go+=1
 elseif a=='TASK_COMBAT_PED' then assert(tonumber(h)>5);hit+=1
 elseif a=='CLEAR_PED_TASKS' then clear+=1
 elseif a=='_IS_CUTSCENE_PLAYING' or a=='_GET_PLAYER_CHARACTER_SWAP_ACTIVE' then return false else error(a) end
end
-- INSERT
local function step(ms,k) t+=ms;key=k or false;tickFn();hud() end
step(10);restored();step(100,true)
assert(best==2000 and run.count==0 and alarms==1 and beds==1 and paused and frozen and hour==2)
wa=87;wb=89;step(1000);assert(wa==16 and wb==16)
step(4000);for i=1,14 do step(100) end
assert(run.wave==1 and run.count==8 and run.cap==8 and run.steps>8 and run.readback>0 and plays>0)
local runners=0;for _,m in pairs(run.mob) do if m.fast then runners+=1 end end;assert(runners==1)
step(0,true);assert(run.count==8);x=2;for i=1,4 do step(100) end;assert(hit==8)
fallen[id(7)]=id(1);fallen[id(8)]=id(3);for i=1,10 do step(100) end
assert(run.kills==1 and run.count==8)
step(95000-run.time);assert(not run.recruit and record==90000)
step(25000);assert(alarms==2 and run.wave==1);step(5000);assert(run.wave==2 and run.cap==12 and run.recruit)
for wave=3,8 do step(115000);assert(alarms==wave);step(5000);assert(run.cap==math.min(24,8+4*(wave-1))) end
for i=1,20 do step(100) end;assert(run.count==24 and run.wave==8 and run.kills==1)
local final=run.time-5000;step(100,true);restored();assert(not run and beds==0 and record==final and blood[id(6)] and not blood[id(9)])
step(100,true);mission=true;step(100);restored();assert(not run);step(100,true);assert(not run);mission=false
step(100,true);dead=true;step(100);restored();assert(not run);dead=false;step(100,true);unload();restored();assert(not run)
step(100,true);broken=true;step(5100);restored();assert(failed and not run and record==final)
print('PASS: 8 waves, alerts, cap, runners, attribution, record, weather, audio, exit paths')
