using System;using System.Linq;using System.Reflection;using System.Diagnostics;using System.Collections.Generic;using System.Security.Cryptography;using Asteroidy;
class T{
 const BindingFlags F=BindingFlags.Instance|BindingFlags.NonPublic|BindingFlags.Public;
 const BindingFlags S=BindingFlags.Static|BindingFlags.NonPublic|BindingFlags.Public;
 static double Ms(long t)=>t*1000.0/Stopwatch.Frequency;
 static double Pct(List<double>a,double q){var b=a.OrderBy(x=>x).ToArray();return b[Math.Min(b.Length-1,(int)Math.Ceiling(q*b.Length)-1)];}
 static int Main(string[]args){
  int level=int.Parse(args[0]);bool compare=args.Length>1&&args[1]=="compare";
  var gt=typeof(Game).Assembly.GetType("Nebulance.IOS.GroundRay1160")!;
  var g=Activator.CreateInstance(gt,F,null,new object[]{level},null)!;
  var prepare=gt.GetMethod("Prepare",F)!.CreateDelegate<Action<float>>(g);
  var setScale=gt.GetMethod("SetPlanetScale",F)!.CreateDelegate<Action<float>>(g);
  var setWeather=gt.GetMethod("SetWeatherAnimated",F)!.CreateDelegate<Action<bool>>(g);
  var scaleProp=gt.GetProperty("Scale",F)!;var support=gt.GetMethod("RelaySupport957",F)!;
  var foots=(float[][])gt.GetField("RelayFoot957",S)!.GetValue(null)!;
  var model=gt.GetField("model",F)!.GetValue(g)!;var t=model.GetType();
  var begin=t.GetMethod("BeginSurfaceRayBundle99",F);var ray=t.GetMethod("RayGround1160",F)!;var bundle=t.GetMethod("RayBurrowBundle1084",F)!;
  if(compare&&begin==null)throw new Exception("candidate method missing");
  var pt=ray.GetParameters()[0].ParameterType;var sphere=typeof(Game).Assembly.GetType("Asteroidy.Sphere67")!;
  var normal=sphere.GetMethod("Normal",S,null,new[]{typeof(V)},null)!;
  var basis=sphere.GetMethod("Basis",S)!;var cross=sphere.GetMethod("Cross",S,null,new[]{pt,pt},null)!;
  var plus=pt.GetMethod("op_Addition",S,null,new[]{pt,pt},null)!;
  var times=pt.GetMethod("op_Multiply",S,null,new[]{pt,typeof(float)},null)!;
  var unit=pt.GetProperty("Unit",F)!;
  object Add(object a,object b)=>plus.Invoke(null,new[]{a,b})!;
  object Mul(object a,float b)=>times.Invoke(null,new object[]{a,b})!;
  using var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);List<double> native=new(),raytime=new();int hits=0,rays=0,rayHits=0,groups=0,changed=0;
  long allocStart=GC.GetAllocatedBytesForCurrentThread();
  for(int f=0;f<180;f++){
   if(f%60==0)setScale(f==0?.65f:f==60?1f:1.35f);
   if(f==120)setWeather(false);
   float seconds=f>=120?0:f*.071f+.013f;
   long start=Stopwatch.GetTimestamp();prepare(seconds);native.Add(Ms(Stopwatch.GetTimestamp()-start));float scale=(float)scaleProp.GetValue(g)!;
   for(int k=0;k<8;k++){
    // Actual source coordinates, seam/poles represented explicitly.
    float x=(k==0?0:k==1?1279.99f:(float)((f*71.43+k*181.3)%1280));
    float y=(k==2?.0001f:k==3?719.999f:(float)((f*47.13+k*113.4)%720));
    V location=new V(x,y);int tier=(f+k)%6;
    object[] args2={location,tier,scale,0f};start=Stopwatch.GetTimestamp();
    bool hit=(bool)support.Invoke(g,args2)!;raytime.Add(Ms(Stopwatch.GetTimestamp()-start));
    h.AppendData(new byte[]{(byte)(hit?1:0)});h.AppendData(BitConverter.GetBytes((float)args2[3]));hits+=hit?1:0;
    if(compare){
     object n=normal.Invoke(null,new object[]{location})!;object[] axes={location,Activator.CreateInstance(pt)!,Activator.CreateInstance(pt)!};basis.Invoke(null,axes);
     object east=axes[1],z=unit.GetValue(cross.Invoke(null,new[]{east,n}))!;
     float[] foot=foots[tier];float extent=foot.Max(v=>Math.Abs(v))*(5f/scale)+.005f;
     groups+=(int)begin!.Invoke(model,new[]{n,east,z,(object)extent,3f,3.01f})!;
     for(int i=-1;i<foot.Length/2;i++){
      int next=i<0?0:(i+1)%(foot.Length/2),samples=i<0?1:4;
      for(int j=0;j<samples;j++){
       float u=i<0?0:foot[i*2],v=i<0?0:foot[i*2+1];
       if(j==1||j==3){u=(u+foot[next*2])*.5f;v=(v+foot[next*2+1])*.5f;}
       if(j>=2){u*=.5f;v*=.5f;}
       object cast=Add(Mul(n,3f),Mul(Add(Mul(east,u),Mul(z,v)),5f/scale)),dir=Mul(n,-1f);
       object[] original={cast,dir,3f},candidate={cast,dir,3f,level<=8};
       bool a=(bool)ray.Invoke(model,original)!,b=(bool)bundle.Invoke(model,candidate)!;
       if(a!=b||BitConverter.SingleToInt32Bits((float)original[2])!=BitConverter.SingleToInt32Bits((float)candidate[2]))changed++;
       rays++;rayHits+=a?1:0;
      }
     }
    }
   }
  }
  Console.WriteLine($"level={level} compare={compare} poses={native.Count} sites={raytime.Count} hits={hits} sha={Convert.ToHexString(h.GetHashAndReset())} prep_p50_ms={Pct(native,.5):F6} support_p50_ms={Pct(raytime,.5):F6} support_p95_ms={Pct(raytime,.95):F6} support_mean_ms={raytime.Average():F6} rays={rays} ray_hits={rayHits} mismatches={changed} bundle_candidates={groups} managed_alloc={GC.GetAllocatedBytesForCurrentThread()-allocStart}");
  return changed==0?0:1;
 }
}
