using System;
using System.IO;
using System.Reflection;
using System.Diagnostics;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Linq;
using Nebulance.IOS;
class SharedEffectsAB{
 static float Pct(List<float> a,double pct){a.Sort();return a[Math.Max(0,Math.Min(a.Count-1,(int)Math.Ceiling(pct*a.Count)-1))];}
 static void Main(string[] a){
 int level=int.Parse(a[0]),seed=int.Parse(a[1]),eventNumber=a.Length>2?int.Parse(a[2]):1;var s=new CoreSession(seed);s.OpenDiagnostic(level,0,"effect-parity-"+level+"-"+seed);
 var game=typeof(CoreSession).GetField("game",BindingFlags.Instance|BindingFlags.NonPublic).GetValue(s);
 var burrow=game.GetType().GetField("BurrowCount1078",BindingFlags.Instance|BindingFlags.NonPublic);
 var input=new FrameInput();var empty=new FrameInput();
 int t=0;void Tick(){float angle=t*0.003f;input.MoveX=MathF.Cos(angle)*.6f;input.MoveY=MathF.Sin(angle)*.6f;
 input.AimX=MathF.Sin(angle*1.7f);input.AimY=MathF.Cos(angle*1.7f);input.Flags=1|8|((t%30)==0?2:0);s.Tick(input,empty);t++;}
 while((int)burrow.GetValue(game)<eventNumber&&t<2400+eventNumber*4000)Tick();
 if((int)burrow.GetValue(game)<eventNumber)throw new Exception("No burrow event");
 var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);byte[] bytes=new byte[4*200000];int[] active=new int[7];long[] fields=new long[7];long alloc=0;
 var samples=new List<float>();var times=new List<float>();long[] duration=new long[7];long gc0=GC.CollectionCount(0),gc1=GC.CollectionCount(1),gc2=GC.CollectionCount(2);
 float[] rows;int n;RenderFrame f;
 void Hash(int idx,int count,float[] v){if(count>0){active[idx]++;fields[idx]+=count;Buffer.BlockCopy(v,0,bytes,0,count*4);}h.AppendData(BitConverter.GetBytes(count));h.AppendData(bytes,0,count*4);}
 for(int i=0;i<570;i++){
  Tick();Tick();float p=(i%4)*.25f;
  s.ReadPresentation(p,null,out f);
  float x=-(f.View0*f.View12+f.View1*f.View13+f.View2*f.View14),y=-(f.View4*f.View12+f.View5*f.View13+f.View6*f.View14),z=-(f.View8*f.View12+f.View9*f.View13+f.View10*f.View14);
  long start=Stopwatch.GetTimestamp(),sum=0,b=GC.GetAllocatedBytesForCurrentThread();
  n=s.RelayLights(p,out rows);sum=Stopwatch.GetTimestamp()-start;duration[0]+=sum;Hash(0,n,rows);
  start=Stopwatch.GetTimestamp();n=s.RelayFrame(p,out rows);long d=Stopwatch.GetTimestamp()-start;sum+=d;duration[1]+=d;Hash(1,n,rows);
  start=Stopwatch.GetTimestamp();n=s.ReadRobotFrame(p,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;duration[2]+=d;Hash(2,n,rows);
  start=Stopwatch.GetTimestamp();n=s.ReadBurrowFrame(p,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;duration[3]+=d;Hash(3,n,rows);
  start=Stopwatch.GetTimestamp();n=s.ReadFractureFrame(p,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;duration[4]+=d;Hash(4,n,rows);
  start=Stopwatch.GetTimestamp();n=s.ReadVortexFrame(p,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;duration[5]+=d;Hash(5,n,rows);
  start=Stopwatch.GetTimestamp();n=s.ReadSearchlightFrame(p,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;duration[6]+=d;Hash(6,n,rows);
  // Relay FX shares ground geometry, include it in the final sequence.
  start=Stopwatch.GetTimestamp();n=s.RelayFxFrame(p,x,y,z,out rows);d=Stopwatch.GetTimestamp()-start;sum+=d;Hash(1,n,rows);
  alloc+=GC.GetAllocatedBytesForCurrentThread()-b;times.Add((float)(sum*1000.0/Stopwatch.Frequency));
 }
 s.Read(out var state);Console.WriteLine($"level={level} seed={seed} ticks={t} mode={state.Mode} lives={state.Lives} shots={state.Shots} pick={state.Pickups} active={string.Join(",",active)} fields={string.Join(",",fields)} sha={Convert.ToHexString(h.GetHashAndReset())} mean_ms={times.Average():F4} p50_ms={Pct(times,.5):F4} p95_ms={Pct(times,.95):F4} p99_ms={Pct(times,.99):F4} alloc_with_hash={alloc} gc={GC.CollectionCount(0)-gc0}/{GC.CollectionCount(1)-gc1}/{GC.CollectionCount(2)-gc2} phases_ms={string.Join(",",duration.Select(v=>(v*1000.0/Stopwatch.Frequency/570).ToString("F4")))}");
 }
}
