// GPL-3.0, Superhuman single-player extension. See LICENSE.
#define NOMINMAX
#include <windows.h>
#include <cstdint>
#include <cstring>
#include <cstddef>
#include <string_view>
#include <cstdio>
#include "vise_game.hpp"
#include "vise_natives.hpp"
static uintptr_t g_base;
static bool safe_copy(void* out,const void* src,size_t n){
    __try {std::memcpy(out,src,n);return true;}
    __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
template<class T> bool rd(uintptr_t p,T&out){return p>65535 && safe_copy(&out,(void*)p,sizeof(out));}
namespace cut_push{struct Vec{float x,y,z;};struct Push{Vec v,spin;};}
#include "game.inc"
static bool verifyBuild(){
    constexpr uint8_t handle[]={0x56,0x57,0x53,0x48,0x83,0xec,0x20,0xc5,0xf8,0x57,0xc0,0x44,0x89,0xc3,0x48,0x89,0xd6,0x48,0x89,0xcf};
    return game::verify() && game::matches(g_base+game::entity_to_handle_rva,handle);
}
static vise::Host host;
static vise_handle_t sub{},tick{};
using Handle=vise::NativeHandle;
static_assert(sizeof(Handle)==16);
#include "api.inc"
static void accepted(Handle h){
    const char* digits="0123456789abcdef";
    char json[34];json[0]=json[33]='"';
    for(int i=0;i<16;++i){
        auto v=reinterpret_cast<const unsigned char*>(&h)[i];
        json[1+2*i]=digits[v>>4];json[2+2*i]=digits[v&15];
    }
    host.emit_event("storylab.crush5.accepted",std::string_view(json,34),VISE_EVENT_EMIT_EXCLUDE_SELF);
}
#include "process.inc"
VISE_PLUGIN_ENTRY(const vise_host_api_v1* h, vise_plugin_info_v1* info){
    host=vise::Host(h);
    if(auto s=host.check();s!=VISE_OK)return s;
    if(auto s=vise::fill_info(info,"StoryCrush","1.2.0","Story Lab");s!=VISE_OK)return s;
    vise_target_image_info_v1 image{};
    if(host.target_image(&image)!=VISE_OK||image.image_size!=184995840||image.coff_timestamp!=0x6AF783D4||!image.base_address)return VISE_ERR_NOT_SUPPORTED;
    g_base=image.base_address;
    if(!verifyBuild())return VISE_ERR_NOT_SUPPORTED;
    if(auto s=host.register_tick(process,nullptr,&tick);s!=VISE_OK)return s;
    auto s=host.subscribe_event("storylab.crush5",request,nullptr,&sub);
    if(s!=VISE_OK){host.unregister_tick(tick);tick={};return s;}
    s=host.subscribe_event("control_powers.limb",beam,nullptr,&beamSub);
    if(s!=VISE_OK){host.unsubscribe_event(sub);host.unregister_tick(tick);tick={};sub={};return s;}
    host.log(VISE_LOG_INFO,"crush6: 1.0.2.1 verified, grip and laser ready");
    return VISE_OK;
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1*){
    if(beamSub.id)host.unsubscribe_event(beamSub);
    beamSub={};
    if(sub.id)host.unsubscribe_event(sub);
    if(tick.id)host.unregister_tick(tick);
    sub={};tick={};count=0;game::available=false;
}
