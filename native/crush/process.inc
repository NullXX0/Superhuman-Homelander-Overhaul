static const char* apply(const Job& j,unsigned& pop){
    using namespace vise::natives;
    vise::game::NativeInvoker inv(host);
    auto ped=j.ped;
    auto player=vise::game::Player::local(inv).ped_handle();
    if(!game::available)return "fault";
    if(!player.valid() || player==ped || !inv.call<bool>(ENTITY::DOES_ENTITY_EXIST,ped) ||
        !inv.call<bool>(PED::IS_PED_HUMAN,ped))return "invalid";
    // Both events come through Hit.street, including its child and story-radius checks.
    // The grip can promote regular pedestrians to 6 or 8. A laser hit may already be fatal.
    auto population=inv.try_call<uint32_t>(ENTITY::GET_ENTITY_POPULATION_TYPE,ped);
    if(!population)return "no population";
    pop=*population;
    if(!allowed(pop))return "protected population";
    if(inv.call<bool>(PED::IS_PED_A_PLAYER,ped) || vise::game::Protagonist(inv).get_partner_ped()==ped)return "player or partner";
    if(pop==6||pop==8){
        auto who=inv.call<Handle>(PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX,ped);
        if(who.valid() && inv.call<uint32_t>(PERSCHAR::_GET_PERSCHAR_INFO_HASH,who))return "story";
    }
    game::Pool pool{};
    if(!game::read_pool(pool))return "no pool";
    uint32_t id=game::invalid_ped,by=game::invalid_ped;
    for(uint32_t i=0;i<pool.capacity && (id==game::invalid_ped||by==game::invalid_ped);++i){
        uint32_t pid=0;Handle h{};
        if(!game::pool_id(pool,i,pid) || !game::to_handle(reinterpret_cast<void*>(pool.storage+i*uintptr_t(pool.stride)),h))continue;
        if(h==ped)id=pid;
        if(h==player)by=pid;
    }
    if(id==game::invalid_ped)return "expired";
    const auto rc=game::submit(id,by,mask(j.part),j.push);
    return rc==1?nullptr:rc==0?"refused":rc==-2?"fault":"manager unavailable";
}
static void VISE_CALL process(void*,double){
    if(!count)return;
    Job batch[32];auto n=count;std::memcpy(batch,pending,n*sizeof(Job));count=0;
    for(unsigned i=0;i<n;++i){
        auto& j=batch[i];
        unsigned pop=0;
        auto why=apply(j,pop);
        if(j.part)done(j.id,why);
        else if(!why)accepted(j.ped);
        char line[160];
        std::snprintf(line,sizeof(line),"crush6: %s pop=%u part=%u mask=0x%llx result=%s",j.part?"laser":"grip",pop,j.part,static_cast<unsigned long long>(mask(j.part)),why?why:"accepted");
        host.log(VISE_LOG_INFO,line);
    }
}
