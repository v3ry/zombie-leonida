-- Zombie Leonida 0.4.0 | VISE 0.5.2 / story free roam | F3
-- Procedural shuffle and spatial growls. Local record only; no game saves, global relationships, models or population edits.
local N,ui=vise.native,vise.ui
local call=N.call
local MAX=24
local run,last,failed=nil,nil,false
local out=buffer.create(16)
local function log(s) vise.log('[zombie-leonida] '..s) end
local function info(s)
 log(s)
 if vise.gameui and vise.gameui.notice then pcall(vise.gameui.notice,'tip','Zombie Leonida',s,nil,4) end
end
local function alive(h)
 return h and N.handle_valid(h) and call('ENTITY::DOES_ENTITY_EXIST','h->b',h) and not call('ENTITY::IS_ENTITY_DEAD','h->b',h)
end
local function eligible(h,p)
 return h~=p and alive(h) and not call('PED::IS_PED_A_PLAYER','h->b',h)
  and call('PED::IS_PED_HUMAN','h->b',h) and not call('ENTITY::IS_ENTITY_A_MISSION_ENTITY','h->b',h)
  and not N.handle_valid(call('PED::GET_VEHICLE_PED_IS_USING','h,b->h',h,false))
end
local function coords(h) return call('ENTITY::GET_ENTITY_COORDS','h,b->v3',h,true) end
local function clock(s) return string.format('%02d:%02d',math.floor(s/60000),math.floor(s/1000)%60) end
local audio=vise.audio
local function silence(r)
 if r.voice then pcall(audio.stop,r.voice);r.voice=nil end
end
local function weather()
 local a,b,f=buffer.create(8),buffer.create(8),buffer.create(8)
 call('MISC::GET_CURR_WEATHER_STATE','buf,buf,buf->',a,b,f)
 return buffer.readu32(a,0),buffer.readu32(b,0),buffer.readf32(f,0)
end
local function night(r)
 local h=call('CLOCK::GET_CLOCK_HOURS','->i32')
 local m=call('CLOCK::GET_CLOCK_MINUTES','->i32')
 local s=call('CLOCK::GET_CLOCK_SECONDS','->i32')
 local paused=call('CLOCK::_IS_CLOCK_PAUSED','->b')
 assert(h>=0 and h<24 and m>=0 and m<60 and s>=0 and s<60 and type(paused)=='boolean','clock snapshot')
 local a,b,f=weather()
 local frozen=call('MISC::_GET_WEATHER_TYPE_FROZEN','->b')
 assert(a~=0 and b~=0 and f>=0 and f<=1 and type(frozen)=='boolean','weather snapshot')
 local w={h=h,m=m,s=s,paused=paused,a=a,b=b,f=f,frozen=frozen,fog=vise.joaat('FOG'),check=900}
 r.world=w
 call('CLOCK::SET_CLOCK_TIME','i32,i32,i32,b->',2,13,0,false)
 call('CLOCK::PAUSE_CLOCK','b->',true)
 w.changed=true
 call('MISC::SET_CURR_WEATHER_STATE','u32,u32,f32,b->',w.fog,w.fog,1,true)
end
local function maintain(r)
 local w=r.world
 if r.time<w.check then return end
 w.check=r.time+4000
 local h=call('CLOCK::GET_CLOCK_HOURS','->i32')
 if h~=2 or not call('CLOCK::_IS_CLOCK_PAUSED','->b') then
  call('CLOCK::SET_CLOCK_TIME','i32,i32,i32,b->',2,13,0,false)
  call('CLOCK::PAUSE_CLOCK','b->',true)
 end
 local a,b=weather()
 if a~=w.fog and b~=w.fog and not w.tried then
  w.fog=vise.joaat('FOGGY');w.tried=true
  call('MISC::SET_CURR_WEATHER_STATE','u32,u32,f32,b->',w.fog,w.fog,1,true)
  log('FOG not confirmed; trying FOGGY');return
 end
 local matchFog=a==w.fog and b==w.fog
 if w.matchFog~=matchFog then log('night hour='..h..' fog readback='..tostring(matchFog));w.matchFog=matchFog end
 if not matchFog and w.confirmed then
  call('MISC::SET_CURR_WEATHER_STATE','u32,u32,f32,b->',w.fog,w.fog,1,true)
 end
 if matchFog then w.confirmed=true end
