using System.Reflection;using System.Diagnostics;using Asteroidy;using Nebulance.IOS;
static class T{
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 static int Main(){
  var coreType=typeof(CoreSession);var botType=typeof(Game).Assembly.GetType("Asteroidy.BalanceAgent650")!;
  var decide=botType.GetMethod("Decide",F)!;var watch=Stopwatch.StartNew();
  int complete=0,checks=0;
  foreach(int m in Enumerable.Range(1,24)){
   var c=new CoreSession(6500+m);c.ConfigureCampaign(1,0);((Game)coreType.GetField("game",F)!.GetValue(c)!).RunId61=m.ToString("D32");var menu=c.DevFrame1160(0,1,0,0,0,false);int tries=0;while((int)menu[7]!=m&&tries++<26){menu=c.DevFrame1160(0,2,0,250,180,false);}if((int)menu[7]!=m)throw new Exception("DEV mission selection");for(int row=0;row<menu[5];row++){int b=16+8*row;if(menu[b]==7){menu=c.DevFrame1160(0,2,0,900,menu[b+2]+menu[b+4]/2,false);break;}}if(menu[4]!=1||menu[0]!=0)throw new Exception("DEV touch launch");
   var game=(Game)coreType.GetField("game",F)!.GetValue(c)!;
   var bot=Activator.CreateInstance(botType,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic,null,new object[]{6500+m,2},null)!;
   string outcome="TIMEOUT";int count=0;var timer=Stopwatch.StartNew();
   for(int f=0;f<120*420;f++){
    if(game.SummaryActive166){outcome="COMPLETED";break;}
    if(game.Mode==Mode.GameOver||game.Lives<=0){outcome="DEFEAT";break;}
    if(game.Mode!=Mode.Playing){outcome="MODE_"+game.Mode;break;}
    var i=(Input)decide.Invoke(bot,new object[]{game,1f/120})!;
    var relay=game.Relays956.FirstOrDefault(q=>q.Alive&&q.Landed);
    if(relay!=null&&!game.SectorSecured){var delta=(V)typeof(Game).GetMethod("WorldDelta67",F)!.Invoke(game,new object[]{relay.P,game.Ship})!;var sx=(V)typeof(Game).GetMethod("ScreenVector67",F)!.Invoke(game,new object[]{new V(1,0)})!;var sy=(V)typeof(Game).GetMethod("ScreenVector67",F)!.Invoke(game,new object[]{new V(0,1)})!;float len=Math.Max(.001f,delta.Length),ax=(delta.X*sx.X+delta.Y*sx.Y)/len,ay=(delta.X*sy.X+delta.Y*sy.Y)/len,pace=Math.Max(-.5f,Math.Min(1f,(len-125)/90));i.AimX67=ax;i.AimY67=ay;i.MoveX67=ax*pace-ay*.2f;i.MoveY67=ay*pace+ax*.2f;i.Fire=true;}
    var frame=new FrameInput{MoveX=i.MoveX67,MoveY=i.MoveY67,AimX=i.AimX67,AimY=i.AimY67,Flags=(i.Fire?1:0)|(i.AlternateFire?2:0)|(i.Tarcza145?4:0)|(i.PadAimActive297?8:0)|(i.Boost71?32:0)};
    c.Tick(frame,new FrameInput());count++;
    if(f%120==0){
      var hud=c.HudUIFrame(f/120.0);if(hud.Length!=392||hud.Any(v=>!float.IsFinite(v)))throw new Exception("HUD invalid "+m);
      c.Read(out FrameState state);if(state.Level!=m||!float.IsFinite(state.Time))throw new Exception("state invalid");checks+=2;
    }
   }
   if(outcome=="COMPLETED")complete++;
   c.Read(out FrameState end);
   Console.WriteLine($"MISSION_NATIVE_PLAYTHROUGH mission={m} outcome={outcome} ticks={count} time={end.Time:F2} shots={end.Shots} hits={end.Hits} score={end.Score} lives={end.Lives} tokens={end.Tokens} wall={timer.Elapsed}");
  }
  Console.WriteLine($"NATIVE_MISSION_RESULT complete={complete}/24 controls={checks} elapsed={watch.Elapsed} actual touch DEV entry with existing DEV invulnerability, max equipment, real player inputs");
  return complete==24?0:1;
 }
}

