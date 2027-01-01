struct Body {
 P entity=0,world=0;
 unsigned id=0;
};
struct Wake {
 unsigned raw=0,after=0;
 int asked=0;
};
static bool stateByte(P w,unsigned& raw){
 P ptr=link(w,0x130);
 uint8_t value=0;
 if(!readAt<unsigned>(w,0x12c)||ptr<=65535||!safe_copy(&value,(void*)ptr,1))return false;
 raw=value;
 return true;
}
static bool ready(unsigned raw){return (raw&7)>=2&&(raw&7)<=4;}
struct Engine {
 P controller(unsigned id)const{return reinterpret_cast<P(__fastcall*)(unsigned)>(g_base+0x4db7a10)(id);}
 bool available(P w)const{return reinterpret_cast<bool(__fastcall*)(P,int)>(g_base+0x615870)(w,0);}
 bool start(P owner)const{return reinterpret_cast<bool(__fastcall*)(P,int,int)>(g_base+0x3cfdd80)(owner,0,0);}
};
// Follow 1.0.2.1 collision dispatch: ask the vehicle controller for fragment 0.
// This call retains the game's own simulation budget, exclusions and locking.
// It may allocate or move a solver, so only resolve the cells on the next event.
template<class Driver>
static const char* ensureBody(Body b,unsigned stage,Wake& wk,Driver& driver){
 if(!valid(b.world)||!valid(b.entity))return "physics unavailable";
 if(!stateByte(b.world,wk.raw))return "no body state";
 wk.after=wk.raw;
 if(ready(wk.raw))return nullptr;
 if((wk.raw&7)>1)return "body removed";
 if((wk.raw&0x26)!=0x20)return "body ineligible";
 if(readAt<uint16_t>(b.world,0x96)!=0)return "body busy";
 auto model=link(b.world,0x78),parts=link(model,0x30);
 if(!readAt<uint16_t>(model,0x38)||!valid(parts)||!(readAt<uint8_t>(parts)&4))return "no shell model";
 const unsigned index=readAt<uint16_t>(parts,0x10);
 if(index>=readAt<uint16_t>(model,0xf8)||index>=20)return "no shell definition";
 if((b.id&0x3e0000)!=0x40000||b.id!=readAt<unsigned>(b.entity,0x9c))return "vehicle mismatch";
 auto owner=driver.controller(b.id);
 if(!valid(owner)||(link(owner,8)&~P(15))!=b.entity)return "owner mismatch";
 if(!(readAt<uint8_t>(owner,0x288+index)&1)||!(readAt<uint8_t>(owner,0x29d+index)&1))return "vehicle deformation disabled";
 if(!driver.available(b.world))return "not ready";
 if(stage>1 && stage!=2 && stage!=4 && stage!=7 && stage!=11 && stage!=16 && stage!=21)return "waiting";
 wk.asked=driver.start(owner)?1:-1;
 if(!stateByte(b.world,wk.after))return "state pending";
 return ready(wk.after)?"activated":wk.asked==1?"pending":"activation declined";
}
static bool engineFault=false;
static const char* begin(Body b,unsigned stage,Wake& wk){
 if(engineFault)return "disabled after fault";
 Engine driver;
 __try{return ensureBody(b,stage,wk,driver);}
 __except(EXCEPTION_EXECUTE_HANDLER){engineFault=true;return "activation fault";}
}
