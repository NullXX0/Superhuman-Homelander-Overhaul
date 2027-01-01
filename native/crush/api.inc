#include <charconv>
#include <cmath>
static vise_handle_t beamSub{};
struct Job {
    Handle ped{};
    unsigned id=0,part=0;
    cut_push::Push push{{0,0,2.8f},{0,0,.5f}};
};
static Job pending[32];
static unsigned count;
static int digit(char c){return c>='0'&&c<='9'?c-'0':c>='a'&&c<='f'?c-'a'+10:-1;}
static bool decode(std::string_view s,Handle& h){
    if(s.size()!=32)return false;
    for(int i=0;i<16;i++){
        const int a=digit(s[i*2]),b=digit(s[1+i*2]);
        if(a<0||b<0)return false;
        reinterpret_cast<unsigned char*>(&h)[i]=static_cast<unsigned char>((a<<4)|b);
    }
    return h.valid();
}
static bool allowed(unsigned pop){return (pop>=1 && pop<=6) || pop==8;}
static uint64_t mask(unsigned part){
    switch(part){
      case 0:return game::burst_mask;
      // Wire id zero is reserved for the existing crush and probe.
      case 15:return 1ull<<game::Head;
      case 4:case 5:case 7:case 8:case 10:case 11:case 13:case 14:return 1ull<<part;
      default:return 0;
    }
}
static void VISE_CALL request(void*,vise_str_view_t,vise_str_view_t json){
    const auto p=json.data;
    if(!p || json.len!=34 || p[0]!='"' || p[33]!='"' || count>=32)return;
    Job j;
    if(!decode({p+1,32},j.ped))return;
    for(unsigned i=0;i<count;i++)if(!pending[i].part && pending[i].ped==j.ped)return;
    pending[count++]=j;
}
// Exact flat wire format from control_powers.limb. No object/array nesting.
struct Fields {
    std::string_view src;
    void space(){src.remove_prefix((std::min)(src.size(),src.find_first_not_of(" \t\n\r")));}
    bool take(char c){space(); if(src.empty()||src.front()!=c)return false;src.remove_prefix(1);return true;}
    bool str(std::string_view& out){
        if(!take('"'))return false;
        auto n=src.find_first_of("\"\\");
        if(n==src.npos||src[n]!='"')return false;
        out=src.substr(0,n);src.remove_prefix(n+1);return true;
    }
    bool parse(Job& j){
        if(src.size()>1024||!take('{'))return false;
        unsigned seen=0;
        constexpr std::string_view keys[]={"id","part","e","x","y","z","sx","sy","sz","clean"};
        float* motion[]={&j.push.v.x,&j.push.v.y,&j.push.v.z,&j.push.spin.x,&j.push.spin.y,&j.push.spin.z};
        std::string_view hex;
        do{
            std::string_view key;
            if(!str(key)||!take(':'))return false;
            unsigned k=0;while(k<10 && key!=keys[k])++k;
            if(k==10 || (seen&(1u<<k)))return false;
            seen|=1u<<k;
            if(k==2){if(!str(hex))return false;continue;}
            space(); double d{};
            auto r=std::from_chars(src.data(),src.data()+src.size(),d);
            if(r.ec!=std::errc{} || !std::isfinite(d))return false;
            src.remove_prefix(r.ptr-src.data());
            if(k<=1){
                if(d<0||d>2147483647||std::floor(d)!=d)return false;
                (k==0?j.id:j.part)=static_cast<unsigned>(d);
            }else if(k<9){
                if(std::abs(d)>20)return false;
                *motion[k-3]=static_cast<float>(d);
            }else if(d!=0&&d!=1)return false;
        }while(take(','));
        if(!take('}'))return false;
        space();
        return src.empty() && (seen&7)==7 && j.id && mask(j.part) &&
            (j.part?decode(hex,j.ped):hex.empty());
    }
};
#ifdef TEST
static char lastReply[160];
#endif
static void done(unsigned id,const char* why){
    char buf[160];
    std::snprintf(buf,sizeof(buf),"{\"id\":%u,\"ok\":%s,\"why\":\"%s\"}",id,why?"false":"true",why?why:"ok");
#ifdef TEST
    std::snprintf(lastReply,sizeof(lastReply),"%s",buf);
#else
    host.emit_event("control_powers.limb.done",buf,VISE_EVENT_EMIT_EXCLUDE_SELF);
#endif
}
static void VISE_CALL beam(void*,vise_str_view_t,vise_str_view_t json){
    Job j;
    if(!json.data||!Fields{{json.data,json.len}}.parse(j))return;
    if(!game::available){done(j.id,"fault");return;}
    if(!j.part){done(j.id,nullptr);return;}
    if(count>=32){done(j.id,"refused");return;}
    pending[count++]=j;
}
