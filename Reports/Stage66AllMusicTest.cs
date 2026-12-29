using System.Reflection;using System.Diagnostics;using System.Runtime.InteropServices;using System.Security.Cryptography;
static class T{
 static Assembly a=Assembly.Load("Asteroidy");const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static|BindingFlags.Instance;
 static int checks;static long peakRss,peakHeap;
 static object? Invoke(object o,string m,params object[] p)=>o.GetType().GetMethod(m,F)!.Invoke(o,p);
 static object? Static(Type t,string m,params object[] p)=>t.GetMethod(m,F)!.Invoke(null,p);
 static void Check(bool ok,string msg){if(!ok)throw new Exception(msg);checks++;}
 static void Sample(Process p){p.Refresh();peakRss=Math.Max(peakRss,p.WorkingSet64);peakHeap=Math.Max(peakHeap,GC.GetTotalMemory(false));}
 static void Main(){
  var coreType=a.GetType("Nebulance.IOS.CoreSession")!;var audioType=a.GetType("Nebulance.IOS.NativeAudio1160")!;var bank=a.GetType("Asteroidy.MusicBank")!;var synth=a.GetType("Asteroidy.MusicSynth")!;var playback=a.GetType("Asteroidy.MusicPlayback")!;var horizon=a.GetType("Asteroidy.EventHorizon973")!;
  var core=Activator.CreateInstance(coreType,6400)!;var audio=Activator.CreateInstance(audioType,.45f,1f)!;var ptr=Marshal.AllocHGlobal(4096*4);var pcm=new short[4096*2];
  var timer=Stopwatch.StartNew();var p=Process.GetCurrentProcess();
  int[] State(){var st=(int[])Invoke(audio,"State")!;if(st[3]!=0)throw new Exception((string)audioType.GetProperty("FailureDescription")!.GetValue(audio)!);return st;}
  int Pull(){int n=(int)Invoke(audio,"Pull",ptr,1024)!;if(n>0)Marshal.Copy(ptr,pcm,0,n*2);return n;}
  float[] UI(int action,int key=0,float x=0,float y=0)=>(float[])Invoke(core,"MusicFrame1160",timer.Elapsed.TotalSeconds,action,key,x,y,false)!;
  void Submit(float[] r)=>Invoke(audio,"Update",core,false,(int)r[5],(int)r[6]);
  try{
   Invoke(audio,"EnablePhoneDeferred");Invoke(audio,"Prepare");
   while(State()[2]!=1){Pull();Sample(p);Thread.Sleep(30);if(timer.Elapsed.TotalMinutes>10)throw new TimeoutException("startup");}
   Console.WriteLine($"ALL_MUSIC_STARTUP_READY elapsed={timer.Elapsed} rss={peakRss} heap={peakHeap}");
   var rows=UI(1);Submit(rows);Check(!(bool)horizon.GetProperty("LibraryOpen",F)!.GetValue(null)!,"phone must not synthesize Event Horizon in background");
   for(int index=0;index<19;index++){
    int track=(int)Static(synth,"TrackId",index)!;int expected=(int)Static(synth,"Frames",index)!;
    var gi=GC.GetGCMemoryInfo();Console.WriteLine($"BEFORE_TRACK index={index} heap={GC.GetTotalMemory(false)} fragmentation={gi.FragmentedBytes} committed={gi.TotalCommittedBytes} memoryLoad={gi.MemoryLoadBytes}");int o=18+6*index;rows=UI(4,0,rows[o]+rows[o+2]/2,rows[o+1]+rows[o+3]/2);Submit(rows);
    Check((int)rows[3]==index,"actual source menu selection");Check((bool)horizon.GetProperty("LibraryOpen",F)!.GetValue(null)! == (index==18),"library synth only when selected");
    var sw=Stopwatch.StartNew();
    while(!(bool)Static(bank,"IsReady",track)!){
     rows=UI(0);Submit(rows);State();Pull();Sample(p);Thread.Sleep(24);
     if(index==18){string status=(string)horizon.GetProperty("Status",F)!.GetValue(null)!;if(status.Contains("błąd"))throw new Exception(status);}
     if(sw.Elapsed.TotalMinutes>12)throw new TimeoutException("track "+index);
    }
    using var stream=(Stream)Static(bank,"Open",track)!;
    Check(stream.Length==expected*4L,"PCM length "+index);
    string hash=Convert.ToHexString(SHA256.HashData(stream)).ToLowerInvariant();
    long audible=0;var listen=Stopwatch.StartNew();int playing=-1;long pos=0;
    while(true){
     rows=UI(0);Submit(rows);State();int got=Pull();Sample(p);
     playing=(int)playback.GetField("Track",F)!.GetValue(null)!;pos=(long)playback.GetField("Frame",F)!.GetValue(null)!;
     if(playing==track)for(int i=0;i<got*2;i++)if(pcm[i]!=0)audible++;
     if(playing==track&&pos>=44100&&audible>=1000)break;
     if(listen.Elapsed.TotalSeconds>20)throw new Exception("preview did not play "+index+" track "+playing+" frame "+pos);
     Thread.Sleep(20);
    }
    Check(audible>0,"nonzero preview");
    Console.WriteLine($"MUSIC_PREVIEW_PASS index={index} track={track} frames={expected} bytes={stream.Length} PCM_SHA256={hash} playbackFrame={pos} nonzero={audible} rssPeak={peakRss} heapPeak={peakHeap} elapsed={sw.Elapsed}");
   }
   Submit(UI(2,27));Console.WriteLine($"ALL_MUSIC_PASS tracks=19 checks={checks} rssPeak={peakRss} heapPeak={peakHeap} elapsed={timer.Elapsed}");
  }finally{((IDisposable)audio).Dispose();Marshal.FreeHGlobal(ptr);}
 }
}
