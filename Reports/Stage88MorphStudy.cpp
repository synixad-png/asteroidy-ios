#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <limits>
#include <stdexcept>
#include <vector>
using namespace std;
struct P { float x,y,z; float& operator[](int a){return (&x)[a];} float operator[](int a)const{return (&x)[a];} };
P operator+(P a,P b){return {a.x+b.x,a.y+b.y,a.z+b.z};}
P operator-(P a,P b){return {a.x-b.x,a.y-b.y,a.z-b.z};}
P operator*(P a,float b){return {a.x*b,a.y*b,a.z*b};}
P mn(P a,P b){return {min(a.x,b.x),min(a.y,b.y),min(a.z,b.z)};}
P mx(P a,P b){return {max(a.x,b.x),max(a.y,b.y),max(a.z,b.z)};}
float dot(P a,P b){return a.x*b.x+a.y*b.y+a.z*b.z;}
P cross(P a,P b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
constexpr float INF=numeric_limits<float>::infinity();
struct Ray { P o,d; float limit; };
struct Branch{P low,high;int start,count,left=-1,right=-1;};
struct Mesh {vector<P> base,delta,pose,indlo,indhi,corlo,corhi;vector<float> times,w,bw;vector<int> order;vector<Branch> original,ind,cor;int id,n,m,k;
 P center(int t){return (base[3*t]+base[3*t+1]+base[3*t+2])*(1.f/3);}
 Branch leaf(int start,int count,const vector<P>& lo,const vector<P>& hi,float pad){P l{INF,INF,INF},h{-INF,-INF,-INF};for(int i=start;i<start+count;i++)for(int j=0;j<3;j++){int q=order[i]*3+j;l=mn(l,lo[q]);h=mx(h,hi[q]);}P p{pad,pad,pad};return{l-p,h+p,start,count,-1,-1};}
 int build(int start,int count){int i=original.size();Branch b=leaf(start,count,base,base,1e-5f);original.push_back(b);if(count<=12)return i;P size=b.high-b.low;int a=size.x>=size.y&&size.x>=size.z?0:size.y>=size.z?1:2;float split=(b.low[a]+b.high[a])*.5f;int l=start,r=start+count-1;while(l<=r){if(center(order[l])[a]<split)l++;else swap(order[l],order[r--]);}int q=l-start;if(q<count/8||q>count-count/8)q=count/2;b.left=build(start,q);b.right=build(start+q,count-q);b.count=0;original[i]=b;return i;}
 void refit(vector<Branch>& b,const vector<P>& lo,const vector<P>& hi,float pad){for(int i=(int)b.size()-1;i>=0;i--){auto &v=b[i];if(v.left<0)v=leaf(v.start,v.count,lo,hi,pad);else{v.low=mn(b[v.left].low,b[v.right].low);v.high=mx(b[v.left].high,b[v.right].high);}}}
 void bounds(){vector<float> wl=bw,wh=bw;for(int j=0;j<k;j++)for(int a=0;a<m;a++){wl[a]=min(wl[a],w[j*m+a]);wh[a]=max(wh[a],w[j*m+a]);}
 indlo.resize(n);indhi.resize(n);corlo.resize(n);corhi.resize(n);
 for(int v=0;v<n;v++)for(int a=0;a<3;a++){double l=base[v][a],h=l,mag=abs(l);for(int j=0;j<m;j++){double x=(double)delta[j*n+v][a]*wl[j],y=(double)delta[j*n+v][a]*wh[j];l+=min(x,y);h+=max(x,y);mag+=max(abs(x),abs(y));}double c=INF,d=-INF;for(int key=-1;key<k;key++){double z=base[v][a];for(int j=0;j<m;j++)z+=(double)delta[j*n+v][a]*(key<0?bw[j]:w[key*m+j]);c=min(c,z);d=max(d,z);}double pad=2e-5+16*numeric_limits<float>::epsilon()*mag;indlo[v][a]=l-pad;indhi[v][a]=h+pad;corlo[v][a]=c-pad;corhi[v][a]=d+pad;}
 ind=original;cor=original;refit(ind,indlo,indhi,2e-5f);refit(cor,corlo,corhi,2e-5f);
 }
 void sample(float time){int j=upper_bound(times.begin(),times.end(),time)-times.begin();j=max(1,min(k-1,j));float f=max(0.f,min(1.f,(time-times[j-1])/(times[j]-times[j-1])));vector<float> ww(m);for(int a=0;a<m;a++){float x=w[(j-1)*m+a],y=w[j*m+a];ww[a]=x+(y-x)*f;}pose=base;for(int a=0;a<m;a++)for(int v=0;v<n;v++)pose[v]=pose[v]+delta[a*n+v]*ww[a];}
};
bool axis(float o,float d,float lo,float hi,float&near,float&far){if(abs(d)<1e-12f)return o>=lo&&o<=hi;float a=(lo-o)/d,b=(hi-o)/d;if(a>b)swap(a,b);near=max(near,a);far=min(far,b);return near<=far;}
bool box(const Ray&r,const Branch&b,float best){float near=0,far=best;return axis(r.o.x,r.d.x,b.low.x,b.high.x,near,far)&&axis(r.o.y,r.d.y,b.low.y,b.high.y,near,far)&&axis(r.o.z,r.d.z,b.low.z,b.high.z,near,far);}
bool tri(const Ray&r,P a,P b,P c,float&best){P ab=b-a,ac=c-a,h=cross(r.d,ac);float det=dot(ab,h);if(abs(det)<1e-12f)return false;float inv=1.f/det;P s=r.o-a;float u=dot(s,h)*inv;if(u<-.00001f||u>1.00001f)return false;P q=cross(s,ab);float v=dot(r.d,q)*inv;if(v<-.00001f||u+v>1.00001f)return false;float t=dot(ac,q)*inv;if(t<0||t>=best)return false;best=t;return true;}
struct Count{uint64_t nodes=0,triangles=0,hits=0;};
bool trace(const Mesh&m,const vector<Branch>&b,int i,const Ray&r,float& best,Count&c){++c.nodes;const Branch&v=b[i];if(!box(r,v,best))return false;bool hit=false;if(v.left>=0){hit=trace(m,b,v.left,r,best,c);return trace(m,b,v.right,r,best,c)||hit;}for(int k=v.start;k<v.start+v.count;k++){int q=m.order[k]*3;++c.triangles;if(tri(r,m.pose[q],m.pose[q+1],m.pose[q+2],best))hit=true;}return hit;}
template<class T> void read(ifstream&in,T&v){in.read((char*)&v,sizeof(T));if(!in)throw runtime_error("truncated");}
template<class T> void readv(ifstream&in,vector<T>&v,size_t n){v.resize(n);in.read((char*)v.data(),n*sizeof(T));if(!in)throw runtime_error("truncated vector");}
using Clock=chrono::steady_clock;
double ms(Clock::time_point a,Clock::time_point b){return chrono::duration<double,milli>(b-a).count();}
int main(int argc,char**argv){int nr=argc>1?atoi(argv[1]):75; if(nr<1||nr>75)return 2;static_assert(sizeof(P)==12);ifstream f("morph.bin",ios::binary);uint32_t count;read(f,count);vector<Mesh> meshes(count);uint64_t verts=0,keys=0,boundschecks=0,mismatch=0;auto init=Clock::now();for(auto&m:meshes){read(f,m.id);read(f,m.n);read(f,m.m);read(f,m.k);readv(f,m.base,m.n);readv(f,m.delta,m.n*m.m);readv(f,m.times,m.k);readv(f,m.w,m.k*m.m);readv(f,m.bw,m.m);m.order.resize(m.n/3);for(int i=0;i<m.n/3;i++)m.order[i]=i;m.build(0,m.n/3);m.bounds();verts+=m.n;keys+=m.k;}printf("source nodes=%u vertices=%llu keys=%llu init_ms=%.3f\n",count,(unsigned long long)verts,(unsigned long long)keys,ms(init,Clock::now()));
 // 72 real interpolated source poses spread across each local clip.
 // 75 identical deterministic local rays for each mesh/pose (not a whole-world camera).
 for(int trial=0;trial<3;trial++){double times[3]={},refitms=0;Count stats[3];uint64_t rays=0;for(int frame=0;frame<72;frame++)for(auto&m:meshes){float t=m.times.front()+(m.times.back()-m.times.front())*((frame+.37f)/72.f);m.sample(t);for(int v=0;v<m.n;v++)for(int a=0;a<3;a++){++boundschecks;if(m.pose[v][a]<m.corlo[v][a]||m.pose[v][a]>m.corhi[v][a]||m.pose[v][a]<m.indlo[v][a]||m.pose[v][a]>m.indhi[v][a])throw runtime_error("incomplete swept bound");}
 auto begin=Clock::now();m.refit(m.original,m.pose,m.pose,1e-5f);refitms+=ms(begin,Clock::now());const Branch&root=m.original[0];P p=(root.low+root.high)*.5f,s=(root.high-root.low)*.5f;vector<Ray> input;for(int a=0;a<3;a++)for(int x=0;x<5;x++)for(int y=0;y<5;y++){P o=p,d{0,0,0};o[a]+=s[a]*2+1;d[a]=-1;o[(a+1)%3]+=s[(a+1)%3]*(x-2)*.49f;o[(a+2)%3]+=s[(a+2)%3]*(y-2)*.49f;input.push_back({o,d,s[a]*4+2});}
 array<array<float,75>,3> distances;array<array<bool,75>,3> hits;const vector<Branch>* modes[]={&m.original,&m.ind,&m.cor};for(int v=0;v<3;v++){int mode=(trial+v)%3;auto st=Clock::now();for(int i=0;i<nr;i++){int q=(i*75)/nr;float best=input[q].limit;bool h=trace(m,*modes[mode],0,input[q],best,stats[mode]);stats[mode].hits+=h;distances[mode][i]=best;hits[mode][i]=h;}times[mode]+=ms(st,Clock::now());}for(int i=0;i<nr;i++)for(int q=1;q<3;q++)if(hits[0][i]!=hits[q][i]||memcmp(&distances[0][i],&distances[q][i],sizeof(float)))++mismatch;rays+=nr;}
 printf("trial=%d rays=%llu refit_ms=%.3f mismatch_total=%llu\n",trial,(unsigned long long)rays,refitms,(unsigned long long)mismatch);for(int j=0;j<3;j++)printf("mode=%d ray_ms=%.3f total_ms=%.3f nodes=%llu triangles=%llu hits=%llu\n",j,times[j],times[j]+(j==0?refitms:0),(unsigned long long)stats[j].nodes,(unsigned long long)stats[j].triangles,(unsigned long long)stats[j].hits);}
printf("bound_components_checked=%llu mismatch_total=%llu\n",(unsigned long long)boundschecks,(unsigned long long)mismatch);return mismatch?1:0;}
