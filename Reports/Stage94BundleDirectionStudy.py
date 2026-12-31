from pathlib import Path
import sys
root=Path(sys.argv[1])
p=root/'lab/PortalSurface94.cs'
s=(root/'pc_reference/Shared/Gameplay/PortalSurface897.cs').read_text()
def once(s,a,b):
 assert s.count(a)==1,(a[:120],s.count(a));return s.replace(a,b,1)
# Keep precisely the original arithmetic, share triangle tail.
s=once(s,"   float inverse=1f/determinant;P s=o-a;float u=Dot(s,h)*inverse;",
"""   float inverse=1f/determinant;return TriangleTail94(o,d,a,ab,ac,h,inverse,ref nearest);
  }
  internal static bool TriangleTail94(P o,P d,P a,P ab,P ac,P h,float inverse,ref float nearest){
   P s=o-a;float u=Dot(s,h)*inverse;""")
s=once(s,"  readonly List<Branch> branches=new List<Branch>();",
"""  readonly List<Branch> branches=new List<Branch>();
  // Only lazily allocated for a real MORPH parallel bundle, never for ordinary
  // rays. A generation invalidates on each bundle / pose update.
  struct Direction94 {internal P H;internal float Inverse;internal int Generation;internal bool Parallel;}
  [System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Explicit)]
  struct Bits94{
   [System.Runtime.InteropServices.FieldOffset(0)]internal float F;
   [System.Runtime.InteropServices.FieldOffset(0)]internal int I;
  }
  static int Bits(float v){return new Bits94{F=v}.I;}
  Direction94[] bundleCoefficients94;
  int bundleGeneration94;
  P bundleDirection94;
  bool bundleValid94;
  internal void BeginDirection94(P d){
   if(bundleCoefficients94==null)bundleCoefficients94=new Direction94[order.Length];
   if(bundleGeneration94==int.MaxValue){Array.Clear(bundleCoefficients94,0,bundleCoefficients94.Length);bundleGeneration94=0;}
   bundleGeneration94++;bundleDirection94=d;bundleValid94=true;
  }
  bool Matches94(P d){return bundleValid94&&Bits(d.X)==Bits(bundleDirection94.X)&&Bits(d.Y)==Bits(bundleDirection94.Y)&&Bits(d.Z)==Bits(bundleDirection94.Z);}
  bool BundleTriangle94(int tri,P o,P d,ref float nearest){
   int i=tri*3;P a=Vertex(i),ab=Vertex(i+1)-a,ac=Vertex(i+2)-a;
   ref Direction94 c=ref bundleCoefficients94[tri];
   if(c.Generation!=bundleGeneration94){
    c.H=PortalMath897.Cross(d,ac);float determinant=PortalMath897.Dot(ab,c.H);
    c.Parallel=Math.Abs(determinant)<1e-12f;
    if(!c.Parallel)c.Inverse=1f/determinant;
    c.Generation=bundleGeneration94;
   }
   if(c.Parallel)return false;
   return PortalMath897.TriangleTail94(o,d,a,ab,ac,c.H,c.Inverse,ref nearest);
  }""")
s=once(s,"internal void Refit(float[] vertices){","internal void Refit(float[] vertices){bundleValid94=false;")
s=once(s,"internal void UsePose957(float[] vertices){","internal void UsePose957(float[] vertices){bundleValid94=false;")
s=once(s,"  internal bool Ray(P origin,P direction,ref float nearest){return RayNode(0,origin,direction,ref nearest);}",
"""  internal bool Ray(P origin,P direction,ref float nearest){return RayNode(0,origin,direction,ref nearest,false);}
  internal bool RayBundle94(P o,P d,ref float nearest){return RayNode(0,o,d,ref nearest,Matches94(d));}""")
s=once(s,"  bool RayNode(int node,P o,P d,ref float best){","  bool RayNode(int node,P o,P d,ref float best,bool bundle){")
s=once(s,"hit=RayNode(b.Left,o,d,ref best);return RayNode(b.Right,o,d,ref best)||hit;","hit=RayNode(b.Left,o,d,ref best,bundle);return RayNode(b.Right,o,d,ref best,bundle)||hit;")
s=once(s,"int i=order[k]*3;if(PortalMath897.Triangle(o,d,Vertex(i),Vertex(i+1),Vertex(i+2),ref best))hit=true;",
"int tri=order[k],i=tri*3;if(bundle?BundleTriangle94(tri,o,d,ref best):PortalMath897.Triangle(o,d,Vertex(i),Vertex(i+1),Vertex(i+2),ref best))hit=true;")
p.write_text(s)
# Use original source PC reference unchanged, substitute isolated port compilation unit.
p=root/'lab/build_core_70_recovered.py';s=p.read_text()
s=once(s," elif a in table:"," elif a=='../Shared/Gameplay/PortalSurface897.cs':cmd.append(str(lab/'PortalSurface94.cs'))\n elif a in table:")
p.write_text(s)
p=root/'lab/generate_planet_pose1160.py';s=p.read_text()
s=once(s,"float rayTime1160=float.NaN;","float rayTime1160=float.NaN;")
s=once(s,"entry.Mesh.IntersectsBundle1084(PortalMath897.Point(entry.Inverse,o),PortalMath897.Vector(entry.Inverse,d),PortalMath897.Vector(entry.Inverse,x),PortalMath897.Vector(entry.Inverse,y),2.6f))burrowBundle1160.Add(entry);",
"""entry.Mesh.IntersectsBundle1084(PortalMath897.Point(entry.Inverse,o),PortalMath897.Vector(entry.Inverse,d),PortalMath897.Vector(entry.Inverse,x),PortalMath897.Vector(entry.Inverse,y),2.6f)){
   burrowBundle1160.Add(entry);
   if(assetProfile==AssetProfile.MorphPlanet)entry.Mesh.BeginDirection94(PortalMath897.Vector(entry.Inverse,(axis*-1f)*PlanetModelRadius463));
  }""")
s=once(s,"foreach(var entry in burrowBundle1160)if(entry.Mesh.Ray(PortalMath897.Point(entry.Inverse,o),PortalMath897.Vector(entry.Inverse,d),ref nearest))hit=true;",
"""foreach(var entry in burrowBundle1160){
   IP lo=PortalMath897.Point(entry.Inverse,o),ld=PortalMath897.Vector(entry.Inverse,d);
   if(assetProfile==AssetProfile.MorphPlanet?entry.Mesh.RayBundle94(lo,ld,ref nearest):entry.Mesh.Ray(lo,ld,ref nearest))hit=true;
  }""")
p.write_text(s)
print("Candidate94 source patch applied only to recovered iOS compilation")
