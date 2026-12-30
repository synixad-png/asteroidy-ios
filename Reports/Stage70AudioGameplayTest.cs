using System.Reflection;using System.Diagnostics;using System.Runtime.InteropServices;using Asteroidy;using Nebulance.IOS;
static class AudioGame{
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 static int Main(string[] args){
  int mission=int.Parse(args[0]);bool lance=args.Length<2||args[1]!="primary";var c=new CoreSession(77100+mission);c.ConfigureCampaign(1,1);
  float[] Step(int action=0,int key=0,float x=0,float y=0)=>c.DevFrame1160(0,action,key,x,y,false);
  float[] Sel(int id){var f=Step();for(int i=0;i<f[5];i++){int b=16+8*i;if((int)f[b]==id)return Step(2,x:f[b+1]+f[b+3]-100,y:f[b+2]+f[b+4]/2);}throw new Exception("unknown DEV row");}
  Step(1);int loop=0;while(Step()[7]!=mission&&loop++<25)Sel(0);if(Step()[7]!=mission)throw new Exception("DEV mission select");
  if(lance){Sel(6);Sel(6);}var launched=Sel(7);if(launched[4]!=1)throw new Exception("DEV launch");
  var g=(Game)typeof(CoreSession).GetField("game",F)!.GetValue(c)!;
  var bt=typeof(Game).Assembly.GetType("Asteroidy.BalanceAgent650")!;var bot=Activator.CreateInstance(bt,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic,null,new object[]{77100+mission,2},null)!;var decide=bt.GetMethod("Decide",F)!;
  var audio=new NativeAudio1160(.45f,1f);audio.EnablePhoneDeferred();audio.Prepare();
  var ptr=Marshal.AllocHGlobal(4096*2);var data=new short[2048];var startup=Stopwatch.StartNew();
  try{
   while(true){var state=audio.State();if(state[3]!=0)throw new Exception(audio.FailureDescription);if(state[2]==1&&state[4]==1&&audio.PrepareRoute(c))break;audio.Pull(ptr,512);if(startup.Elapsed.TotalSeconds>90)throw new Exception("audio startup timeout");Thread.Sleep(10);}
   audio.Update(c,true,-1,0);while(audio.State()[5]<12288){if(startup.Elapsed.TotalSeconds>90)throw new Exception("prefill timeout");Thread.Sleep(5);}
   int startShots=g.Shots,startAmmo=g.IonAmmo,checks=0,underrun=0,minimum=int.MaxValue,rocketSpent=0,lastAmmo=g.IonAmmo,ticks=0,pulls=0,paused=0;long activeSamples=0,pauseSamples=0,activeEnergy=0,pauseEnergy=0;
   var clock=Stopwatch.StartNew();double nextPull=0;
   while(clock.Elapsed.TotalSeconds<35){
    double t=clock.Elapsed.TotalSeconds;
    int wanted=Math.Min((int)(t*120),35*120);
    while(ticks<wanted){
     if(ticks==2400){if(!c.CampaignCommand(CampaignAction.Pause,0))throw new Exception("actual pause command");paused++;}
     if(ticks==3000){if(!c.CampaignCommand(CampaignAction.Resume,0))throw new Exception("actual resume command");paused++;}
     var i=(Input)decide.Invoke(bot,new object[]{g,1f/120})!;
     bool fire=ticks<2400||ticks>=3000;var f=new FrameInput{MoveX=i.MoveX67,MoveY=i.MoveY67,AimX=i.AimX67,AimY=i.AimY67,Flags=(fire&&i.Fire?1:0)|(fire&&lance&&g.IonAmmo>0&&ticks%30==0?2:0)|(i.Tarcza145?4:0)|8};
     c.PrepareFrame(1f/120,false,ref f);c.Tick(f,new FrameInput());ticks++;
     if(g.IonAmmo<lastAmmo)rocketSpent+=lastAmmo-g.IonAmmo;lastAmmo=g.IonAmmo;
     if(g.ShotEvents!=0||g.BlastEvents!=0||g.BlastSound!=0||g.PickupEvents!=0||g.EnemyShotSound79!=0||g.VoicePickup79!=0)throw new Exception("transient audio requeued after Tick");
     checks++;if(ticks%2==0)audio.Update(c,true,-1,0);
    }
    while(t>=nextPull){
     var state=audio.State();minimum=Math.Min(minimum,state[5]);if(state[3]!=0)throw new Exception(audio.FailureDescription);
     int n=audio.Pull(ptr,512);if(n!=512)underrun++;
     Marshal.Copy(ptr,data,0,n*2);for(int j=0;j<n*2;j++){long val=data[j];if(t>=20&&t<25){pauseEnergy+=val*val;pauseSamples++;}else{activeEnergy+=val*val;activeSamples++;}}pulls++;nextPull+=512.0/44100.0;
    }
    Thread.Sleep(1);
   }
   Console.WriteLine($"AUDIO_GAME mission={mission} lane={(lance?"LANCE":"PRIMARY")} realSeconds={clock.Elapsed.TotalSeconds:F2} physicsTicks={ticks} pulls={pulls} underruns={underrun} minQueue={minimum} transientEventChecks={checks} actualPauseResume={paused} shots={g.Shots-startShots} rocketSpent={rocketSpent} startAmmo={startAmmo} activeRMS={Math.Sqrt(activeEnergy/(double)activeSamples):F2} pauseRMS={Math.Sqrt(pauseEnergy/(double)pauseSamples):F2} DEV={g.DevEnabled}");
   if(underrun!=0||paused!=2||activeSamples==0||activeEnergy==0||checks<4000||g.Shots<=startShots)throw new Exception("audio game regression");
   return 0;
  }finally{audio.Dispose();Marshal.FreeHGlobal(ptr);}
 }
}
