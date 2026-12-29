using System.Reflection;using System.Diagnostics;using System.Runtime.InteropServices;
static class T{
 static Assembly a=Assembly.Load("Asteroidy");const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static|BindingFlags.Instance;
 static int n; static void Check(bool ok,string msg){if(!ok)throw new Exception(msg);n++;}
 static object? Invoke(object o,string m,params object[] p)=>o.GetType().GetMethod(m,F)!.Invoke(o,p);
 static object? Static(Type t,string m,params object[] p)=>t.GetMethod(m,F)!.Invoke(null,p);
 static void Set(object o,string k,object v){var f=o.GetType().GetField(k,F);if(f!=null)f.SetValue(o,v);else o.GetType().GetProperty(k,F)!.SetValue(o,v);}
 static void Main(){
  var coreType=a.GetType("Nebulance.IOS.CoreSession")!;var gameT=a.GetType("Asteroidy.Game")!;var modes=a.GetType("Asteroidy.Mode")!;var bank=a.GetType("Asteroidy.MusicBank")!;var mix=a.GetType("Asteroidy.MusicMix")!;var g=Activator.CreateInstance(coreType,6000)!;object game=coreType.GetField("game",F)!.GetValue(g)!;
  foreach(int m in Enumerable.Range(1,25)){Set(game,"Level",m);foreach(string mode in new[]{"Menu","Playing","Intro","Tunnel","Jump","Orbit","Shop","Victory","GameOver"}){Set(game,"Mode",Enum.Parse(modes,mode));int expected=mode=="Intro"||mode=="Playing"?1+(m-1)%14:mode=="Tunnel"||mode=="Jump"?4:0;int actual=(int)Invoke(g,"RequiredMusicForRoute1161")!;Check(actual==expected,$"{m} {mode} expected {expected} actual {actual}");if(mode!="Intro")Check(actual==(int)Static(mix,"TrackFor",game)!,"source music mapping");}}
  Console.WriteLine($"PHONE_ROUTE60_PASS {n} controls 25 missions 9 states");
  var audioType=a.GetType("Nebulance.IOS.NativeAudio1160")!;var audio=Activator.CreateInstance(audioType,.45f,1f)!;var buffer=Marshal.AllocHGlobal(4096*4);var sw=Stopwatch.StartNew();
  try{
   Invoke(audio,"EnablePhoneDeferred");Invoke(audio,"Prepare");
   int last=-1;var stop=DateTime.UtcNow.AddMinutes(12);
   while(true){var state=(int[])Invoke(audio,"State")!;if(state[3]!=0)throw new Exception((string)audioType.GetProperty("FailureDescription")!.GetValue(audio)!);if(state[2]==1)break;int bucket=state[1]/1000;if(bucket!=last){last=bucket;Console.WriteLine($"STARTUP work={state[1]} effects={state[0]} RSS={Process.GetCurrentProcess().WorkingSet64/1048576}MiB elapsed={sw.Elapsed}");}Invoke(audio,"Pull",buffer,4096);if(DateTime.UtcNow>stop)throw new TimeoutException();Thread.Sleep(35);}
   int count=(int)bank.GetProperty("ReadyTrackCount",F)!.GetValue(null)!;Check(count==1,"cold phone must synthesize only one catalog track");Check(!(bool)Static(bank,"IsReady",16)!&&(bool)Static(bank,"IsReady",0)!&&!(bool)Static(bank,"IsReady",17)!&&!(bool)Static(bank,"IsReady",1)!,"startup readiness");
   for(int i=0;i<30;i++){Invoke(audio,"Pull",buffer,4096);Thread.Sleep(10);}
   var finalState=(int[])Invoke(audio,"State")!;Check(finalState[4]==1,"source audio mixer available");
   var playback=a.GetType("Asteroidy.MusicPlayback")!;Check((int)playback.GetField("Track",F)!.GetValue(null)! == -923,"startup playlist must preserve film/flight mix");
   Console.WriteLine($"PHONE_COLD_STARTUP_PASS count={count} sourceMixer={finalState[4]} elapsed={sw.Elapsed}");
   // Actual settings music preview uses track ID 18 (catalogue index 17).
   var previewTimer=Stopwatch.StartNew();
   Set(game,"Mode",Enum.Parse(modes,"Menu"));
   Check(!(bool)Static(bank,"IsReady",18)!,"cold NIGHT TRACE");
   Invoke(audio,"Update",g,false,18,0);
   while(!(bool)Static(bank,"IsReady",18)!){
    var state=(int[])Invoke(audio,"State")!;if(state[3]!=0)throw new Exception((string)audioType.GetProperty("FailureDescription")!.GetValue(audio)!);
    Invoke(audio,"Pull",buffer,4096);Thread.Sleep(35);if(DateTime.UtcNow>stop)throw new TimeoutException();
   }
   using(var pcm=(Stream)Static(bank,"Open",18)!){
    Check(pcm.Length==15876000L*2,"original duration");
    string hash=Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(pcm)).ToLowerInvariant();
    Check(hash=="6b9fa0d5cbd270e66ebc96067538440bb820bcda66f7fc8339347134c4e0818a","NIGHT TRACE exact PCM");
    Console.WriteLine($"PHONE_SETTINGS_NIGHT_TRACE64_PASS bytes={pcm.Length} sha={hash} elapsed={previewTimer.Elapsed}");
   }
   Invoke(audio,"Update",g,false,-1,0);
   foreach(int m in new[]{1,2,15,4}){Set(game,"Level",m);Set(game,"Mode",Enum.Parse(modes,"Intro"));int target=1+(m-1)%14;bool wasReady=(bool)Static(bank,"IsReady",target)!;var timer=Stopwatch.StartNew();bool first=(bool)Invoke(audio,"PrepareRoute",g)!;Check(first==wasReady,"gate before track ready");
    while(!(bool)Invoke(audio,"PrepareRoute",g)!){Invoke(audio,"Pull",buffer,4096);Thread.Sleep(45);if(DateTime.UtcNow>stop)throw new TimeoutException();}
    Check((bool)Static(bank,"IsReady",target)!,"track now ready");Check((bool)Invoke(audio,"PrepareRoute",g)!,"repeat gate ready");Console.WriteLine($"PHONE_MISSION_AUDIO_PASS mission={m} track={target} cachedBefore={wasReady} gateTime={timer.Elapsed}");}
   Check(!(bool)Static(bank,"IsReady",16)!&&!(bool)Static(bank,"IsReady",17)!,"unrequested heavy tracks not generated");Console.WriteLine($"FULL_PHONE_AUDIO60_PASS {n} checks elapsed={sw.Elapsed}");
  }finally{((IDisposable)audio).Dispose();Marshal.FreeHGlobal(buffer);}
 }
}
