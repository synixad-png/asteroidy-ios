using System;using System.IO;using System.Linq;using System.Reflection;using System.Diagnostics;using System.Collections.Generic;using System.Numerics;using System.Security.Cryptography;using Asteroidy;
class MorphGroundExact{
 const BindingFlags F=BindingFlags.Instance|BindingFlags.NonPublic|BindingFlags.Public;
 static double Ms(long t)=>t*1000.0/Stopwatch.Frequency;
 static double Pct(List<double>a,double q){var b=a.OrderBy(x=>x).ToArray();return b[Math.Min(b.Length-1,(int)Math.Ceiling(q*b.Length)-1)];}
 static void Main(string[]a){
  var pose=new PlanetPose1160(10,File.ReadAllBytes(a[0]),true);var t=pose.GetType();var prepare=t.GetMethod("PrepareGroundRay1160",F).CreateDelegate<Func<float,bool>>(pose);
  var begin=t.GetMethod("BeginBurrowRayBundle1084",F);var ray=t.GetMethod("RayBurrowBundle1084",F);var p=begin.GetParameters()[0].ParameterType;
  object P(Vector3 x)=>Activator.CreateInstance(p,new object[]{x.X,x.Y,x.Z});
  var nodes=(Array)t.GetField("nodes",F).GetValue(pose);float[][] weights=nodes.Cast<object>().Select(n=>(float[])n.GetType().GetField("BaseWeights439",F).GetValue(n)).Where(w=>w!=null).ToArray();
  if(weights.Any(w=>w.Any(x=>x!=0)))throw new Exception("MORPH authored bind nonzero");
  using var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);List<double> native=new(),raytime=new(),bundleTime=new();long allocStart=GC.GetAllocatedBytesForCurrentThread();int hits=0,rays=0,groups=0,custom=0;
  bool fixture=a.Length>1&&a[1]=="custom";float[] first=weights[0];
  for(int f=0;f<360;f++){
   if(fixture&&f==120)first[0]=.31f; if(fixture&&f==240)first[0]=0;
   if(fixture&&f>=120&&f<240)custom++;
   float seconds=f*.047f+.013f;
   long start=Stopwatch.GetTimestamp();if(!prepare(seconds))throw new Exception("no geometry");native.Add(Ms(Stopwatch.GetTimestamp()-start));
   float angle=f*.191f,z=(float)Math.Sin(f*.127f)*.85f;
   var axis=Vector3.Normalize(new Vector3((float)Math.Cos(angle),z,(float)Math.Sin(angle)));
   var right=Vector3.Normalize(Vector3.Cross(axis,Vector3.UnitY));var up=Vector3.Normalize(Vector3.Cross(axis,right));
   const float radius=144.19674f,extent=(7*4.2f+.01f)/radius;
   long bundleStart=Stopwatch.GetTimestamp();
   groups+=(int)begin.Invoke(pose,new object[]{P(axis),P(right),P(up),extent,false});
   for(int y=-2;y<=2;y++)for(int x=-7;x<=7;x++){
    var lateral=(right*x+up*y)*(4.2f/radius);
    object[] args={P(axis*2.6f+lateral),P(-axis),2.6f,false};
    start=Stopwatch.GetTimestamp();bool hit=(bool)ray.Invoke(pose,args);raytime.Add(Ms(Stopwatch.GetTimestamp()-start));
    var nearest=(float)args[2];h.AppendData(new byte[]{(byte)(hit?1:0)});h.AppendData(BitConverter.GetBytes(nearest));hits+=hit?1:0;rays++;
   }
   bundleTime.Add(Ms(Stopwatch.GetTimestamp()-bundleStart));
  }
  Console.WriteLine($"fixture={fixture} poses={native.Count} weighted_nodes={weights.Length} custom_poses={custom} rays={rays} hits={hits} bundle_candidates={groups} sha={Convert.ToHexString(h.GetHashAndReset())} prep_mean_ms={native.Average():F6} prep_p50_ms={Pct(native,.5):F6} prep_p95_ms={Pct(native,.95):F6} ray_mean_ms={raytime.Average():F6} bundle_p50_ms={Pct(bundleTime,.5):F6} bundle_p95_ms={Pct(bundleTime,.95):F6} bundle_mean_ms={bundleTime.Average():F6} managed_alloc={GC.GetAllocatedBytesForCurrentThread()-allocStart}");
 }
}