end
local function restore(r)
 if r.bed then pcall(audio.stop,r.bed);r.bed=nil end
 local w=r.world;if not w then return end
 local function reset(name,sig,...)
  local ok,e=pcall(call,name,sig,...);if not ok then log('restore error '..name..': '..tostring(e)) end
 end
 if w.changed then
  reset('MISC::SET_CURR_WEATHER_STATE','u32,u32,f32,b->',w.a,w.b,w.f,w.frozen)
  reset('MISC::_SET_WEATHER_TYPE_FROZEN','b->',w.frozen)
 end
 reset('CLOCK::SET_CLOCK_TIME','i32,i32,i32,b->',w.h,w.m,w.s,false)
 reset('CLOCK::PAUSE_CLOCK','b->',w.paused)
end
local function bed(r,x,y,z)
 if r.bed and audio.playing(r.bed) then audio.move(r.bed,x,y,z);return end
 if r.time<(r.tryBed or 0) then return end
 r.track=((r.track or 0)%3)+1
 r.bed=audio.play_at('night030/'..r.track..'.opus',x,y,z,{near=10,far=45,volume=0.54})
 r.tryBed=r.time+3000
 if not r.bed then log('ambience unavailable') end
end
local function sound(r)
 if not audio or not audio.play_at then return end
 local speaker,limit=nil,24^2
 for h,m in pairs(r.mob) do
  if m.d<limit then speaker=h;limit=m.d end
 end
 local cx,cy,cz=call('CAMERA::GET_FINAL_RENDERED_CAM_COORD','->v3')
 local _,_,yaw=call('CAMERA::GET_FINAL_RENDERED_CAM_ROT','i32->v3',2)
 audio.listener(cx,cy,cz,yaw)
 bed(r,cx,cy,cz)
 if not speaker then silence(r);return end
 if r.voice then
  if not r.mob[r.src] or not alive(r.src) then silence(r)
  elseif audio.playing(r.voice) then
   local x,y,z=coords(r.src);audio.move(r.voice,x,y,z+0.6);return
  else r.voice=nil end
 end
 if r.time<r.nextVoice or not alive(speaker) then return end
 local x,y,z=coords(speaker)
 local clip=math.random(1,6);if clip==r.clip then clip=clip%6+1 end
 r.clip=clip;r.src=speaker
 local v,why=audio.play_at('zombie020/'..clip..'.opus',x,y,z+0.6,{near=3,far=30})
 if type(v)~='number' then error(tostring(why or 'audio unavailable')) end
 r.voice=v;r.sounds+=1;r.nextVoice=r.time+math.random(2100,3700)+(limit>100 and 1200 or 0)
end
local function infect(r,h,m)
 local ok,dirty=pcall(call,'PED::_IS_BLOODY','h->b',h)
 if ok and dirty==false then
  m.applied=pcall(call,'PED::APPLY_PED_BLOOD_DAMAGE_BY_ZONE','h,f32,f32,f32,f32->',h,0.8,0.95,0.55,0.35)
  if m.applied then r.requests+=1 end
 end
end
local function shuffle(r,h,m,d)
 m.d=d
 if m.applied and not m.checked and r.time-m.born>=600 then
  m.checked=true
  local ok,b=pcall(call,'PED::_IS_BLOODY','h->b',h)
  if ok and b then r.readback+=1 end
 end
 local phase=(r.time-m.born+m.offset)%m.period/m.period
 local rate=(phase<0.34 and 0.56 or (phase<0.78 and 0.98 or 0.77))
 if m.fast then rate=1.12 end
 if d<36 then rate=0.94 end
 if m.rate~=rate then
  if pcall(call,'PED::SET_PED_MOVE_RATE_OVERRIDE','h,f32->',h,rate) then m.rate=rate;r.steps+=1 end
 end
end
local function release(h,p,m)
 if h==p or not alive(h) or call('PED::IS_PED_A_PLAYER','h->b',h) or call('ENTITY::IS_ENTITY_A_MISSION_ENTITY','h->b',h) then return end
 if m.rate then pcall(call,'PED::_CLEAR_PED_MOVE_RATE_OVERRIDE','h->',h) end
 if m.applied then pcall(call,'PED::CLEAR_PED_BLOOD_DAMAGE','h->',h) end
 if eligible(h,p) then call('TASK::CLEAR_PED_TASKS','h,b,b->',h,false,false) end
end
local best=0
local saved=0
if vise.storage then
 local ok,n=pcall(vise.storage.get,'survival_ms')
 if ok and type(n)=='number' and n>=0 and n<1e12 then best=n;saved=n end
end
local function checkpoint(r,force)
 if r.wave==0 then return end
 best=math.max(best,r.time-5000)
 if best<=saved or not vise.storage or (not force and r.time<r.saveAt) then return end
 r.saveAt=r.time+10000
 local ok,result=pcall(vise.storage.set,'survival_ms',best)
 if ok and result~=false then saved=best else log('record not saved') end
