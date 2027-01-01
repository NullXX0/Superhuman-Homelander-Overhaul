#define NOMINMAX
#include <windows.h>
#include <cstdint>
#include <cstring>
#include <cstdio>
#include <string_view>
#include <cmath>
#include <algorithm>
#include "vise_game.hpp"
#include "vise_natives.hpp"
// Single player, Story Lab, game 1.0.2.1 only.
using P=uintptr_t;
using Handle=vise::NativeHandle;
static_assert(sizeof(Handle)==16);
static P g_base;
static vise::Host host;
static vise_handle_t sub{},tick{};
static bool safe_copy(void* out,const void* src,size_t n){
 __try {std::memcpy(out,src,n);return true;}
 __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
#include "signatures.inc"
static bool valid(P p){return p>65535 && p<0x7fffffff0000ull && !(p&7);}
template<class T> static T readAt(P p,int offset=0){
 T x{}; if(valid(p))safe_copy(&x,(void*)(p+offset),sizeof x);return x;
}
static P link(P p,int offset){return readAt<P>(p,offset);}
static bool dataRange(P p,size_t len){
 MEMORY_BASIC_INFORMATION m{};
 return valid(p)&&!(p&15)&&VirtualQuery((void*)p,&m,sizeof m)&&m.State==MEM_COMMIT&&
  m.Type==MEM_PRIVATE&&m.Protect==PAGE_READWRITE&&p+len<=P(m.BaseAddress)+m.RegionSize;
}
#include "wake.inc"
#include "fold.inc"
// Find only the primary deformable shell. A vehicle may have a second
// group of detachable parts; don't redirect the squeeze to those parts.
static P shell(P world,const char*& why){
 why="body inactive";
 unsigned state=0;
 if(!stateByte(world,state)||!ready(state))return 0;
 P map=link(world,0xe0), tags=link(map,0x38), groups=link(map,0x48), solver=link(map,0x18);
 unsigned entry=readAt<uint16_t>(map,8);
 why="fragment inactive";
 if(entry!=0 || link(map,0)!=world || !valid(tags)||!valid(groups)||!valid(solver))return 0;
 auto tag=readAt<unsigned>(tags,4*entry);
 if(!(tag&256)||(tag&0xff0000))return 0;
 unsigned index=readAt<unsigned>(groups,(tag&255)*0x260+12)>>16;
 auto table=link(link(solver,0x2f8),8),list=link(solver,0x108);
 why="island lookup";
 if(!valid(table)||!valid(list)||index==65535)return 0;
 uint16_t slot;
 if(!safe_copy(&slot,(void*)(table+8*index+2),2)||slot>=readAt<unsigned>(solver,0x104))return 0;
 auto part=link(list,8*slot);
 if(!valid(part)||link(part,0x10)!=solver)return 0;
 why=nullptr;
 return part;
}
struct Row {unsigned flags;float stiffness,other,volume,edge[28];};
struct Cell {uint16_t node[8];float other[4],yield,limit,rate;};
static_assert(sizeof(Row)==128 && sizeof(Cell)==44);
struct Stats {unsigned groups=0,cells=0,changed=0,locked=0;float previous=0,peak=0,cap=0,shortened=0;unsigned sampled=0;};
constexpr int maxCells=256;
static constexpr P typeRva=0x667c750;
static bool typeOK(P metal){
 P vt=link(metal,0);
 return vt==g_base+typeRva && link(vt,0x20)==g_base+0x432eb0 &&
  link(vt,0x40)==g_base+0x10720b0 && link(vt,0x48)==g_base+0x2117d40;
}
// Compute targets from the model's immutable rest cage, never feed a live
// position back as a new rest shape. Only commit bounded plastic strains.
static const char* squeeze(P metal,P part,unsigned nodes,unsigned stage,Stats& st){
 P shared=link(metal,8), own=metal+16;
 unsigned n=readAt<uint16_t>(shared?shared:own,8);
 auto defs=link(shared&&!readAt<uint16_t>(own,8)?shared:own,0),rows=link(metal,40);
 if(!n||n>maxCells||n!=readAt<unsigned>(metal,36)||n>readAt<unsigned>(metal,32)
  ||!valid(defs)||!nodes||nodes>4096||!stage||stage>24)return "cell layout";
 if(!dataRange(rows,n*sizeof(Row)))return "row storage";
 Cell cells[maxCells];
 P rest=link(link(part,0x18),0),current=link(part,0x40);
 if(!valid(rest)||nodes!=readAt<unsigned>(part,0x24))return "rest layout";
 Shape shape;
 if(!safe_copy(cells,(void*)defs,n*sizeof(Cell)))return "cell read";
 for(unsigned i=0;i<n;i++){
  auto& c=cells[i];
  if(!std::isfinite(c.limit)||c.limit<0||!std::isfinite(c.yield)||c.yield<0)return "cell limit";
  for(auto k:c.node){if(k>=nodes)return "corner index";Point ref;if(!safe_copy(&ref,(void*)(rest+16*k),16)||!pointOK(ref))return "rest point";shape.add(ref);}
 }
 Row changes[maxCells];bool commit[maxCells]={};
 for(unsigned i=0;i<n;i++){
  const auto& c=cells[i];
  Row row;
  P line=rows+i*sizeof(Row);
  if(!safe_copy(&row,(void*)line,sizeof row))return "row read";
  if((row.flags&5)||c.limit==0){st.locked++;continue;}
  if(!std::isfinite(row.stiffness)||row.stiffness<0)return "material";
  Point ref[8],target[8],observed[8];bool live=valid(current);
  for(unsigned j=0;j<8;j++){
   if(!safe_copy(&ref[j],(void*)(rest+16*c.node[j]),16)||!pointOK(ref[j]))return "rest lost";
   target[j]=shape.fold(ref[j],stage/24.f);
   if(live)live=safe_copy(&observed[j],(void*)(current+16*c.node[j]),16);
  }
  st.cells++;st.cap=std::max(st.cap,c.limit);
  for(int j=0;j<28;j++){
   float& x=row.edge[j];
   if(!std::isfinite(x)||std::abs(x)>c.limit+.002f)return "invalid strain";
   const auto [a,b]=pairs[j];
   const float original=dist2(ref[a],ref[b]);
   if(original<1e-8f)continue;
   if(live){
    float ratio=std::sqrt(dist2(observed[a],observed[b])/original);
    if(std::isfinite(ratio)&&ratio>0&&ratio<3){st.sampled++;st.shortened+=std::max(0.f,1-ratio);}
   }
   const float change=1-std::sqrt(dist2(target[a],target[b])/original);
   const float goal=-std::clamp(change,0.f,std::min(.735f,c.limit));
   st.previous=std::max(st.previous,-x);
   if(x>goal){x=std::max(goal,x-.042f);commit[i]=true;}
   st.peak=std::max(st.peak,-x);
  }
  changes[i]=row;
 }
 // Preflight all rows before committing any of them.
 for(unsigned i=0;i<n;i++)if(commit[i]){
  const Row& row=changes[i];P line=rows+i*sizeof(Row);
  if(link(metal,40)!=rows || !typeOK(metal)||readAt<unsigned>(line)!=row.flags)return "stale";
  if(!safe_copy((void*)(line+offsetof(Row,edge)),row.edge,sizeof row.edge))return "write refused";
  st.changed++;
 }
 return nullptr;
}
static const char* deform(P world,unsigned stage,Stats& st){
 const char* why=nullptr;
 P part=shell(world,why);
 if(!part)return why;
 unsigned count=readAt<unsigned>(part,0x6c);
 unsigned nodes=readAt<uint16_t>(link(part,0x18),8);
 if(!count||count>20)return "constraint count";
 for(unsigned i=0;i<count;i++){
  P group=link(part,0x70+8*i);
  if(!typeOK(group))continue;
  st.groups++;
  if(auto err=squeeze(group,part,nodes,stage,st))return err;
 }
 return !st.groups?"no plastic group":!st.cells?"locked cells":nullptr;
}
struct Job{Handle car;unsigned stage;ULONGLONG time;};
static Job pending[24];
static unsigned count;
static int digit(char c){return c>='0'&&c<='9'?c-'0':c>='a'&&c<='f'?c-'a'+10:-1;}
static void VISE_CALL request(void*,vise_str_view_t,vise_str_view_t json){
 if(json.len!=36 ||!json.data||json.data[0]!='"'||json.data[35]!='"')return;
 unsigned char raw[17];
 for(unsigned i=0;i<17;i++){
  int a=digit(json.data[2*i+1]), b=digit(json.data[2*i+2]);
  if(a<0||b<0)return;
  raw[i]=(a<<4)|b;
 }
 Job j{};std::memcpy(&j.car,raw,16);j.stage=raw[16];j.time=GetTickCount64();
 if(!j.car.valid()||!j.stage||j.stage>24)return;
 for(unsigned i=0;i<count;i++)if(pending[i].car==j.car){pending[i]=j;return;}
 if(count<24)pending[count++]=j;
}
static Body resolve(Handle car){
 __try {
  P entity=reinterpret_cast<P(__fastcall*)(const Handle*)>(g_base+0xd35050)(&car);
  if(!valid(entity)||(entity&15))return {};
  return {entity,reinterpret_cast<P(__fastcall*)(P)>(g_base+0x4e98ab0)(entity),readAt<unsigned>(entity,0x9c)};
 }__except(EXCEPTION_EXECUTE_HANDLER){return {};}
}
static const char* apply(Job j,Stats& st,unsigned& pop,float& dent,Wake& wk){
 using namespace vise::natives;
 vise::game::NativeInvoker inv(host);
 if(GetTickCount64()-j.time>160)return "expired";
 auto player=vise::game::Player::local(inv).ped_handle();
 auto h=j.car;
 if(!player.valid()||!inv.call<bool>(ENTITY::DOES_ENTITY_EXIST,h)||!inv.call<bool>(ENTITY::IS_ENTITY_A_VEHICLE,h))return "invalid";
 pop=inv.try_call<uint32_t>(ENTITY::GET_ENTITY_POPULATION_TYPE,h).value_or(7);
 if(pop==7||pop>8||inv.call<bool>(FIRE::IS_ENTITY_ON_FIRE,h)||
    inv.call<Handle>(PED::GET_VEHICLE_PED_IS_USING,player,false)==h)return "protected";
 if(j.stage==1||j.stage==24){
  auto model=inv.try_call<uint64_t>(ENTITY::GET_ENTITY_MODEL,h).value_or(0);
  const char* kind=!model?"unknown":inv.try_call<bool>(VEHICLE::IS_THIS_MODEL_A_HELI,model).value_or(false)?"heli":
    inv.try_call<bool>(VEHICLE::IS_THIS_MODEL_A_PLANE,model).value_or(false)?"plane":
    inv.try_call<bool>(VEHICLE::IS_THIS_MODEL_A_CAR,model).value_or(false)?"car":"other";
  char msg[144];std::snprintf(msg,sizeof msg,"metal11: type=%s model=%016llx stage=%u",kind,(unsigned long long)model,j.stage);
  host.log(VISE_LOG_INFO,msg);
 }
 dent=inv.try_call<float>(VEHICLE::_GET_VEHICLE_PERMANENT_DEFORMATION,h).value_or(-1.f);
 const auto b=resolve(h);
 if(auto status=begin(b,j.stage,wk))return status;
 return deform(b.world,j.stage,st);
}
static void VISE_CALL process(void*,double){
 if(!count)return;
 Job batch[24];auto n=count;std::memcpy(batch,pending,n*sizeof(Job));count=0;
 for(unsigned i=0;i<n;i++){
  auto j=batch[i];Stats st{};unsigned pop=0;float dent=-1;
  Wake wk{};auto why=apply(j,st,pop,dent,wk);
  if(j.stage==1||j.stage%6==0||j.stage==23||why){
   char msg[340];
   std::snprintf(msg,sizeof msg,"metal11: %s stage=%u pop=%u groups=%u cells=%u changed=%u locked=%u peak=%.4f->%.4f cap=%.4f native=%.5f state=%02x->%02x request=%d sampled=%u meanShort=%.5f",why?why:"active",j.stage,pop,st.groups,st.cells,st.changed,st.locked,st.previous,st.peak,st.cap,dent,wk.raw,wk.after,wk.asked,st.sampled,st.sampled?st.shortened/st.sampled:0.f);
   host.log(VISE_LOG_INFO,msg);
  }
 }
}
VISE_PLUGIN_ENTRY(const vise_host_api_v1* h, vise_plugin_info_v1* info){
 host=vise::Host(h);
 if(auto s=host.check();s!=VISE_OK)return s;
 if(auto s=vise::fill_info(info,"StoryMetal","1.2.0","Story Lab");s!=VISE_OK)return s;
 vise_target_image_info_v1 image{};
 if(host.target_image(&image)!=VISE_OK||image.image_size!=184995840||image.coff_timestamp!=0x6AF783D4||!image.base_address)return VISE_ERR_NOT_SUPPORTED;
 g_base=image.base_address;
 if(!verifyBuild())return VISE_ERR_NOT_SUPPORTED;
 if(auto s=host.register_tick(process,nullptr,&tick);s!=VISE_OK)return s;
 auto s=host.subscribe_event("storylab.metal",request,nullptr,&sub);
 if(s!=VISE_OK){host.unregister_tick(tick);tick={};return s;}
 host.log(VISE_LOG_INFO,"metal11: 1.0.2.1 verified, vehicle cells ready");
 return VISE_OK;
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1*){
 if(sub.id)host.unsubscribe_event(sub);
 if(tick.id)host.unregister_tick(tick);
 sub={};tick={};count=0;
}
