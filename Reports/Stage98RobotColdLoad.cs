using System;using System.Linq;using System.Reflection;using System.Diagnostics;using System.Collections.Generic;using System.Security.Cryptography;using Asteroidy;using Nebulance.IOS;
static class T{
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 delegate int Getter(float phase,out float[] rows);
 static int Main(string[] args){
  int level=int.Parse(args[0]),seed=int.Parse(args[1]);bool prewarm=args.Length>2&&args[2]=="prewarm";int difficulty=args.Length>3?int.Parse(args[3]):0;
  var c=new CoreSession(seed);c.ConfigureCampaign(1,difficulty);var field=typeof(CoreSession).GetField("game",F)!;((Game)field.GetValue(c)!).RunId61=level.ToString("D32");
  var menu=c.DevFrame1160(0,1,0,0,0,false);int tries=0;
  while((int)menu[7]!=level&&tries++<26)menu=c.DevFrame1160(0,2,0,250,180,false);
  if((int)menu[7]!=level)throw new Exception("DEV mission selection");
  for(int row=0;row<menu[5];row++){int b=16+8*row;if(menu[b]==7){menu=c.DevFrame1160(0,2,0,900,menu[b+2]+menu[b+4]/2,false);break;}}
  if(menu[4]!=1||menu[0]!=0)throw new Exception("DEV touch launch");
  var game=(Game)field.GetValue(c)!;
  var botType=typeof(Game).Assembly.GetType("Asteroidy.BalanceAgent650")!;var decide=botType.GetMethod("Decide",F)!;
  var bot=Activator.CreateInstance(botType,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic,null,new object[]{seed,2},null)!;
  var worldDelta=typeof(Game).GetMethod("WorldDelta67",F)!;var screenVector=typeof(Game).GetMethod("ScreenVector67",F)!;
  double Ms(long t)=>t*1000.0/Stopwatch.Frequency;
  // Same actual fracture asset preparation already performed by the current
  // NP1160CombatPass/NP1160FractureMetal before any live render.
  long assetA=GC.GetAllocatedBytesForCurrentThread(),assetT=Stopwatch.GetTimestamp();
  for(int j=0;j<3;j++)_ = c.FractureAsset(0,j);
  int tier=Math.Min(5,Math.Max(0,(level-1)/4)),r=1+2*(level>=17&&level<=20?4:level>=13&&level<=16?3:level>=9&&level<=12?2:level>=5&&level<=8?1:0);
  _=c.FractureAsset(r,0);_=c.FractureAsset(r+1,0);_=c.FractureAsset(32+tier,0);
  if(level==24){_=c.FractureAsset(30,0);_=c.FractureAsset(31,0);}
  else if(level%4==0&&level<24)_=c.FractureAsset(20+tier,0);
  Console.WriteLine($"FRACTURE_LOAD level={level} ms={Ms(Stopwatch.GetTimestamp()-assetT):F6} alloc={GC.GetAllocatedBytesForCurrentThread()-assetA}");
  if(prewarm){
   long b=GC.GetAllocatedBytesForCurrentThread(),t=Stopwatch.GetTimestamp();
   int n=c.ReadRobotFrame(1,out _);
   bool ready=typeof(CoreSession).GetField("robotPose1160",F)!.GetValue(c)!=null;
   Console.WriteLine($"PREWARM level={level} count={n} ready={ready} ms={Ms(Stopwatch.GetTimestamp()-t):F6} alloc={GC.GetAllocatedBytesForCurrentThread()-b}");
  }
  string[] names={"relay","robot","relayfx","relaylights"};
  var getters=new Getter[]{c.RelayFrame,c.ReadRobotFrame};
  var times=names.Select(_=>new List<double>(4096)).ToArray();
  var active=names.Select(_=>new List<double>(4096)).ToArray();
  long[] alloc=new long[names.Length],fields=new long[names.Length];
  int[] peak=new int[names.Length];int ticks=0,frames=0;
  using var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);byte[] bytes=new byte[4*200000];byte[] counts=new byte[4];
  void Record(int k,int n,float[] rows,long t,long b){
   double ms=Ms(Stopwatch.GetTimestamp()-t);long a=GC.GetAllocatedBytesForCurrentThread()-b;times[k].Add(ms);alloc[k]+=a;fields[k]+=n;peak[k]=Math.Max(peak[k],n);
   if(n>0){
    if(active[k].Count==0)Console.WriteLine($"FIRST_ACTIVE level={level} phase={names[k]} tick={ticks} ms={ms:F6} alloc={a} floats={n}");
    active[k].Add(ms);Buffer.BlockCopy(rows,0,bytes,0,n*4);
   }
   if(ms>=10)Console.WriteLine($"SLOW_FRAME level={level} phase={names[k]} tick={ticks} ms={ms:F6} alloc={a} floats={n}");
   counts[0]=(byte)n;counts[1]=(byte)(n>>8);counts[2]=(byte)(n>>16);counts[3]=(byte)(n>>24);
   h.AppendData(counts);if(n>0)h.AppendData(bytes,0,n*4);
  }
  for(int f=0;f<120*70;f++){
   if(game.SummaryActive166||game.Mode!=Mode.Playing||game.Lives<=0)break;
   var i=(Input)decide.Invoke(bot,new object[]{game,1f/120})!;
   var relay=game.Relays956.FirstOrDefault(q=>q.Alive&&q.Landed);
   if(relay!=null&&!game.SectorSecured){var delta=(V)worldDelta.Invoke(game,new object[]{relay.P,game.Ship})!;var sx=(V)screenVector.Invoke(game,new object[]{new V(1,0)})!;var sy=(V)screenVector.Invoke(game,new object[]{new V(0,1)})!;float len=Math.Max(.001f,delta.Length),ax=(delta.X*sx.X+delta.Y*sx.Y)/len,ay=(delta.X*sy.X+delta.Y*sy.Y)/len,pace=Math.Max(-.5f,Math.Min(1f,(len-125)/90));i.AimX67=ax;i.AimY67=ay;i.MoveX67=ax*pace-ay*.2f;i.MoveY67=ay*pace+ax*.2f;i.Fire=true;}
   var input=new FrameInput{MoveX=i.MoveX67,MoveY=i.MoveY67,AimX=i.AimX67,AimY=i.AimY67,Flags=(i.Fire?1:0)|(i.AlternateFire?2:0)|(i.Tarcza145?4:0)|(i.PadAimActive297?8:0)|(i.Boost71?32:0)};
   c.Tick(input,new FrameInput());ticks++;
   if(f%2!=1)continue;
   frames++;float p=(frames%4)*.25f;c.ReadPresentation(p,null,out RenderFrame view);
   float x=-(view.View0*view.View12+view.View1*view.View13+view.View2*view.View14),y=-(view.View4*view.View12+view.View5*view.View13+view.View6*view.View14),z=-(view.View8*view.View12+view.View9*view.View13+view.View10*view.View14);
   for(int k=0;k<4;k++){
    long b=GC.GetAllocatedBytesForCurrentThread(),t=Stopwatch.GetTimestamp();
    float[] rows;int n=k==2?c.RelayFxFrame(p,x,y,z,out rows):k==3?c.RelayLights(p,out rows):getters[k](p,out rows);
    Record(k,n,rows,t,b);
   }
   // Stop after at least two seconds of actual active regular renderer packets
   // and sufficient samples, without extending artificial combat states.
   if(frames>=570&&active[0].Count>=120&&active[1].Count>=120)break;
  }
  double Pct(List<double> v,double q){if(v.Count==0)return 0;v.Sort();return v[Math.Min(v.Count-1,(int)Math.Ceiling(q*v.Count)-1)];}
  for(int k=0;k<4;k++)Console.WriteLine($"PROFILE level={level} seed={seed} phase={names[k]} frames={frames} active={active[k].Count} fields={fields[k]} peak={peak[k]} alloc={alloc[k]} all_mean={times[k].Average():F6} all_p50={Pct(times[k],.50):F6} all_p95={Pct(times[k],.95):F6} active_p50={Pct(active[k],.50):F6} active_p95={Pct(active[k],.95):F6} max={times[k].Max():F6}");
  c.Read(out FrameState end);Console.WriteLine($"RESULT level={level} seed={seed} ticks={ticks} frames={frames} mode={end.Mode} score={end.Score} hits={end.Hits} shots={end.Shots} lives={end.Lives} pickups={end.Pickups} sha={Convert.ToHexString(h.GetHashAndReset())}");return 0;
 }
}