end
local function waves(r)
 local elapsed=r.time-5000
 local wave=math.floor(elapsed/120000)+1
 if wave~=r.wave then
  r.wave=wave;r.sent=0;r.cap=math.min(MAX,8+4*(wave-1));r.quota=r.cap+math.min(24,3*wave)
  r.speed=math.min(0.45,(wave-1)*0.06)
  r.every=math.max(2,6-wave)
  for _,m in pairs(r.mob) do m.renew=0;m.pace=(m.fast and 2.65 or 1.35)+r.speed end
  info('Vague '..wave..'  |  '..r.cap..' infectes maximum')
 end
 r.left=5000+wave*120000-r.time
 r.recruit=wave>0 and r.left>30000 and r.sent<r.quota
 if r.left<=5000 and r.warned~=wave+1 then
  r.warned=wave+1
  info('Horde en approche | Vague '..r.warned)
  if audio and audio.play_at then
   local ok,v=pcall(function()
    local x,y,z=coords(r.p)
    return audio.play_at('horde040/warning.opus',x,y,z,{near=15,far=60,volume=0.66})
   end)
   if ok and type(v)=='number' then r.alarm=v else log('warning unavailable') end
  end
 end
 checkpoint(r,false)
end
local function countKill(r,h)
 if not call('ENTITY::DOES_ENTITY_EXIST','h->b',h) or not call('ENTITY::IS_ENTITY_DEAD','h->b',h) then return end
 local ok,src=pcall(call,'PED::GET_PED_SOURCE_OF_DEATH','h->h',h)
 if ok and src==r.p then r.kills+=1 end
end
local function stop(reason,silent)
 local r=run; run=nil
 if not r then return end
 restore(r)
 if r.alarm then pcall(audio.stop,r.alarm) end
 checkpoint(r,true)
 local errors=0
 silence(r)
 for h,m in pairs(r.mob) do if not pcall(release,h,r.p,m) then errors+=1 end end
 log('stop '..reason..' | cleanup errors='..errors..' | peak='..r.peak)
 if not silent then info(reason..'  |  Survie '..clock(math.max(0,r.time-5000))..' | Kills '..r.kills) end
end
local function free()
 return vise.gameui and vise.gameui.mission_flag and vise.gameui.mission_flag()==false
  and not call('ANIMSCENE::_IS_CUTSCENE_PLAYING','->b') and not call('PLAYER::_GET_PLAYER_CHARACTER_SWAP_ACTIVE','->b')
end
local function order(r,h,m,near)
 -- Finite tasks: no permanent changes to personality or relationships.
 if near then
  call('TASK::TASK_COMBAT_PED','h,h,u32,i32,i32,i32->',h,r.p,0,0,5000,0)
 else
  call('TASK::TASK_GO_TO_ENTITY','h,h,i32,f32,f32->',h,r.p,5000,1.0,m.pace)
 end
 m.near=near; m.renew=r.time+3900
end
local function dist(h,x,y,z)
 local a,b,c=coords(h);return (a-x)^2+(b-y)^2+(c-z)^2
