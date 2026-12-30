#if NET8_0_OR_GREATER
using System;
using System.Runtime.InteropServices;
using System.Runtime.CompilerServices;
namespace Nebulance.IOS {
 // Export experiment: sequential native ABI; owner calls on one simulation thread.
 // Handles must be released by owner; do not retain invalid handles.
 public static unsafe class CoreExports {
  sealed class SessionBox {
   internal readonly CoreSession Game;
   internal RenderActor[] Buffer=Array.Empty<RenderActor>();
   internal SessionBox(CoreSession game){Game=game;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_create",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr Create(int seed,int level,int difficulty) {
   try {
    var s=new CoreSession(seed);
    s.OpenDiagnostic(level,difficulty,"11600000000000000000000000000001");
    return GCHandle.ToIntPtr(GCHandle.Alloc(new SessionBox(s)));
   } catch(Exception e) {Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_campaign_create",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr CreateCampaign(int seed,int ship,int difficulty){
   try{var s=new CoreSession(seed);s.ConfigureCampaign(ship,difficulty);
    return GCHandle.ToIntPtr(GCHandle.Alloc(new SessionBox(s)));
   }catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_campaign_command",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int CampaignCommand(IntPtr h,int id,int value){
   if(h==IntPtr.Zero)return -1;
   try{return Session(h).CampaignCommand((CampaignAction)id,value)?1:0;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_campaign_route",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int CampaignRoute(IntPtr h,int* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<16)return -1;
   try{var a=Session(h).CampaignRoute1160();fixed(int* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,64L);return 16;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_orbit_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int OrbitUI(IntPtr h,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<282)return -1;
   try{var a=Session(h).OrbitUI1160();fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,282*4L);return 282;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_campaign_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadCampaign(IntPtr h,CampaignState* result){
   if(h==IntPtr.Zero||result==null)return -1;
   try{Session(h).ReadCampaign(out *result);return 0;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_controls_command",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int Controls(IntPtr h,int op,int action,int value){
   if(h==IntPtr.Zero)return -1;
   try{return Session(h).Controls1160(op,action,value);}
   catch(Exception e){Console.Error.WriteLine(e);return -3;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_pad",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int Pad(IntPtr h,int player,int buttons,float* axes,FrameInput* result){
   if(h==IntPtr.Zero||result==null||axes==null||player<0||player>1)return -1;
   try{var a=new float[6];for(int i=0;i<6;i++)a[i]=axes[i];return Session(h).Pad1160(player,buttons,a,out *result);}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_keyboard",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int Keyboard(IntPtr h,int* keys,int count,FrameInput* result){
   if(h==IntPtr.Zero||result==null||count<0||count>256||count>0&&keys==null)return -1;
   try{var a=new int[count];for(int i=0;i<count;i++)a[i]=keys[i];return Session(h).Keyboard1160(a,count,out *result);}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_prepare_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int PrepareFrame(IntPtr h,float wallSeconds,int uiBlocked,FrameInput* input,float* timeScale){
   if(h==IntPtr.Zero||input==null||timeScale==null)return -1;
   try{*timeScale=Session(h).PrepareFrame(wallSeconds,uiBlocked!=0,ref *input);return 0;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  static SessionBox Box(IntPtr h){return (SessionBox)GCHandle.FromIntPtr(h).Target;}
  static CoreSession Session(IntPtr h){return Box(h).Game;}
  [UnmanagedCallersOnly(EntryPoint="np_core_tick",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int Tick(IntPtr h,FrameInput* a,FrameInput* b){
   if(h==IntPtr.Zero||a==null||b==null)return -1;
   try{Session(h).Tick(*a,*b);return 0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int Read(IntPtr h,FrameState* state){
   if(h==IntPtr.Zero||state==null)return -1;
   try{Session(h).Read(out *state);return 0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  // Positive return: required/written actor count. If capacity is too small,
  // frame is valid but no actor payload is written. One caller owns this handle.
  [UnmanagedCallersOnly(EntryPoint="np_core_read_presentation",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadPresentation(IntPtr h,float phase,RenderFrame* frame,RenderActor* actors,int capacity){
   if(h==IntPtr.Zero||frame==null||capacity<0||(actors==null&&capacity!=0))return -1;
   try{
    var box=Box(h);
    int needed=box.Game.ReadPresentation(phase,box.Buffer,out *frame);
    if(capacity<needed||actors==null)return needed;
    if(box.Buffer.Length<needed){
     int size=Math.Max(needed,Math.Max(128,box.Buffer.Length*2));
     box.Buffer=new RenderActor[size];
     needed=box.Game.ReadPresentation(phase,box.Buffer,out *frame);
    }
    for(int i=0;i<needed;i++)actors[i]=box.Buffer[i];
    return needed;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_read_projectile_mesh",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadProjectileMesh(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int count=Session(h).ReadProjectileMeshStorage(phase,out data);
    if(target!=null&&capacity>=count&&count>0){fixed(float* source=data)Buffer.MemoryCopy(source,target,(long)capacity*4,(long)count*4);}
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_read_explosion_mesh",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadExplosionMesh(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int count=Session(h).ReadExplosionMeshStorage(phase,out data);
    if(target!=null&&capacity>=count&&count>0){fixed(float* source=data)Buffer.MemoryCopy(source,target,(long)capacity*4,(long)count*4);}
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_read_particle_mesh",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadParticleMesh(IntPtr h,float phase,int stride,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int count=Session(h).ReadParticleMeshStorage(phase,stride,out data);
    if(target!=null&&capacity>=count&&count>0){fixed(float* source=data)Buffer.MemoryCopy(source,target,(long)capacity*4,(long)count*4);}
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  // Noncombat source poses. Native CPU precision follows the original
  // TriangleOrbitPose778; no game state is advanced or modified.
  [ThreadStatic] static float[] OrbitScratch1160;
  [UnmanagedCallersOnly(EntryPoint="np_orbit_rocks_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadOrbitRocks(float seconds,float scale,float* matrices,int* variants,int capacity){
   if(!float.IsFinite(seconds)||!float.IsFinite(scale)||scale<=0||capacity<0||(capacity>0&&(matrices==null||variants==null)))return -1;
   const int count=66;
   if(capacity<count)return count;
   try{
    if(OrbitScratch1160==null)OrbitScratch1160=new float[16];
    for(int id=0;id<count;id++){
     int variant;Asteroidy.OrbitRockPose1160.TriangleOrbitPose778(id,seconds,OrbitScratch1160,0,out variant);
     variants[id]=variant;
     for(int k=0;k<16;k++)matrices[id*16+k]=k%4==3?OrbitScratch1160[k]:OrbitScratch1160[k]*scale;
    }
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [ThreadStatic] static float[] TrafficScratch1160;
  [UnmanagedCallersOnly(EntryPoint="np_orbit_traffic_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadOrbitTraffic(float time,int mission,float surface,float cargoBound,float* target,int capacity){
   if(mission<1||mission>24||!float.IsFinite(time)||!float.IsFinite(surface)||surface<=0||!float.IsFinite(cargoBound)||cargoBound<=0||capacity<0||(capacity>0&&target==null))return -1;
   if(capacity<20)return 20;
   try{if(TrafficScratch1160==null)TrafficScratch1160=new float[20];Asteroidy.OrbitTraffic1160.Read(time,mission,surface,cargoBound,TrafficScratch1160);
    for(int k=0;k<20;k++)target[k]=TrafficScratch1160[k];return 20;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_boss_asset_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenBossAsset(IntPtr h,int which,IntPtr* data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;
   *data=IntPtr.Zero;*length=0;
   try{var source=Session(h).BossGalleryAsset(which);*length=Buffer.ByteLength(source);
    if(*length==0)return IntPtr.Zero;
    var lease=GCHandle.Alloc(source,GCHandleType.Pinned);*data=lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);
   }catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_fracture_asset_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenFractureAsset(IntPtr h,int kind,int which,IntPtr* data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;
   *data=IntPtr.Zero;*length=0;
   try{var source=Session(h).FractureAsset(kind,which);*length=Buffer.ByteLength(source);
    if(*length==0)return IntPtr.Zero;
    var lease=GCHandle.Alloc(source,GCHandleType.Pinned);*data=lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);
   }catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_boss_frame_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadBossFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).BossGalleryFrame(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  static TransitionWorld1160 Transition(IntPtr h){return (TransitionWorld1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_core_finale_offset",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static float FinaleEscortOffset(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).FinaleEscortOffset();}catch(Exception e){Console.Error.WriteLine(e);return -1;}}
  [UnmanagedCallersOnly(EntryPoint="np_core_take_finale_new",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TakeFinaleNew(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).TakeFinaleNew()?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_core_ui_language",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int UILanguage(IntPtr h,int value){if(h==IntPtr.Zero||value< -1||value>3)return -1;try{return Session(h).UILanguage(value);}catch(Exception e){Console.Error.WriteLine(e);return -2;}}

  [UnmanagedCallersOnly(EntryPoint="np_ui_music_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int MusicFrame(IntPtr h,double seconds,int action,int key,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<148)return -1;try{var a=Session(h).MusicFrame1160(seconds,action,key,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,592L);return 148;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_music_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr MusicText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).MusicText1160(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_settings_command",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SettingsCommand(IntPtr h,int op,int id,int value){if(h==IntPtr.Zero)return -1;try{return Session(h).SettingsCommand1160(op,id,value);}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_hud_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int HudFrame(IntPtr h,double seconds,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<392||!double.IsFinite(seconds))return -1;try{var a=Session(h).HudUIFrame(seconds);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,1568L);return 392;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_hud_models",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int HudModels(IntPtr h,float* target,int capacity){
   if(h==IntPtr.Zero||target==null||capacity<66)return -1;try{var a=Session(h).HudModelRows();fixed(float* p=a)Buffer.MemoryCopy(p,target,capacity*4L,264L);return 66;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_hud_radar",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int HudRadar(IntPtr h,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;try{float[] a;int n=Session(h).HudRadarStorage(out a);if(target!=null&&capacity>=n&&n>0){fixed(float* p=a)Buffer.MemoryCopy(p,target,capacity*4L,n*4L);}return n;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_hud_status",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int HudStatus(IntPtr h,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;try{float[] a;int n=Session(h).HudStatusStorage(out a);if(target!=null&&capacity>=n&&n>0){fixed(float* p=a)Buffer.MemoryCopy(p,target,capacity*4L,n*4L);}return n;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_hud_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr HudText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).HudUIText(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_wheel_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int WheelFrame(IntPtr h,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<726)return -1;try{var a=Session(h).WheelUIFrame();fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,2904L);return 726;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_wheel_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr WheelText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).WheelUIText(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_jump_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int JumpFrame(IntPtr h,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<300)return -1;try{var a=Session(h).JumpUIFrame();fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,1200L);return 300;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_jump_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr JumpText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).JumpUIText(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_summary_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SummaryFrame(IntPtr h,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<64)return -1;try{var a=Session(h).SummaryUIFrame();fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,256L);return 64;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_summary_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr SummaryText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).SummaryUIText(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_postshop_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int PostShopFrame(IntPtr h,double seconds,int action,int key,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<128)return -1;try{var a=Session(h).PostShopFrame(seconds,action,key,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,512L);return 128;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_postshop_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr PostShopText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).PostShopText(index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_equipment_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int EquipmentFrame(IntPtr h,double seconds,int page,int action,int key,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<120)return -1;try{var a=Session(h).EquipmentFrame(seconds,page,action,key,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,480L);return 120;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_equipment_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr EquipmentText(IntPtr h,int page,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).EquipmentText(page,index);return SolarLease(a.Length==0?new byte[]{0}:a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_atlas_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AtlasFrame(IntPtr h,double seconds,int action,int key,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<216)return -1;try{var a=Session(h).AtlasFrame(seconds,action,key,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,864L);return 216;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_atlas_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr AtlasText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{var a=Session(h).AtlasText(index);if(a.Length==0)return SolarLease(new byte[]{0},data,length);return SolarLease(a,data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_atlas_commit",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AtlasCommit(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).CommitAtlasMenu()?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_new_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int NewFrame(IntPtr h,double seconds,int action,int key,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<88)return -1;try{var a=Session(h).NewFrame(seconds,action,key,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,352L);return 88;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_new_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr NewText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).NewText(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_new_commit",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int NewCommit(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).CommitNewMenu()?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_dev_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int DevFrame(IntPtr h,double seconds,int action,int key,float x,float y,int advance,float* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<144)return -1;try{var a=Session(h).DevFrame1160(seconds,action,key,x,y,advance!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dest,capacity*4L,576L);return 144;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_dev_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr DevText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).DevText1160(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_dev_preview",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr DevPreview(IntPtr h){if(h==IntPtr.Zero)return IntPtr.Zero;try{var s=Session(h).DevPreview1160();return s==null?IntPtr.Zero:GCHandle.ToIntPtr(GCHandle.Alloc(new SessionBox(s)));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_home_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int HomeFrame(IntPtr h,double seconds,int action,float x,float y,int reduced,float* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<96)return -1;try{var a=Session(h).HomeFrame(seconds,action,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dest,capacity*4L,384L);return 96;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_home_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr HomeText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).HomeText(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_pause_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int PauseFrame(IntPtr h,double seconds,int action,int dx,int dy,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<64)return -1;try{var a=Session(h).PauseFrame1160(seconds,action,dx,dy,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,256L);return 64;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_pause_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr PauseText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).PauseText1160(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_ranking_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int RankingFrame(IntPtr h,double seconds,int action,int dx,int dy,float x,float y,int reduced,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<40)return -1;try{var a=Session(h).RankingFrame1160(seconds,action,dx,dy,x,y,reduced!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,160L);return 40;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_ranking_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr RankingText(IntPtr h,int index,void** data,int* length){
   if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).RankingText1160(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_failure_retry",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int RetryFailure(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).RetryFailure1160()?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_campaign_leave",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int LeaveCampaign(IntPtr h){if(h==IntPtr.Zero)return -1;try{return Session(h).LeaveCampaign1160()?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_cinematic_hud",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int CinematicHud(IntPtr h,float phase,double aspect,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<32)return -1;try{var a=Session(h).CinematicHud1160(phase,aspect);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,128L);return 32;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_cinematic_hud_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr CinematicHudText(IntPtr h,int index,void** data,int* length){if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).CinematicHudText1160(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_world_marks",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int WorldMarks(IntPtr h,float phase,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<28)return -1;try{float[] a;int n=Session(h).WorldHud1160(phase,out a);if(n>0)fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,n*4L);return n;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_world_marks_text",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr WorldMarksText(IntPtr h,int index,void** data,int* length){if(h==IntPtr.Zero||data==null||length==null)return IntPtr.Zero;*data=null;*length=0;try{return SolarLease(Session(h).WorldHudText1160(index),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_ui_tunnel_plasma",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TunnelPlasma(IntPtr h,float phase,double aspect,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<32768||aspect<=0||!double.IsFinite(aspect))return -1;try{float[] a;int n=Session(h).TunnelPlasma1160(phase,aspect,out a);if(n>0)fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,n*4L);return n;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_ui_photo_command",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int PhotoCommand(IntPtr h,int op,double now,float strafe,float travel,float lift,float yaw,float pitch,int fast){
   if(h==IntPtr.Zero||!double.IsFinite(now)||!float.IsFinite(strafe)||!float.IsFinite(travel)||!float.IsFinite(lift)||!float.IsFinite(yaw)||!float.IsFinite(pitch))return -1;try{return Session(h).PhotoCommand1160(op,now,strafe,travel,lift,yaw,pitch,fast!=0);}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  static NativeAudio1160 Audio(IntPtr h){return (NativeAudio1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_audio_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr AudioOpen(float music,float effects){try{return GCHandle.ToIntPtr(GCHandle.Alloc(new NativeAudio1160(music,effects)));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_control",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioControl(IntPtr h,int action){if(h==IntPtr.Zero)return -1;try{var a=Audio(h);switch(action){case 0:a.Prepare();break;case 1:a.PrepareFilm();break;case 2:a.StartFilm();break;case 3:a.EndFilm();break;case 4:a.MenuCue();break;case 5:a.Suspend();break;case 6:a.Resume();break;case 7:a.EnableEffects(false);break;case 8:a.EnableEffects(true);break;case 9:a.EnableMusic(false);break;case 10:a.EnableMusic(true);break;case 11:a.EnablePhoneDeferred();break;default:return -1;}return 0;}catch(Exception e){Audio(h).RecordFailure(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_state",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioState(IntPtr h,int* dest,int capacity){if(h==IntPtr.Zero||dest==null||capacity<6)return -1;try{var a=Audio(h).State();fixed(int* p=a)Buffer.MemoryCopy(p,dest,capacity*4L,24L);return 6;}catch(Exception e){Audio(h).RecordFailure(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_error",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioError(IntPtr h,byte* target,int capacity){if(h==IntPtr.Zero||target==null||capacity<1)return -1;try{var data=System.Text.Encoding.UTF8.GetBytes(Audio(h).FailureDescription);int n=Math.Min(data.Length,capacity-1);for(int i=0;i<n;i++)target[i]=data[i];target[n]=0;return n;}catch{return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_pull",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioPull(IntPtr h,short* output,int frames){if(h==IntPtr.Zero||output==null||frames<0||frames>65536)return -1;try{return Audio(h).Pull((IntPtr)output,frames);}catch{return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_volumes",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioVolumes(IntPtr h,float music,float effects){if(h==IntPtr.Zero||!float.IsFinite(music)||!float.IsFinite(effects))return -1;Audio(h).Volumes(music,effects);return 0;}
  [UnmanagedCallersOnly(EntryPoint="np_audio_route",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioRoute(IntPtr h,IntPtr core){if(h==IntPtr.Zero||core==IntPtr.Zero)return -1;try{return Audio(h).PrepareRoute(Session(core))?1:0;}catch(Exception e){Audio(h).RecordFailure(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_update",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int AudioUpdate(IntPtr h,IntPtr core,int presented,int preview,int revision){if(h==IntPtr.Zero||core==IntPtr.Zero)return -1;try{Audio(h).Update(Session(core),presented!=0,preview,revision);return 0;}catch(Exception e){Audio(h).RecordFailure(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_audio_film_seconds",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static double AudioFilmSeconds(IntPtr h){return h==IntPtr.Zero?0:Audio(h).FilmSeconds();}
  [UnmanagedCallersOnly(EntryPoint="np_audio_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void AudioClose(IntPtr h){if(h!=IntPtr.Zero){Audio(h).Dispose();GCHandle.FromIntPtr(h).Free();}}
  static SolarFilm1160 Solar(IntPtr h){return (SolarFilm1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenSolarFilm(){try{return GCHandle.ToIntPtr(GCHandle.Alloc(new SolarFilm1160()));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_mesh",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SolarFilmMesh(IntPtr h,int id,int* info,int capacity){
   if(h==IntPtr.Zero||info==null||capacity<4)return -1;
   try{var a=Solar(h).Mesh(id);fixed(int* p=a)Buffer.MemoryCopy(p,info,capacity*4L,16L);return 4;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  static IntPtr SolarLease(Array a,void** data,int* length){if(a==null||a.Length==0)return IntPtr.Zero;*length=Buffer.ByteLength(a);var lease=GCHandle.Alloc(a,GCHandleType.Pinned);*data=(void*)lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);}
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_data",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr SolarFilmData(IntPtr h,int attr,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;if(h==IntPtr.Zero)return IntPtr.Zero;
   try{return SolarLease(Solar(h).Data(attr),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_asset",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr SolarFilmAsset(IntPtr h,int id,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;if(h==IntPtr.Zero)return IntPtr.Zero;
   try{return SolarLease(Solar(h).Asset(id),data,length);}catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_release_mesh",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void SolarFilmReleaseMesh(IntPtr h){if(h!=IntPtr.Zero)Solar(h).ReleaseMesh();}
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_arrival",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SolarArrival(IntPtr h,float time,int mission,int craft,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<1920)return -1;
   try{var a=Solar(h).ArrivalFrame(time,mission,craft);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,7680L);return 1920;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_arrival_rocks",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SolarArrivalRocks(IntPtr h,float* dst,int capacity){
   if(h==IntPtr.Zero||dst==null||capacity<4896)return -1;
   try{int count;var a=Solar(h).ArrivalRockMatrices(out count);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,count*68L);return count;}catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int SolarFilmFrame(IntPtr h,double seconds,int width,int height,int handoff,float* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<416||!double.IsFinite(seconds)||seconds<0)return -1;
   try{var a=Solar(h).Frame(seconds,width,height,handoff!=0);fixed(float* p=a)Buffer.MemoryCopy(p,dest,capacity*4L,1664L);return 416;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_solar_film_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseSolarFilm(IntPtr h){if(h!=IntPtr.Zero){Solar(h).Dispose();GCHandle.FromIntPtr(h).Free();}}
  static StartupSequence1160 Sequence(IntPtr h){return (StartupSequence1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_startup_sequence_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenStartupSequence(int legacy){try{return GCHandle.ToIntPtr(GCHandle.Alloc(new StartupSequence1160(legacy!=0)));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_startup_sequence_handoff",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int StartupSequenceHandoff(IntPtr h,double dt,double seconds,double aspect,double* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<44||!double.IsFinite(dt)||!double.IsFinite(seconds)||!double.IsFinite(aspect))return -1;
   try{var a=Sequence(h).Handoff(dt,seconds,aspect);fixed(double* p=a)Buffer.MemoryCopy(p,dest,capacity*8L,352L);return 44;}
   catch(Exception e){Sequence(h).RecordFailure(e);Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_sequence_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int StartupSequenceFrame(IntPtr h,double dt,int effects,int work,int audio,int visual,int film,int actions,double x,double y,double scroll,int width,int height,double* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<88||!double.IsFinite(dt)||!double.IsFinite(x)||!double.IsFinite(y)||!double.IsFinite(scroll))return -1;
   try{var a=Sequence(h).Read(dt,effects,work,audio!=0,visual!=0,film!=0,actions,x,y,scroll,width,height);fixed(double* p=a)Buffer.MemoryCopy(p,dest,capacity*8L,704L);return 88;}
   catch(Exception e){Sequence(h).RecordFailure(e);Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_sequence_data",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr StartupSequenceData(IntPtr h,int attr,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;if(h==IntPtr.Zero)return IntPtr.Zero;
   try{var a=Sequence(h).Data(attr);*length=Buffer.ByteLength(a);var lease=GCHandle.Alloc(a,GCHandleType.Pinned);*data=(void*)lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);}
   catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_sequence_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseStartupSequence(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
  static StartupFlight1160 Startup(IntPtr h){return (StartupFlight1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_startup_flight_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenStartupFlight(int final,double* seed){
   if(seed==null||(final!=0&&final!=1))return IntPtr.Zero;
   try{var a=new double[4];fixed(double* p=a)Buffer.MemoryCopy(seed,p,32L,32L);return GCHandle.ToIntPtr(GCHandle.Alloc(new StartupFlight1160(final==1,a)));}
   catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_flight_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int StartupFlightFrame(IntPtr h,double dt,double yaw,double pitch,double mix,double zoom,int solar,double aspect,double* dest,int capacity){
   if(h==IntPtr.Zero||dest==null||capacity<44||!double.IsFinite(dt)||!double.IsFinite(yaw)||!double.IsFinite(pitch)||!double.IsFinite(mix)||!double.IsFinite(zoom)||!double.IsFinite(aspect))return -1;
   try{var a=Startup(h).Read(dt,yaw,pitch,mix,zoom,solar!=0,aspect);fixed(double* p=a)Buffer.MemoryCopy(p,dest,capacity*8L,352L);return 44;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_flight_data",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr StartupFlightData(IntPtr h,int attr,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;if(h==IntPtr.Zero)return IntPtr.Zero;
   try{var a=Startup(h).Data(attr);*length=Buffer.ByteLength(a);var lease=GCHandle.Alloc(a,GCHandleType.Pinned);*data=(void*)lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);}
   catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_startup_flight_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseStartupFlight(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
  [UnmanagedCallersOnly(EntryPoint="np_transition_policy",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TransitionPolicy(IntPtr h,int* values,int capacity){
   if(h==IntPtr.Zero||values==null||capacity<4)return -1;
   try{var a=Session(h).TransitionPolicy();fixed(int* p=a)Buffer.MemoryCopy(p,values,capacity*4L,16);return 4;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_transition_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenTransition(int style){try{return GCHandle.ToIntPtr(GCHandle.Alloc(new TransitionWorld1160(style)));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}}
  [UnmanagedCallersOnly(EntryPoint="np_transition_next",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TransitionNext(IntPtr h,int* info,int capacity){if(h==IntPtr.Zero||info==null||capacity<5)return -1;try{var w=Transition(h);int n=w.Next();if(n>0){var a=w.Info();fixed(int* p=a)Buffer.MemoryCopy(p,info,capacity*4L,20);}return n;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_transition_data",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr TransitionData(IntPtr h,int attr,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;
   if(h==IntPtr.Zero)return IntPtr.Zero;
   try{var a=Transition(h).Data(attr);if(a==null||a.Length==0)return IntPtr.Zero;*length=Buffer.ByteLength(a);var lease=GCHandle.Alloc(a,GCHandleType.Pinned);*data=(void*)lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);}
   catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_transition_release_mirror",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void TransitionReleaseMirror(IntPtr h){if(h!=IntPtr.Zero)Transition(h).ReleaseMirror();}
  [UnmanagedCallersOnly(EntryPoint="np_transition_bind",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TransitionBind(IntPtr h,IntPtr core){if(h==IntPtr.Zero||core==IntPtr.Zero)return -1;try{return Session(core).BindTransition(Transition(h))?1:0;}catch(Exception e){Console.Error.WriteLine(e);return -2;}}
  [UnmanagedCallersOnly(EntryPoint="np_transition_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TransitionFrame(IntPtr h,IntPtr core,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||core==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] a;int n=Session(core).ReadTransition(Transition(h),phase,out a);
    if(n>0&&target!=null&&capacity>=n)fixed(float* p=a)Buffer.MemoryCopy(p,target,capacity*4L,n*4L);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_transition_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseTransition(IntPtr h){if(h!=IntPtr.Zero){Transition(h).Dispose();GCHandle.FromIntPtr(h).Free();}}
  static TrophyWorld1160 Trophy(IntPtr h){return (TrophyWorld1160)GCHandle.FromIntPtr(h).Target;}
  [UnmanagedCallersOnly(EntryPoint="np_trophy_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenTrophy(int style){
   try{return GCHandle.ToIntPtr(GCHandle.Alloc(new TrophyWorld1160(style)));}catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_info",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophyInfo(IntPtr h,int* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{var a=Trophy(h).Info();if(target!=null&&capacity>=a.Length)fixed(int* src=a)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)a.Length*4);return a.Length;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_data",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr TrophyData(IntPtr h,int part,int attr,void** data,int* length){
   if(data==null||length==null)return IntPtr.Zero;*data=null;*length=0;
   if(h==IntPtr.Zero)return IntPtr.Zero;
   try{var a=Trophy(h).Data(part,attr);if(a==null||a.Length==0)return IntPtr.Zero;*length=Buffer.ByteLength(a);var lease=GCHandle.Alloc(a,GCHandleType.Pinned);*data=(void*)lease.AddrOfPinnedObject();return GCHandle.ToIntPtr(lease);}
   catch(Exception e){Console.Error.WriteLine(e);*length=-1;return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_sample",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophySample(IntPtr h,float time,float* dst,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(time)||dst==null||capacity<38)return -1;
   try{float[] a=Trophy(h).Sample(time);fixed(float* p=a)Buffer.MemoryCopy(p,dst,capacity*4L,38*4L);return 38;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_linked",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophyLinked(IntPtr h,float* portal,float* camera,float* dst,int capacity){
   if(h==IntPtr.Zero||portal==null||camera==null||dst==null||capacity<38)return -1;
   try{var owner=Trophy(h);var p=owner.PortalScratch;var c=owner.CameraScratch;for(int i=0;i<24;i++){p[i]=portal[i];if(!float.IsFinite(p[i]))return -1;}for(int i=0;i<12;i++){c[i]=camera[i];if(!float.IsFinite(c[i]))return -1;}if(p[3]<=0)return -1;
    var a=owner.Linked(p,c);fixed(float* src=a)Buffer.MemoryCopy(src,dst,capacity*4L,38*4L);return 38;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_flight",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophyFlight(IntPtr h,IntPtr core,float* portal,float* previous,float* camera,float aspect,float planetScale,float shipScale,float* dst,int capacity){
   if(h==IntPtr.Zero||core==IntPtr.Zero||portal==null||previous==null||camera==null||dst==null||capacity<104||!float.IsFinite(aspect)||aspect<=0||!float.IsFinite(planetScale)||planetScale<=0||!float.IsFinite(shipScale)||shipScale<=0)return -1;
   try{var owner=Trophy(h);var p=owner.PortalScratch;var c=owner.CameraScratch;var prev=owner.FlightPrevious;
    for(int i=0;i<24;i++){p[i]=portal[i];prev[i]=previous[i];if(!float.IsFinite(p[i])||!float.IsFinite(prev[i]))return -1;}for(int i=0;i<12;i++){c[i]=camera[i];if(!float.IsFinite(c[i]))return -1;}
    float[] a;int n=owner.Flight(Session(core),p,prev,c,aspect,planetScale,shipScale,out a);
    if(n>0)fixed(float* src=a)Buffer.MemoryCopy(src,dst,capacity*4L,n*4L);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_sequence",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophySequence(IntPtr h,IntPtr core,int approachStarted,float* dst,int capacity){
   if(h==IntPtr.Zero||core==IntPtr.Zero||approachStarted<0||approachStarted>1||dst==null||capacity<64)return -1;
   try{float[] a;int n=Trophy(h).Sequence(Session(core),approachStarted!=0,out a);
    if(n>0&&capacity>=n)fixed(float* src=a)Buffer.MemoryCopy(src,dst,capacity*4L,n*4L);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_boss_frame",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int TrophyBossFrame(IntPtr h,IntPtr core,float* dst,int capacity){
   if(h==IntPtr.Zero||core==IntPtr.Zero||dst==null||capacity<20)return -1;
   try{float[] a;int n=Trophy(h).Boss(Session(core),out a);
    if(n>0&&capacity>=n)fixed(float* src=a)Buffer.MemoryCopy(src,dst,capacity*4L,n*4L);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_trophy_release_meshes",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void ReleaseTrophyMeshes(IntPtr h){if(h!=IntPtr.Zero)Trophy(h).ReleaseMeshes();}
  [UnmanagedCallersOnly(EntryPoint="np_trophy_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseTrophy(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
  [UnmanagedCallersOnly(EntryPoint="np_core_portal_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadPortalFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadPortalFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_special_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadSpecialFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadSpecialFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_dome_options",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int DomeOptions(IntPtr h,int* options,int count){
   if(h==IntPtr.Zero||options==null||count!=16)return -1;
   try{var data=new int[16];for(int i=0;i<16;i++)data[i]=options[i];return Session(h).ConfigureDome(data)?1:0;}
   catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_dome_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadDomeFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadDomeFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_defense_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadDefenseFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadDefenseFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_searchlights_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadSearchlightFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadSearchlightFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_smoke_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadSmokeFrame(IntPtr h,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadSmokeFrame(out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_vortex_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadVortexFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadVortexFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_dust_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadDustFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadDustFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_burrow_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadBurrowFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadBurrowFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_robot_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadRobotFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).ReadRobotFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_relay_fx_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadRelayFxFrame(IntPtr h,float phase,float x,float y,float z,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).RelayFxFrame(phase,x,y,z,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_relay_fx_reflected",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadRelayFxReflected(IntPtr h,float phase,float x,float y,float z,float* planes,float* target,int capacity){
   if(h==IntPtr.Zero||planes==null||capacity<0||(target==null&&capacity!=0))return -1;
   try{var session=Session(h);var scratch=session.RelayMirrorPlanes;for(int i=0;i<24;i++)scratch[i]=planes[i];
    float[] data;int n=session.RelayFxReflected(phase,x,y,z,scratch,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_relay_lights_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadRelayLights(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).RelayLights(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_relay_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadRelayFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{float[] data;int n=Session(h).RelayFrame(phase,out data);
    if(target==null||capacity<n||n==0)return n;
    fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_fracture_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadFractureFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).ReadFractureFrame(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_lance_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadLanceFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).ReadLanceFrame(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_gold_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadGoldFrame(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).ReadGoldFrame(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_depth_sprite_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadDepthSprites(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).ReadDepthSprites(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_core_boss_engine_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadBossEngine(IntPtr h,float phase,float* target,int capacity){
   if(h==IntPtr.Zero||!float.IsFinite(phase)||phase<0||phase>1||capacity<0||(capacity>0&&target==null))return -1;
   try{float[] data;int n=Session(h).BossEngineFrame(phase,out data);
    if(n>0&&target!=null&&capacity>=n){fixed(float* src=data)Buffer.MemoryCopy(src,target,(long)capacity*4,(long)n*4);}
    return n;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  sealed class PlanetPoseBox1160 {
   internal readonly Asteroidy.PlanetPose1160 Pose;
   internal readonly Asteroidy.NPPlanetNodePose1160[] Rows;
   internal PlanetPoseBox1160(int id){
    int bytes;var source=(byte[])CoreAssets.Open((AssetId)id,out bytes);
    Pose=new Asteroidy.PlanetPose1160(id,source);Rows=new Asteroidy.NPPlanetNodePose1160[Pose.NodeCount];
   }
  }
  [UnmanagedCallersOnly(EntryPoint="np_planet_pose_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenPlanetPose(int id,int* count,float* bounds){
   if(count==null||bounds==null)return IntPtr.Zero;
   *count=0;
   try{var b=new PlanetPoseBox1160(id);var p=b.Pose;*count=p.NodeCount;
    bounds[0]=p.CenterX;bounds[1]=p.CenterY;bounds[2]=p.CenterZ;bounds[3]=p.Radius;
    return GCHandle.ToIntPtr(GCHandle.Alloc(b));
   }catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_planet_pose_read",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadPlanetPose(IntPtr h,float seconds,int animated,Asteroidy.NPPlanetNodePose1160* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||(target==null&&capacity!=0))return -1;
   try{var b=(PlanetPoseBox1160)GCHandle.FromIntPtr(h).Target;int count=b.Rows.Length;
    if(target==null||capacity<count)return count;
    b.Pose.Read(seconds,animated!=0,b.Rows);
    fixed(Asteroidy.NPPlanetNodePose1160* src=b.Rows)Buffer.MemoryCopy(src,target,(long)capacity*sizeof(Asteroidy.NPPlanetNodePose1160),(long)count*sizeof(Asteroidy.NPPlanetNodePose1160));
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_planet_pose_read_clip",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static int ReadPlanetPoseClip(IntPtr h,float seconds,int clip,Asteroidy.NPPlanetNodePose1160* target,int capacity){
   if(h==IntPtr.Zero||capacity<0||clip<0||clip>1||(target==null&&capacity!=0))return -1;
   try{var b=(PlanetPoseBox1160)GCHandle.FromIntPtr(h).Target;int count=b.Rows.Length;
    if(target==null||capacity<count)return count;
    b.Pose.Read(seconds,true,clip,b.Rows);
    fixed(Asteroidy.NPPlanetNodePose1160* src=b.Rows)Buffer.MemoryCopy(src,target,(long)capacity*sizeof(Asteroidy.NPPlanetNodePose1160),(long)count*sizeof(Asteroidy.NPPlanetNodePose1160));
    return count;
   }catch(Exception e){Console.Error.WriteLine(e);return -2;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_planet_pose_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void ClosePlanetPose(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
  // Lease pins original asset bytes or typed geometry until GPU upload completes.
  // Never retain its pointer after np_asset_close; no persistent secondary copies.
  [UnmanagedCallersOnly(EntryPoint="np_asset_open",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static IntPtr OpenAsset(int id,IntPtr* data,int* length){
   if(data==null||length==null)return IntPtr.Zero;
   *data=IntPtr.Zero;*length=0;
   try{
    int bytes;var source=CoreAssets.Open((AssetId)id,out bytes);
    var h=GCHandle.Alloc(source,GCHandleType.Pinned);
    *data=h.AddrOfPinnedObject();*length=bytes;return GCHandle.ToIntPtr(h);
   }catch(Exception e){Console.Error.WriteLine(e);return IntPtr.Zero;}
  }
  [UnmanagedCallersOnly(EntryPoint="np_asset_close",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void CloseAsset(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
  [UnmanagedCallersOnly(EntryPoint="np_core_destroy",CallConvs=new[]{typeof(CallConvCdecl)})]
  public static void Destroy(IntPtr h){if(h!=IntPtr.Zero)GCHandle.FromIntPtr(h).Free();}
 }
}
#endif

