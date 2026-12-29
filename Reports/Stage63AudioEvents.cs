using System.Reflection;using System.Runtime.CompilerServices;
static class T{
 static Assembly a=Assembly.Load("Asteroidy");
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static|BindingFlags.Instance;
 static int checks;
 static object Get(object o,string name)=>o.GetType().GetField(name,F)!.GetValue(o)!;
 static void Put(object o,string name,object v)=>o.GetType().GetField(name,F)!.SetValue(o,v);
 static object? Invoke(object o,string name,params object[] p)=>o.GetType().GetMethod(name,F)!.Invoke(o,p);
 static void Check(bool b,string msg){if(!b)throw new Exception(msg);checks++;}
 static void Main(){
  var coreType=a.GetType("Nebulance.IOS.CoreSession")!;
  var workerType=a.GetType("Asteroidy.AudioWorker")!;
  var core=Activator.CreateInstance(coreType,1160)!;
  var game=Get(core,"game");
  // Real AudioWorker.Request with a deterministic manually drained mailbox, no producer thread.
  var worker=RuntimeHelpers.GetUninitializedObject(workerType);
  Put(worker,"Enabled",true);Put(worker,"bossVoiceActive1159",true);
  Put(core,"nativeAudio1160",worker);
  string[] events={"ShotEvents","BlastEvents","BlastSound","PickupEvents","EnemyShotSound79","VoicePickup79","BossArrivalSound86","VoiceCueEvent","BossShotSound914","RobotShotSound914","BossVoiceSound1159"};
  string[] pending={"pending","pendingBlast","pendingPickup","pendingEnemy79","pendingAlarm914","pendingSpeech79","pendingBoss914","pendingBossVoice1159"};
  for(int m=1;m<=25;m++){
   Invoke(core,"OpenDiagnostic",m,1,"stage63-"+m);
   for(int rep=0;rep<12;rep++){
    for(int k=0;k<events.Length;k++)Put(game,events[k],new[]{1,1,1,1,42,51,60,70,46,40,100}[k]);
    Invoke(core,"RequestNativeAudio1160");
    foreach(var e in events)Check((int)Get(game,e)==0,"event not consumed: "+e);
    foreach(var e in pending.Take(7))Check((int)Get(worker,e)!=0,"missing mixer mailbox "+e);
    foreach(var e in pending)Put(worker,e,0);
    // Two subsequent silent ticks must NOT re-queue the exact prior event.
    for(int i=0;i<2;i++){Invoke(core,"RequestNativeAudio1160");foreach(var e in pending)Check((int)Get(worker,e)==0,"repeated mixer mailbox "+e);}
   }
  }
  Put(core,"nativeAudio1160",null!);Put(game,"ShotEvents",1);Invoke(core,"RequestNativeAudio1160");Check((int)Get(game,"ShotEvents")==0,"no-worker stale");
  Console.WriteLine($"STAGE63_SOURCE_AUDIO_EVENT_PASS controls={checks}; 25 missions, real source Request mailbox; no hardware audio claim");
 }
}