end
local function update(r)
 if not free() or call('PLAYER::GET_PLAYER_PED','i32->h',0)~=r.p then stop('Exploration interrompue');return end
 if not alive(r.p) then stop('Fin de partie');return end
 maintain(r)
 waves(r)
 local x,y,z=coords(r.p)
 -- Rotate through four buckets to bound native calls per pass.
 r.bucket=(r.bucket+1)%4
 for h,m in pairs(r.mob) do
  if m.slot~=r.bucket then continue end
  if not eligible(h,r.p) then countKill(r,h);release(h,r.p,m);r.mob[h]=nil;r.count-=1;continue end
  local d=dist(h,x,y,z)
  if d>85^2 then release(h,r.p,m);r.mob[h]=nil;r.count-=1;continue end
  shuffle(r,h,m,d)
  local near=d<=(m.near and 10 or 6)^2
  if near~=m.near or r.time>=m.renew then order(r,h,m,near) end
  m.fighting=call('PED::IS_PED_IN_COMBAT','h,h->b',h,r.p)
 end
 -- Golden-angle samples on three concentric bands. One candidate per query.
 for i=1,3 do
  if not r.recruit or r.count>=r.cap or r.sent>=r.quota then break end
  r.angle+=2.39996323
  local radius=({7,21,36})[i]+3*math.sin(r.angle*0.37)
  local found=call('PED::GET_CLOSEST_PED','v3,f32,b,b,buf,b,b,b,b->b',x+radius*math.cos(r.angle),y+radius*math.sin(r.angle),z,15,true,true,out,false,false,false,false)
  if not found then continue end
  local h=buffer.readstring(out,0,16)
  if r.mob[h] or not eligible(h,r.p) then continue end
  local d=dist(h,x,y,z)
  if d>50^2 or call('PED::IS_PED_IN_COMBAT','h,h->b',h,r.p) then continue end
  r.sent+=1
  local fast=r.sent%r.every==0
  local m={fast=fast,slot=r.serial%4,born=r.time,period=math.random(1400,2100),offset=math.random(0,1400),pace=(fast and 2.65 or 1.35)+r.speed};r.serial+=1;r.mob[h]=m;r.count+=1
  infect(r,h,m);shuffle(r,h,m,d)
  order(r,h,m,d<=36)
 end
 if not r.mute then
  local ok,e=pcall(sound,r);if not ok then silence(r);r.mute=true;log('audio error: '..tostring(e)) end
 end
 r.peak=math.max(r.peak,r.count);r.fights=0
 for _,m in pairs(r.mob) do if m.fighting then r.fights+=1 end end
 if r.time>=r.report then
  log('time='..clock(r.time)..' wave='..r.wave..' kills='..r.kills..' tracked='..r.count..' combat='..r.fights..' assigned='..r.serial..' bloodFlag='..r.readback..'/'..r.requests..' rates='..r.steps..' growls='..r.sounds);r.report=r.time+10000
 end
end
local function tick()
 local now=call('MISC::GET_GAME_TIMER','->i32');local prev=last;last=now
 if not prev or now==prev then return end
 if now<prev then stop('Horloge reinitialisee');return end
 if vise.input.just_pressed('F3') then
  if run then stop('Fin de l’alerte');return end
  if not free() then info('Exploration libre uniquement');return end
  local p=call('PLAYER::GET_PLAYER_PED','i32->h',0)
  if not alive(p) then info('Joueur indisponible');return end
  run={wave=0,left=5000,kills=0,saveAt=15000,p=p,time=0,next=0,mob={},serial=0,count=0,peak=0,fights=0,report=3000,bucket=0,angle=0,nextVoice=0,requests=0,readback=0,sounds=0,steps=0}
  night(run)
  prev=now
 end
 if run then
  run.time+=now-prev
  if run.time>=run.next then run.next=run.time+100;update(run) end
 end
end
if ui and ui.on_hud then ui.on_hud(function()
 local r=run;if not r then return end
 local w,height=ui.viewport_size()
 if height then
  local k=math.min(1,r.time/3000)
  ui.draw_rect(0,0,w,height,0.32,0.39,0.44,0.09*k)
  local pulse=if r.fights>0 then 0.22+0.12*math.sin(r.time/140) else 0.025
  for i=1,12 do
   local dx,dy=w*i/74,height*i/75
   local alpha=k*(13-i)*0.007
   ui.draw_rect(0,0,w,dy,pulse,0.018,0.04,alpha)
   ui.draw_rect(0,height-dy,w,dy,pulse,0.018,0.04,alpha)
   ui.draw_rect(0,0,dx,height,pulse,0.018,0.04,alpha)
   ui.draw_rect(w-dx,0,dx,height,pulse,0.018,0.04,alpha)
  end
 end
 local x=math.max(10,w-354)
 ui.draw_rect(x,112,330,109,0.055,0.025,0.032,0.89)
 ui.draw_rect(x,112,4,109,0.98,0.14,0.15,1)
 ui.draw_text(x+15,121,'THE HORDE   /   '..clock(math.max(0,r.time-5000))..'   BEST '..clock(best),1,0.42,0.35,1)
 ui.draw_text(x+15,145,'Vague '..r.wave..'    Infectes '..r.count..'    Kills '..r.kills,1,1,1,1)
 local label=if r.left<=5000 then 'ALERTE HORDE' elseif r.recruit then 'Contagion' else 'Repit : pas de renforts'
 ui.draw_text(x+15,168,label..'  /  '..math.ceil(r.left/1000)..' s',1,0.74,0.43,1)
 ui.draw_text(x+15,192,'F3  /  Arreter la contagion',0.78,0.75,0.75,1)
end) end
if vise.on_unload then vise.on_unload(function() stop('unload',true) end) end
vise.on_tick(function()
 if failed then return end
 local ok,e=pcall(tick)
 if not ok then failed=true;stop('Erreur',true);info('Mod suspendu : '..tostring(e)) end
end)
log('0.4.0 ready | OFF | F3')