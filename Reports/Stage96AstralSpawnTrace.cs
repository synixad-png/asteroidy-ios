using System.Reflection;using System.Diagnostics;using Asteroidy;using Nebulance.IOS;
static class T{
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 static int Main(){
  var coreType=typeof(CoreSession);var botType=typeof(Game).Assembly.GetType("Asteroidy.BalanceAgent650")!;
  var decide=botType.GetMethod("Decide",F)!;var watch=Stopwatch.StartNew();
  int complete=0,checks=0;
  var perf=typeof(Game).Assembly.GetType("Asteroidy.PerfDetail801")!;
  var current=perf.GetField("Current",BindingFlags.Static|BindingFlags.NonPublic)!;
  var names=(string[])perf.GetField("Names",BindingFlags.Static|BindingFlags.NonPublic)!.GetValue(null)!;
  var drain=perf.GetMethod("Drain",F)!;
  double Ms(long t)=>t*1000.0/Stopwatch.Frequency;
  foreach(int m in new[]{20}){
   var c=new CoreSession(6500+m);c.ConfigureCampaign(1,0);((Game)coreType.GetField("game",F)!.GetValue(c)!).RunId61=m.ToString("D32");var menu=c.DevFrame1160(0,1,0,0,0,false);int tries=0;while((int)menu[7]!=m&&tries++<26){menu=c.DevFrame1160(0,2,0,250,180,false);}if((int)menu[7]!=m)throw new Exception("DEV mission selection");for(int row=0;row<menu[5];row++){int b=16+8*row;if(menu[b]==7){menu=c.DevFrame1160(0,2,0,900,menu[b+2]+menu[b+4]/2,false);break;}}if(menu[4]!=1||menu[0]!=0)throw new Exception("DEV touch launch");
   var game=(Game)coreType.GetField("game",F)!.GetValue(c)!;
   long preloadStart=Stopwatch.GetTimestamp();
   Array mesh=c.BossGalleryAsset(0),idx=c.BossGalleryAsset(1);
   Console.WriteLine($"ASTRAL_MISSION_LOAD mesh={mesh.Length} indices={idx.Length} ms={Ms(Stopwatch.GetTimestamp()-preloadStart):F6}");
   var bot=Activator.CreateInstance(botType,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic,null,new object[]{6500+m,2},null)!;
   string outcome="TIMEOUT";int count=0;var timer=Stopwatch.StartNew();
   var detail=Activator.CreateInstance(perf,true)!;current.SetValue(null,detail);
   var scopeTicks=(long[])perf.GetField("ticks",F)!.GetValue(detail)!;
   var scopeCalls=(int[])perf.GetField("calls",F)!.GetValue(detail)!;
   long[] tickTimes=new long[120*420];long alloc=0;int maxRocks=0,maxBullets=0,maxItems=0,maxEnemyShots=0;
   long startGC0=GC.CollectionCount(0),startGC1=GC.CollectionCount(1),startGC2=GC.CollectionCount(2);
   for(int f=0;f<120*420;f++){
    if(game.SummaryActive166){outcome="COMPLETED";break;}
    if(game.Mode==Mode.GameOver||game.Lives<=0){outcome="DEFEAT";break;}
    if(game.Mode!=Mode.Playing){outcome="MODE_"+game.Mode;break;}
    var i=(Input)decide.Invoke(bot,new object[]{game,1f/120})!;
    var relay=game.Relays956.FirstOrDefault(q=>q.Alive&&q.Landed);
    if(relay!=null&&!game.SectorSecured){var delta=(V)typeof(Game).GetMethod("WorldDelta67",F)!.Invoke(game,new object[]{relay.P,game.Ship})!;var sx=(V)typeof(Game).GetMethod("ScreenVector67",F)!.Invoke(game,new object[]{new V(1,0)})!;var sy=(V)typeof(Game).GetMethod("ScreenVector67",F)!.Invoke(game,new object[]{new V(0,1)})!;float len=Math.Max(.001f,delta.Length),ax=(delta.X*sx.X+delta.Y*sx.Y)/len,ay=(delta.X*sy.X+delta.Y*sy.Y)/len,pace=Math.Max(-.5f,Math.Min(1f,(len-125)/90));i.AimX67=ax;i.AimY67=ay;i.MoveX67=ax*pace-ay*.2f;i.MoveY67=ay*pace+ax*.2f;i.Fire=true;}
    var frame=new FrameInput{MoveX=i.MoveX67,MoveY=i.MoveY67,AimX=i.AimX67,AimY=i.AimY67,Flags=(i.Fire?1:0)|(i.AlternateFire?2:0)|(i.Tarcza145?4:0)|(i.PadAimActive297?8:0)|(i.Boost71?32:0)};
    c.Read(out FrameState prev);
    Array.Clear(scopeTicks,0,scopeTicks.Length);Array.Clear(scopeCalls,0,scopeCalls.Length);
    long before=GC.GetAllocatedBytesForCurrentThread(),start=Stopwatch.GetTimestamp();
    c.Tick(frame,new FrameInput());long elapsed=Stopwatch.GetTimestamp()-start;tickTimes[count]=elapsed;long a=GC.GetAllocatedBytesForCurrentThread()-before;alloc+=a;count++;
    c.Read(out FrameState after);
    if((prev.BossActive==0&&after.BossActive!=0)||Ms(elapsed)>3){
     Console.WriteLine($"ASTRAL_TICK tick={count} time={after.Time:F4} ms={Ms(elapsed):F6} alloc={a} pre_boss={prev.BossActive} post_boss={after.BossActive} hp={after.BossHealth} rocks={after.Rocks} bullets={after.Bullets} items={after.Pickups}");
     for(int q=0;q<scopeTicks.Length;q++)if(scopeCalls[q]!=0)Console.WriteLine($"ASTRAL_SPIKE_SCOPE tick={count} name={names[q]} ms={Ms(scopeTicks[q]):F6}");
    }
    maxRocks=Math.Max(maxRocks,game.Rocks.Count);maxBullets=Math.Max(maxBullets,game.Bullets.Count);
    maxItems=Math.Max(maxItems,game.Pickups.Count);maxEnemyShots=Math.Max(maxEnemyShots,game.EnemyShots71.Count+game.BossProjectiles.Count);
    if(f%120==0){
      var hud=c.HudUIFrame(f/120.0);if(hud.Length!=392||hud.Any(v=>!float.IsFinite(v)))throw new Exception("HUD invalid "+m);
      c.Read(out FrameState state);if(state.Level!=m||!float.IsFinite(state.Time))throw new Exception("state invalid");checks+=2;
    }
   }
   current.SetValue(null,null);
   Array.Sort(tickTimes,0,count);
   long Percentile(double q)=>tickTimes[Math.Max(0,Math.Min(count-1,(int)Math.Ceiling(q*count)-1))];
   double sum=tickTimes.Take(count).Sum(v=>(double)v);
   Console.WriteLine($"NATIVE_TICK_PROFILE mission={m} ticks={count} mean_ms={sum/count*1000.0/Stopwatch.Frequency:F6} p50_ms={Ms(Percentile(.50)):F6} p95_ms={Ms(Percentile(.95)):F6} p99_ms={Ms(Percentile(.99)):F6} max_ms={Ms(tickTimes[count-1]):F6} tick_alloc={alloc} gc={GC.CollectionCount(0)-startGC0}/{GC.CollectionCount(1)-startGC1}/{GC.CollectionCount(2)-startGC2} max_rocks={maxRocks} max_bullets={maxBullets} max_pickups={maxItems} max_enemyshots={maxEnemyShots}");
   Action<int,long,int> report=(i,t,calls)=>Console.WriteLine($"NATIVE_TICK_SCOPE mission={m} name={names[i]} calls={calls} total_ms={Ms(t):F6} per_tick_ms={Ms(t)/count:F6}");
   drain.Invoke(detail,new object[]{report});
   if(outcome=="COMPLETED")complete++;
   c.Read(out FrameState end);
   Console.WriteLine($"MISSION_NATIVE_PLAYTHROUGH mission={m} outcome={outcome} ticks={count} time={end.Time:F2} shots={end.Shots} hits={end.Hits} score={end.Score} lives={end.Lives} tokens={end.Tokens} wall={timer.Elapsed}");
  }
  Console.WriteLine($"NATIVE_MISSION_RESULT complete={complete}/1 controls={checks} elapsed={watch.Elapsed} actual touch DEV entry with existing DEV invulnerability, max equipment, real player inputs");
  return complete==1?0:1;
 }
}

