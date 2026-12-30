using System;using System.IO;using System.Threading;using System.Runtime.InteropServices;using System.Collections.Generic;
using Asteroidy;
namespace Nebulance.IOS{
 // Unmodified source AudioWorker + MusicMix, with the iOS PCM sink replacing
 // only SDL's device queue. One producer, one consumer; no locks or allocations
 // on the consumer. Apple hardware rendering is still to be verified.
 public sealed class NativeAudio1160:IDisposable{
  sealed class Sink:IAudioSink{
   const int Capacity=32768,Mask=Capacity-1;readonly short[] ring=new short[Capacity*2];long read,write;volatile bool started,closed;
   public int QueuedFrames{get{return (int)Math.Max(0,Volatile.Read(ref write)-Volatile.Read(ref read));}}
   public void Write(byte[] pcm){if((pcm.Length&3)!=0)throw new InvalidDataException("source PCM");int n=pcm.Length/4;long w=write;if(n>Capacity-QueuedFrames)throw new InvalidOperationException("audio ring overflow");
    int at=(int)(w&Mask),a=Math.Min(n,Capacity-at);Buffer.BlockCopy(pcm,0,ring,at*4,a*4);if(n>a)Buffer.BlockCopy(pcm,a*4,ring,0,(n-a)*4);Volatile.Write(ref write,w+n);
   }
   public void Start(){started=true;}
   public int Pull(IntPtr output,int frames){if(!started||closed||frames<=0)return 0;long r=read;int n=(int)Math.Min(frames,Math.Max(0,Volatile.Read(ref write)-r)),at=(int)(r&Mask),a=Math.Min(n,Capacity-at);
    if(a>0)Marshal.Copy(ring,at*2,output,a*2);if(n>a)Marshal.Copy(ring,0,IntPtr.Add(output,a*4),(n-a)*2);Volatile.Write(ref read,r+n);return n;
   }
   public void Dispose(){closed=true;}
  }
  readonly Sink sink=new Sink();Thread preparation;
  readonly object demandLock=new object();readonly AutoResetEvent demandWake=new AutoResetEvent(false);
  readonly Queue<int> demanded=new Queue<int>();readonly HashSet<int> pendingTracks=new HashSet<int>();volatile bool phoneDeferred;
  public void EnablePhoneDeferred(){if(preparation!=null)throw new InvalidOperationException("phone mode after startup");phoneDeferred=true;}
  void Progress(int track,string status){if(closing!=0)throw new OperationCanceledException();}
  bool DemandTrack(int track){
   if(MusicBank.IsReady(track))return true;
   if(!phoneDeferred||track<0||track==EventHorizon973.Track)return false;
   lock(demandLock){if(pendingTracks.Add(track)){demanded.Enqueue(track);demandWake.Set();}}
   return false;
  }
  public bool PrepareRoute(CoreSession core){
   if(!phoneDeferred)return true;
   if(failed!=0)throw new InvalidOperationException(FailureDescription);
   if(ready==0)return false;
   // For an arrival, ensure the exact original sector music is ready
   // before any of the heavy Metal scene resources are constructed.
   return DemandTrack(core.RequiredMusicForRoute1161());
  }
  void RunPhoneRequests(){
   while(closing==0){int track=-1;lock(demandLock){if(demanded.Count!=0)track=demanded.Dequeue();}
    if(track<0){demandWake.WaitOne();continue;}
    try{MusicBank.PreparePhoneTrack(track,Progress);}finally{lock(demandLock)pendingTracks.Remove(track);}
   }
  }
  AudioWorker worker;SolarPlayback film;
  volatile int effects,ready,failed,closing;volatile string failureDescription;float music,effect;bool soundOn=true,musicOn=true;readonly int[] state=new int[6];
  public NativeAudio1160(float music,float effect){Volumes(music,effect);}
  public void Prepare(){
   if(preparation!=null)return;
   preparation=new Thread(delegate(){try{
    CombatSound.Prepare(delegate(int step){if(closing!=0)throw new OperationCanceledException();effects=step;});effects=9;
    if(closing!=0)throw new OperationCanceledException();
    if(phoneDeferred){MusicBank.PreparePhoneStartup(Progress);if(!MusicBank.PhoneStartupReady)throw new InvalidDataException("phone startup audio incomplete");ready=1;RunPhoneRequests();}
    else{MusicBank.PrepareStartup(Progress);if(!MusicBank.ReadyAll)throw new InvalidDataException("source bank incomplete");ready=1;}
   }catch(OperationCanceledException){}catch(Exception e){RecordFailure(e);failed=1;}}){IsBackground=true,Name="NP1160 source audio preparation"};
   preparation.Start();
  }
  public void RecordFailure(Exception e){failureDescription="Audio track "+MusicBank.CurrentTrack+" / "+(MusicBank.Status??"starting")+": "+e.GetType().Name+": "+e.Message;Console.Error.WriteLine(failureDescription);}
  public string FailureDescription{get{return failureDescription??"Audio source did not report an exception";}}
  public int[] State(){
   if(closing==0&&worker==null&&effects==9&&(phoneDeferred?MusicBank.IsReady(0):MusicBank.IsReady(16))){worker=new AudioWorker(()=>sink,false,music,effect,true,true);worker.Enabled=soundOn;worker.MusicEnabled=musicOn;}
   state[0]=effects;state[1]=phoneDeferred?(ready==1?MusicBank.PhoneDemandWork955:MusicBank.PhoneStartupWork955):MusicBank.StartupMusicWork955;state[2]=ready;state[3]=failed;state[4]=worker!=null&&worker.Available?1:0;state[5]=sink.QueuedFrames;return state;
  }
  public void Volumes(float m,float e){music=Math.Max(0,Math.Min(.8f,m));effect=Math.Max(0,Math.Min(1,e));var w=worker;if(w!=null)w.SetVolumes(music,effect);}
  public int Pull(IntPtr output,int frames){return sink.Pull(output,frames);}
  public void Update(CoreSession core,bool presented,int preview,int revision){if(core==null)return;float m,e;if(core.NativeSettingsGains1160(out m,out e)&&(m!=music||e!=effect))Volumes(m,e);if(phoneDeferred&&preview>=0)DemandTrack(preview);if(failed!=0)throw new InvalidOperationException(FailureDescription);if(worker==null)return;// PC uses the music library revision, never the game HUD revision.
   // The iOS host passes a general UI revision outside the library; do not restart an unchanged track when the player equips a weapon or gains score.
   core.UpdateNativeAudio(worker,presented,preview,preview==-1?0:revision);}
  public void EnableEffects(bool enabled){soundOn=enabled;if(worker!=null)worker.Enabled=enabled;}
  public void EnableMusic(bool enabled){musicOn=enabled;if(worker!=null)worker.MusicEnabled=enabled;}
  public void MenuCue(){if(worker!=null)worker.RequestMenu914();}
  public void PrepareFilm(){
   if(film!=null)return;
   var bank=typeof(SolarFlight).Assembly;var a=new SolarCompactAssets(n=>bank.GetManifestResourceStream("SolarFlare."+n),bank.GetManifestResourceStream);SolarFlight f;using(var s=a.Open("flight.f32"))f=new SolarFlight(s);
   film=new SolarPlayback(a.Open("SolarFlare.wav"),f);
  }
  public void StartFilm(){if(film==null)throw new InvalidOperationException("film not prepared");film.Start();}
  public double FilmSeconds(){return film!=null?film.Seconds:0;}
  public void Suspend(){if(film!=null)film.Suspend1160();}
  public void Resume(){if(film!=null)film.Resume1160();}
  public void EndFilm(){if(film!=null){film.Dispose();film=null;}StartupFlySound.Clear();}
  public void Dispose(){closing=1;demandWake.Set();EndFilm();if(worker!=null){worker.Dispose();worker=null;}if(preparation!=null)preparation.Join(1500);MusicBank.Dispose();sink.Dispose();}
 }
 public sealed partial class CoreSession{
  AudioWorker nativeAudio1160;
  internal int RequiredMusicForRoute1161(){
   if(devTunnelPending1160)return 4;Mode mode=game.Mode==Mode.Paused?game.PausedFrom:game.Mode;
   return mode==Mode.Intro?MusicMix.CampaignTrackForLevel1161(game.Level):MusicMix.TrackFor(game);
  }
  internal void UpdateNativeAudio(AudioWorker worker,bool presented,int preview,int revision){nativeAudio1160=worker;if(presented)worker.NotifyIntroPresented912(game);worker.Update(game,preview,revision);}
  internal void RequestNativeAudio1160(){
   if(nativeAudio1160!=null)nativeAudio1160.Request(game);
   // Windows Program.cs:506 consumes transient events immediately after Request.
   // Native Step62 has no Program loop; leaving the counters set requeues old shots forever.
   game.ShotEvents=game.BlastEvents=game.BlastSound=game.PickupEvents=game.EnemyShotSound79=game.VoicePickup79=game.BossArrivalSound86=game.VoiceCueEvent=0;game.ClearHostileAudio914();
  }
 }
}

