struct Point{float x,y,z,w;};
static_assert(sizeof(Point)==16);
// The game's edge table at 0x667c070. Each group contains four pairs.
constexpr unsigned char pairs[][2]={
 {0,1},{2,3},{4,5},{6,7},{0,2},{1,3},{4,6},{5,7},
 {0,4},{1,5},{2,6},{3,7},{0,3},{1,2},{4,7},{5,6},
 {0,5},{1,4},{2,7},{3,6},{0,6},{1,7},{2,4},{3,5},
 {0,7},{1,6},{2,5},{3,4}};
static float sq(float x){return x*x;}
static float dist2(Point a,Point b){return sq(a.x-b.x)+sq(a.y-b.y)+sq(a.z-b.z);}
static bool pointOK(Point a){return std::abs(a.x)<100&&std::abs(a.y)<100&&std::abs(a.z)<100;}
struct Shape{
 float loY=100,hiY=-100,loZ=100,hiZ=-100;
 void add(Point a){loY=std::min(loY,a.y);hiY=std::max(hiY,a.y);loZ=std::min(loZ,a.z);hiZ=std::max(hiZ,a.z);}
 Point fold(Point p,float fraction)const{
  float mid=(loY+hiY)*.5f;
  float y=p.y-mid, z=p.z-loZ;
  // V11: 1.5 times the old overall contraction. Redistribute the gradient
  // rather than multiplying the old curve (which would invert the roof).
  // Smallest remaining local slope at full hold is 0.065, on both axes.
  float end=y/std::max(.01f,.5f*(hiY-loY)),top=z/std::max(.01f,hiZ-loZ);
  return {p.x*(1-.3525f*fraction),mid+y*(1-fraction*(.355f+.290f*std::abs(end))),
          loZ+z*(1-fraction*(.535f+.200f*top)),p.w};
 }
};
