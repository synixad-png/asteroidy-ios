using System;using System.Linq;using System.Reflection;using System.Diagnostics;using System.Collections.Generic;using System.Numerics;using System.Security.Cryptography;using Asteroidy;
class AetherGroundExact{
 const BindingFlags F=BindingFlags.Instance|BindingFlags.NonPublic|BindingFlags.Public;
 static double Ms(long t)=>t*1000.0/Stopwatch.Frequency;
 static double Pct(List<double>a,double q){var b=a.OrderBy(x=>x).ToArray();return b[Math.Min(b.Length-1,(int)Math.Ceiling(q*b.Length)-1)];}
 static void Main(){
  var t=typeof(PlanetPose1160).Assembly.GetType("Nebulance.IOS.GroundRay1160");var g=Activator.CreateInstance(t,F,null,new object[]{21},null);
  var prepare=t.GetMethod("Prepare",F).CreateDelegate<Action<float>>(g);
  var ray=t.GetMethod("Ray",F);var p=ray.GetParameters()[0].ParameterType;object P(Vector3 x)=>Activator.CreateInstance(p,new object[]{x.X,x.Y,x.Z});
  var posed=(float[])t.GetField("aetherPose",F).GetValue(g);
  var unique=t.GetField("aetherDirections",F)?.GetValue(g) as Array;
  using var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);List<double> native=new(),raytime=new();int hits=0,rays=0;
  byte[] bytes=new byte[posed.Length*4];
  for(int f=0;f<360;f++){
   float seconds=f*.047f+.013f;
   long start=Stopwatch.GetTimestamp();prepare(seconds);native.Add(Ms(Stopwatch.GetTimestamp()-start));
   Buffer.BlockCopy(posed,0,bytes,0,bytes.Length);h.AppendData(bytes);
   float angle=f*.191f,z=(float)Math.Sin(f*.127f)*.85f;
   var axis=Vector3.Normalize(new Vector3((float)Math.Cos(angle),z,(float)Math.Sin(angle)));
   var right=Vector3.Normalize(Vector3.Cross(axis,Vector3.UnitY));var up=Vector3.Normalize(Vector3.Cross(axis,right));
   const float radius=144.19674f;
   for(int y=-2;y<=2;y++)for(int x=-7;x<=7;x++){
    var lateral=(right*x+up*y)*(4.2f/radius);
    object[] args={P(axis*2.6f+lateral),P(-axis),2.6f};
    start=Stopwatch.GetTimestamp();bool hit=(bool)ray.Invoke(g,args);raytime.Add(Ms(Stopwatch.GetTimestamp()-start));
    var nearest=(float)args[2];h.AppendData(new byte[]{(byte)(hit?1:0)});h.AppendData(BitConverter.GetBytes(nearest));hits+=hit?1:0;rays++;
   }
  }
  Console.WriteLine($"poses={native.Count} corners={posed.Length/3} unique={unique?.Length??-1} position_floats={posed.Length*360} rays={rays} hits={hits} sha={Convert.ToHexString(h.GetHashAndReset())} prep_mean_ms={native.Average():F6} prep_p50_ms={Pct(native,.5):F6} prep_p95_ms={Pct(native,.95):F6} ray_mean_ms={raytime.Average():F6}");
 }
}
