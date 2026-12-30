from pathlib import Path
import shlex,os,re,subprocess
root=Path(__file__).resolve().parents[1]
pc=root/'pc_reference';lab=root/'lab';rt=pc/'SteamOS/runtime';working=pc/'SteamOS'
ov=root/'ios_candidate/InteropNP1160/overlays';gen=lab/'core_generated';gen.mkdir(exist_ok=True)
def method_swap(src,signature,body):
 start=src.index(signature); startbrace=src.index('{',start);depth=1;end=startbrace+1
 while depth:
  c=src[end];depth+=(c=='{')-(c=='}');end+=1
 return src[:startbrace]+body+src[end:]
# Extract the exact PC camera method into one GPU-independent kernel. The
# candidate desktop renderer delegates to it too, so no second camera formula.
world=pc/'Shared/Gameplay/WorldView1054.cs'
world_src=world.read_text()
def extract_method(src,signature):
    start=src.index(signature);pos=src.index('{',start);depth=1;end=pos+1
    while depth:
        c=src[end];depth+=(c=='{')-(c=='}');end+=1
    return src[start:end]
sig='void BossArrivalView1103(Game g,Game.CameraFrame67 camera)'
camera_src=extract_method(world_src,sig)
camera_body=camera_src[camera_src.index('{'):].replace('IP star=new IP(solarWorldDirection720[0],solarWorldDirection720[1],solarWorldDirection720[2]);','// The identical world-space sun is explicitly supplied by the caller.')
camera_kernel='''using System;
using IP=Asteroidy.IntroScene41.P;
namespace Asteroidy {
internal static class BossCamera1160 {
'''+'\n'+extract_method(world_src,'static float ArrivalEase1103(float x)')+'\n'+extract_method(world_src,'static IP ArrivalArc1103(IP a,IP b,float t)')+'\n'+'''internal static void Compute(Game g,Game.CameraFrame67 camera,bool BossFilmCamera1103,bool portalApproachDrawing897,float MissionPlanetScale,float MissionEnemyScale,float Shell67,IP star,ref IP sphereEye67,float[] introView,out float BossFilmWeight1103)
'''+camera_body+'} }\n'
camera_file=gen/'BossCamera1160.cs';camera_file.write_text(camera_kernel)
def replace_camera(s):
 return method_swap(s,sig,'''{
  BossCamera1160.Compute(g,camera,BossFilmCamera1103,portalApproachDrawing897,MissionPlanetScale,MissionEnemyScale,Shell67,
   new IP(solarWorldDirection720[0],solarWorldDirection720[1],solarWorldDirection720[2]),ref sphereEye67,introView,out BossFilmWeight1103);
 }''')
# Likewise, the actual AETHER geometry is one kernel shared with the
# original renderer. Extract complete lattice/crystal/filament generation.
ae_src=(working/'src/GpuAether673.cs').read_text()
ae_sig='void PrepareAether673()'
ae_start=ae_src.index('static readonly int[] AetherIcoFaces673=')
ae_end=ae_src.index(ae_sig)
ae_helpers=ae_src[ae_start:ae_end].replace("static void AetherIco673(","internal static void AetherIco673(")
ae_method=extract_method(ae_src,ae_sig)
ae_body=ae_method[ae_method.index('{'):].replace('if(aetherPlanetData673!=null)return;','')
for statement in ('aetherPlanetCount673=aetherPlanetData673.Length/9;','aetherCrystalVertices673=aetherCrystalData673.Length/9;','aetherArcVertices673=aetherArcData673.Length/9;'):
    assert statement in ae_body
    ae_body=ae_body.replace(statement,'')
ae_file=gen/'AetherGeometry1160.cs'
ae_file.write_text('using System;using System.Collections.Generic;namespace Asteroidy { internal static class AetherGeometry1160 {\n'+
    'const int AetherTriangles673=GpuRenderer.AetherTriangles673,AetherCrystalCount673=GpuRenderer.AetherCrystalCount673;\n'+ae_helpers+
    'internal static void Build(out float[] aetherPlanetData673,out float[] aetherCrystalData673,out float[] aetherArcData673)'+ae_body+'} }\n')
def replace_aether(s):
    # Remove pure helpers now owned by the kernel, then delegate.
    s=s[:s.index('static readonly int[] AetherIcoFaces673=')]+'''static void AetherIco673(int subdivisions,out List<float[]> vertices,out List<int[]> faces){AetherGeometry1160.AetherIco673(subdivisions,out vertices,out faces);}
  '''+s[s.index(ae_sig):]
    return method_swap(s,ae_sig,'''{
     if(aetherPlanetData673!=null)return;
     AetherGeometry1160.Build(out aetherPlanetData673,out aetherCrystalData673,out aetherArcData673);
     aetherPlanetCount673=aetherPlanetData673.Length/9;
     aetherCrystalVertices673=aetherCrystalData673.Length/9;
     aetherArcVertices673=aetherArcData673.Length/9;
    }''')
# Sphere surface stamp is shared between native presentation and the old
# desktop renderer. It is the original PC basis with explicit shell radius.
sphere_src=(working/'src/GpuSphere67.cs').read_text()
stamp_sig='void BuildSphereStamp(V p,float angle,float scale,float lift,float[] matrix)'
stamp=extract_method(sphere_src,stamp_sig)
stamp_body=stamp[stamp.index('{'):].replace('Shell67+lift','shell+lift')
stamp_file=gen/'SphereStamp1160.cs'
stamp_file.write_text('using IP=Asteroidy.IntroScene41.P;namespace Asteroidy{internal static class SphereStamp1160{internal static void Build(V p,float angle,float scale,float lift,float shell,float[] matrix)'+stamp_body+'} }\n')
def replace_stamp(s):
    return method_swap(s,stamp_sig,'{SphereStamp1160.Build(p,angle,scale,lift,Shell67,matrix);}')
# Current combat rock matrices, as used for main/mirror/shadow instancing.
rock_src=(working/'src/GpuRockInstancing75.cs').read_text()
rock_sig='void BuildRockInstance75(Rock rock,float[] instances,int index)'
rock=extract_method(rock_src,rock_sig)
rock_body=rock[rock.index('{'):].replace('RockView1153(rock)','pose').replace('RockWorldScale','worldScale').replace('Shell67','shell')
# Enemy combat stamp: the normal surface route shares the same extracted
# source. Keep the existing desktop carrier-specific path for its own branch.
enemy_sig='void BuildEnemyFighterStamp(Game game,Bug fighter,float[] matrix)'
enemy=extract_method(sphere_src,enemy_sig)
enemy_body=enemy[enemy.index('{'):].replace('var pose=BugView1153(fighter);','').replace('PilotView1054(game,false).Position','pilot')
enemy_body=enemy_body.replace('EnemyWorldScale','worldScale').replace('BuildCarrierFighterStamp(game,fighter,angle,scale,matrix);','SphereStamp1160.Build(pose.Position,angle,scale,0f,shell,matrix);').replace('||game.CarrierInTransit758(fighter)','')
triangle_src=(working/'src/GpuTriangleRocks774.cs').read_text()
triangle_sig='internal static int TriangleRockVariant774(Rock r)'
triangle=extract_method(triangle_src,triangle_sig)
orbit_file=gen/'OrbitRockPose1160.cs'
orbit_file.write_text('using System; namespace Asteroidy{public static class OrbitRockPose1160{\n'+
    extract_method(triangle_src,'internal static float TriangleOrbitHash778').replace('internal static','public static',1)+'\n'+
    extract_method(triangle_src,'internal static void TriangleOrbitPose778').replace('internal static','public static',1)+'} }')
def replace_triangle(s):
    s=method_swap(s,triangle_sig,'{return ActorStamp1160.TriangleRockVariant774(r);}')
    s=method_swap(s,'internal static float TriangleOrbitHash778(float n)','{return OrbitRockPose1160.TriangleOrbitHash778(n);}')
    return method_swap(s,'internal static void TriangleOrbitPose778(int id,float time,float[] dst,int at,out int variant)','{OrbitRockPose1160.TriangleOrbitPose778(id,time,dst,at,out variant);}')

actor_file=gen/'ActorStamp1160.cs'
actor_file.write_text('using System;using IP=Asteroidy.IntroScene41.P;namespace Asteroidy{internal static class ActorStamp1160{\n'+
    'internal static void Rock(Rock rock,Game.Motion1153 pose,float worldScale,float shell,float[] instances,int index)'+rock_body+
    '\ninternal static void Enemy(Bug fighter,Game.Motion1153 pose,V pilot,float worldScale,float shell,float[] matrix)'+enemy_body+'\n'+triangle+'} }\n')
# Original C# carrier transfer pose from one shared source. Render-only view.
carrier_file=gen/'CarrierFighter1160.cs'
carrier_pose=extract_method(sphere_src,'internal void CarrierFlightPose758(')
carrier_pose=carrier_pose.replace('internal void CarrierFlightPose758(Game game,Bug fighter,float landingHeading,','internal static void CarrierFlightPose758(Game game,Bug fighter,float landingHeading,float clock,float worldScale,float shell,').replace('WorldTime1054(game)','clock').replace('   float worldScale=MissionPlanetScale523(100f)*MissionPlanetScale;','').replace('Shell67','shell')
carrier_stamp=extract_method(sphere_src,'void BuildCarrierFighterStamp(')
carrier_stamp=carrier_stamp.replace('void BuildCarrierFighterStamp(Game game,Bug fighter,float angle,float scale,float[] matrix)','internal static void Stamp(Game game,Bug fighter,Game.Motion1153 pose,V pilot,float clock,float worldScale,float shell,float unit,float[] matrix)').replace('   if(!game.CarrierInTransit758(fighter)){BuildSphereStamp(BugView1153(fighter).Position,angle,scale,0f,matrix);return;}','   float angle=pose.Angle;if(fighter.Shooter71<0&&!fighter.FlightReady){V dir=Sphere67.Delta(pilot,pose.Position);angle=(float)Math.Atan2(dir.Y,dir.X);}float scale=unit*(fighter.Shooter71>=0?9:(fighter.Hunter?20:16));').replace('CarrierFlightPose758(game,fighter,angle,out','CarrierFlightPose758(game,fighter,angle,clock,worldScale,shell,out')
carrier_file.write_text('using System;using IP=Asteroidy.IntroScene41.P;namespace Asteroidy{internal static class CarrierFighter1160{\n'+extract_method(sphere_src,'static void CarrierPath758(')+extract_method(sphere_src,'static IP CarrierRotateAxis758(')+extract_method(sphere_src,'static IP CarrierTransportDorsal758(')+carrier_pose+carrier_stamp+'} }')
def replace_rock(s):
    return method_swap(s,rock_sig,'{ActorStamp1160.Rock(rock,RockView1153(rock),RockWorldScale,Shell67,instances,index);}')
def replace_actor_stamps(s):
    s=replace_stamp(s)
    index=s.index('{',s.index(enemy_sig))+1
    return s[:index]+'''
    if(!game.CarrierInTransit758(fighter)){
      ActorStamp1160.Enemy(fighter,BugView1153(fighter),PilotView1054(game,false).Position,EnemyWorldScale,Shell67,matrix);return;
    }
'''+s[index:]
# Source NP1114 muzzle alignment: one pure kernel, candidate renderer delegates.
socket_sig='internal static IP PlayerSocket1114(int asset,int side)'
muzzle_sig='internal IP PlayerMuzzle1114(Game.ViewPilot1054 pose,int asset,int side)'
weight_sig='internal static float TwinOffsetWeight1114(float age)'
muzzle=extract_method(world_src,muzzle_sig)
muzzle_body=muzzle[muzzle.index('{'):].replace('Shell67','shell').replace('WorldUnitScale','unit').replace('MissionShipScale472','scale')
muzzle_file=gen/'ProjectileMuzzle1160.cs'
combat_src=(working/'src/Combat69.cs').read_text()
shot_tint_sig='internal static Color ShotTint69(int kind)'
trail_sig='internal static float FriendlyTrailTime707(Game g)'
muzzle_file.write_text('using System;using System.Drawing;using IP=Asteroidy.IntroScene41.P;namespace Asteroidy{internal static class ProjectileMuzzle1160{\n'+extract_method(world_src,socket_sig)+'\n'+extract_method(world_src,weight_sig)+'\ninternal static IP Muzzle(Game.ViewPilot1054 pose,int asset,int side,float shell,float unit,float scale)'+muzzle_body+'\n'+extract_method(combat_src,shot_tint_sig)+'\n'+extract_method(combat_src,trail_sig)+'\n'+extract_method((working/'src/BossWeapons158.cs').read_text(),'internal static Color SpecialColor158(int type)')+'} }\n')
def replace_world(s):
    s=replace_camera(s)
    s=method_swap(s,socket_sig,'{return ProjectileMuzzle1160.PlayerSocket1114(asset,side);}')
    s=method_swap(s,weight_sig,'{return ProjectileMuzzle1160.TwinOffsetWeight1114(age);}')
    return method_swap(s,muzzle_sig,'{return ProjectileMuzzle1160.Muzzle(pose,asset,side,Shell67,WorldUnitScale,MissionShipScale472);}')
# Generate source geometry for the AMIGA bonus and MORPH terminal shards.
# All position, normal, colour and tessellation functions are copied exactly
# from the original PC code; no bitmap or native OpenGL calls are rooted.
planet_src=(working/'src/PlanetMesh.cs').read_text()
intro_src=(working/'src/GpuIntro41.cs').read_text()
amiga_fields=sphere_src[sphere_src.index('static readonly string[] AmigaGlyphs263='):sphere_src.index('static int AmigaGlyphIndex263')]
amiga_helpers='\n'.join(extract_method(sphere_src,x) for x in ('static int AmigaGlyphIndex263','static IP AmigaSpherePoint263','static void AmigaTriangle263','static IP AmigaBadgePoint268','internal float[] AmigaRockVertices263()','float[] RockVertices75(int shape)'))
stone_helpers=intro_src[intro_src.index('static readonly IP[] introIco='):intro_src.index('void PrepareIntroBelt()')]
boing_helpers='\n'.join([extract_method(planet_src,x) for x in ('static P Cross(P a,P b)','static float Dot(P a,P b)','void Vertex(P p,P n,Color c)','void Triangle(P a,P b,P c,Color color,bool terrain)','static P BoingPoint263','void BuildBoingBall263()')])
cargo_src=(working/'src/GpuCargo714.cs').read_text()
traffic_file=gen/'OrbitTraffic1160.cs'
traffic_file.write_text('using System; namespace Asteroidy{public static class OrbitTraffic1160{\n'+
    extract_method(cargo_src,'internal static void CargoFlight714').replace('internal static','public static',1)+'\n'+
    extract_method(cargo_src,'internal static void ClearCargoOrbit').replace('internal static','public static',1)+
    """public static void Read(float time,int mission,float surface,float cargoBound,float[] values){
    float envelope=surface*IntroScene41.PlanetOrbitEnvelope(mission),x,y,z,yaw,size;
    CargoFlight714(time,mission,out x,out y,out z,out yaw,out size);ClearCargoOrbit(envelope,cargoBound,ref x,ref y,ref z);
    values[0]=x;values[1]=y;values[2]=z;values[3]=yaw;values[4]=size;values[5]=5f*(float)Math.Sin(time*.16f+mission);
    CarrierOrbit758.Flight(time,mission,out x,out y,out z,out yaw,out size);
    values[6]=x;values[7]=y;values[8]=z;values[9]=yaw;values[10]=size;values[11]=-19f;values[12]=14f;values[13]=-.228f;
    var arc=StationArc1087.Gameplay(envelope,mission);var p=arc.At(time);
    values[14]=p.X;values[15]=p.Y;values[16]=p.Z;values[17]=arc.Size;values[18]=(.44f+.09f*(mission%3))*57.29578f;values[19]=time*.42f+mission*13f;
    }} }""")
legacy_file=gen/'LegacyGeometry1160.cs'
legacy_file.write_text('using System;using System.Drawing;using System.Collections.Generic;using IP=Asteroidy.IntroScene41.P;using P=Asteroidy.PlanetMesh.P;namespace Asteroidy{internal sealed class LegacyGeometry1160{\n'+
    'float[] amigaRockVertices263;readonly float[][] sphereRocks67=new float[80][];readonly List<float> vertices=new List<float>();const int BoingRows263=10,BoingCols263=20,BoingSplit263=4;\n'+amiga_fields+amiga_helpers+stone_helpers+boing_helpers+
    'internal float[] Planet(){BuildBoingBall263();return vertices.ToArray();} internal float[] Rocks(){var all=new List<float>();for(int i=0;i<80;i++)all.AddRange(RockVertices75(i));return all.ToArray();}} }')
# iOS has no permitted subprocess worker. Execute the exact original MusicSynth
# / EventHorizon generator and PCM writer in the existing preparation thread.
def mobile_music_bank(s):
 signature='static void GenerateExternal(int v,string path,string pause,string assembly,Action poll,Action<int> work=null,bool library973=false)'
 body='''{lock(mobileSynthesisGate65){
  CompactMobileAudio66();
  Action check=delegate{if(closing)throw new OperationCanceledException();if(poll!=null)poll();while(!library973&&!String.IsNullOrEmpty(pause)&&File.Exists(pause)){if(closing)throw new OperationCanceledException();Thread.Sleep(25);}};
  check();MusicWork955.Start(delegate(int units){check();if(work!=null)work(units);});
  try{
   Action<string> progress=delegate(string status){check();if(library973)EventHorizon973.Report(status);else Status=status;};
   RenderAudioMobile66(v,path,check,progress,library973);
  }finally{MusicWork955.Stop();CompactMobileAudio66();}
 }}'''
 helper='''static class MusicBank { static readonly object mobileSynthesisGate65=new object();
  static void CompactMobileAudio66(){System.Runtime.GCSettings.LargeObjectHeapCompactionMode=System.Runtime.GCLargeObjectHeapCompactionMode.CompactOnce;GC.Collect(2,GCCollectionMode.Forced,true,true);}
  [System.Runtime.CompilerServices.MethodImpl(System.Runtime.CompilerServices.MethodImplOptions.NoInlining)]
  static void RenderAudioMobile66(int v,string path,Action check,Action<string> progress,bool library973){
   short[] pcm=library973?EventHorizonSynth973.Generate(progress):MusicSynth.Generate(v,progress);
   MusicWork955.Phase(980,999);
   using(FileStream output=File.Create(path)){byte[] bytes=new byte[65536];int total=pcm.Length*2;for(int at=0;at<total;){check();int count=Math.Min(bytes.Length,total-at);Buffer.BlockCopy(pcm,at,bytes,0,count);output.Write(bytes,0,count);at+=count;MusicWork955.Advance(at,total);}}
  }'''
 s=method_swap(s,signature,body).replace("static class MusicBank {",helper).replace("static void PrepareCore(Action<int,string> progress,bool all,bool startupPriority){","static void PrepareCore(Action<int,string> progress,bool all,bool startupPriority){PhoneStartupActive=false;").replace("Assembly.GetExecutingAssembly().Location","String.Empty").replace('else if(startupPriority){GenerateStartupExternal(v,cached,progress);}', 'else if(startupPriority){GenerateStartupExternal(v,cached,progress);GC.Collect();}')
 # Preserve the original bank and generator. Phone-only startup validates
 # all existing cache files, synthesizes the menu track only (cinematic cue is the original PrepareIntro913); long albums stay in library on demand. Subsequent demands invoke same generator.
 insert=s.index(' static string Quote(string value)')
 phone="""
 internal static bool PhoneStartupActive;
 internal static void PreparePhoneStartup(Action<int,string> progress){
  PrepareIntro913();Dispose();PhoneStartupActive=true;closing=false;allowed=true;wanted=-1;gate.Set();persistentCache=true;
  directory=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"NebulancePrime","music-cache-v708");
  Directory.CreateDirectory(directory);pauseFile=Path.Combine(directory,"pause");if(File.Exists(pauseFile))File.Delete(pauseFile);
  for(int i=0;i<MusicSynth.StartupCount;i++){
   string cached=Path.Combine(directory,CacheName(i));
   if(File.Exists(cached)&&new FileInfo(cached).Length==(long)MusicSynth.Frames(i)*4)lock(sync)tracks[i]=cached;
  }
  PreparePhoneTrack(0,progress);
 }
 internal static bool PhoneStartupReady{get{return IsReady(0);}}
 internal static int PhoneStartupWork955{get{lock(sync){
  int total=0,work=0;foreach(int i in new[]{0}){int weight=MusicWork955.Weight(i);total+=weight*1000;work+=weight*(tracks[i]!=null?1000:i==startupWorkIndex?startupWorkValue:0);}
  return (int)((long)work*MusicWork955.Total/total);
 }}}
 internal static int PhoneDemandWork955{get{lock(sync)return startupWorkIndex<0?0:startupWorkValue;}}
 internal static void PreparePhoneTrack(int track,Action<int,string> progress){
  int i=MusicSynth.CatalogIndex(track);if(i<0||i>=MusicSynth.StartupCount||CatalogReady(i))return;
  if(closing||directory==null)throw new OperationCanceledException();
  string path=Path.Combine(directory,CacheName(i));
  if(File.Exists(path)&&new FileInfo(path).Length==(long)MusicSynth.Frames(i)*4){lock(sync)tracks[i]=path;return;}
  GenerateStartupExternal(i,path,progress);GC.Collect();
 }
 """
 return s[:insert]+phone+s[insert:]
def mobile_startup_playlist(s):
 old='internal StartupPlaylist():this(MusicBank.Open,MusicBank.IsReady){}'
 new='internal StartupPlaylist():this(MusicBank.Open,MusicBank.IsReady){if(MusicBank.PhoneStartupActive&&!MusicBank.IsReady(16))current=0;}'
 assert old in s;s=s.replace(old,new,1)
 old='current=current==16?17:16;'
 new='current=current==0?0:current==16?(MusicBank.PhoneStartupActive&&!ready(17)?16:17):16;'
 assert old in s;s=s.replace(old,new,1)
 return s
def mobile_music_audio(s):
 old='return 1+(Math.Max(1,game.Level)-1)%(MusicSynth.CampaignCount-1);}'
 new='return CampaignTrackForLevel1161(game.Level);}'
 assert old in s;s=s.replace(old,new,1)
 i=s.index('  public MusicMix(){')
 return s[:i]+'  internal static int CampaignTrackForLevel1161(int level){return 1+(Math.Max(1,level)-1)%(MusicSynth.CampaignCount-1);}\n'+s[i:]
def mobile_gravity917(s):
 # Reuse the exact one-channel filter output in the repeated echo taps.
 a='static float[] Filter(float[] x,double lo,double hi,int order=2){var co=Coeff(lo,hi,order);var y=new float[x.Length];double z1=0,z2=0,w1=0,w2=0;'
 b='static float[] Filter(float[] x,double lo,double hi,int order=2){var y=new float[x.Length];FilterInto(x,y,lo,hi,order);return y;} static void FilterInto(float[] x,float[] y,double lo,double hi,int order=2){var co=Coeff(lo,hi,order);double z1=0,z2=0,w1=0,w2=0;'
 assert a in s;s=s.replace(a,b,1)
 a='y[i]=(float)q;}return y;}';assert a in s;s=s.replace(a,'y[i]=(float)q;}}',1)
 a='var m=Mono(dry);var outp=Bus();for(int k=1;k<=taps;k++){int d=(int)Math.Round(seconds*k*Rate);var v=Filter(m,lo,Math.Max(lo+200,hi*Math.Pow(fall,k-1)));'
 b='var m=Mono(dry);var outp=Bus();var v=new float[m.Length];for(int k=1;k<=taps;k++){int d=(int)Math.Round(seconds*k*Rate);FilterInto(m,v,lo,Math.Max(lo+200,hi*Math.Pow(fall,k-1)));'
 assert a in s;s=s.replace(a,b,1)
 # The PC reverb creates an extra complete stereo input. ReverbEcho owns its
 # already temporary mix, so reuse it while keeping RMS of the unmodified input.
 a='double wet,int seed,Action<string> progress){int n=(int)((rt+1)*Rate);'
 b='double wet,int seed,Action<string> progress,bool consumeInput=false){double referenceRms=Rms(dry);int n=(int)((rt+1)*Rate);'
 assert a in s;s=s.replace(a,b,1)
 a='var inp=Bus();for(int i=0;i<Frames;i++){float m=(dry[0][i]+dry[1][i])*.5f;for(int c=0;c<2;c++)inp[c][i]=.73f*dry[c][i]+.27f*m;}var o=new GravityConvolver916(n).Process(inp,ir,progress,"Pogłos II");Norm(o,wet*Rms(dry));return o;'
 b='var inp=consumeInput?dry:Bus();for(int i=0;i<Frames;i++){float left=dry[0][i],right=dry[1][i],m=(left+right)*.5f;inp[0][i]=.73f*left+.27f*m;inp[1][i]=.73f*right+.27f*m;}var o=new GravityConvolver916(n).Process(inp,ir,progress,"Pogłos II");Norm(o,wet*referenceRms);return o;'
 assert a in s;s=s.replace(a,b,1)
 a='var h=Hall(input,rt,hlo,hhi,wet,seed,progress);Add(b,e,1);Add(b,h,1);'
 b='GC.Collect();var h=Hall(input,rt,hlo,hhi,wet,seed,progress,true);input=null;Add(b,e,1);Add(b,h,1);'
 assert a in s;s=s.replace(a,b,1)
 a='chorus=null;MusicWork955.Phase(555,620);';assert a in s;s=s.replace(a,'chorus=null;GC.Collect();MusicWork955.Phase(555,620);',1)
 a='static void HP(float[][] b,double hz){for(int c=0;c<2;c++)b[c]=Filter(b[c],hz,0);}'
 b='static void HP(float[][] b,double hz){for(int c=0;c<2;c++)FilterInto(b[c],b[c],hz,0);}'
 assert a in s;s=s.replace(a,b,1)
 a='var chorus=Bus();for(int c=0;c<2;c++)for(int i=0;i<Frames;i++){double pos=i-Rate*(.019+.0045*Sin(T*.23*i/Rate+c*Math.PI/2));if(pos>=0){int j=(int)pos;double frac=pos-j;chorus[c][i]=(float)((1-frac)*retro[c][j]+frac*retro[c][j+1]);}}HP(chorus,260);Add(retro,chorus,.40);chorus=null;GC.Collect();'
 b='GC.Collect();var chorus=new float[Frames];for(int c=0;c<2;c++){Array.Clear(chorus,0,chorus.Length);for(int i=0;i<Frames;i++){double pos=i-Rate*(.019+.0045*Sin(T*.23*i/Rate+c*Math.PI/2));if(pos>=0){int j=(int)pos;double frac=pos-j;chorus[i]=(float)((1-frac)*retro[c][j]+frac*retro[c][j+1]);}}FilterInto(chorus,chorus,260,0);for(int i=0;i<Frames;i++)retro[c][i]+=(float)(chorus[i]*.40);}chorus=null;GC.Collect();'
 assert a in s;s=s.replace(a,b,1)
 # On a mobile device five simultaneous full-length stereo stems plus reverb
 # exceed practical resident memory. Preserve exact IEEE float samples in
 # two disposable temporary files, read in bounded blocks during final mix.
 stem="""
 sealed class MobileStem59:IDisposable {
  const int Block=16384;
  readonly string path;readonly System.IO.FileStream stream;
  readonly byte[] bytes=new byte[Block*4];readonly float[][] cache={new float[Block],new float[Block]};
  int current=-1;readonly int frames;
  public MobileStem59(float[][] source){
   frames=source[0].Length;if(source[1].Length!=frames)throw new ArgumentException("stereo stem");
   path=System.IO.Path.Combine(System.IO.Path.GetTempPath(),"np1160-stem-"+Guid.NewGuid().ToString("N")+".tmp");
   stream=new System.IO.FileStream(path,System.IO.FileMode.CreateNew,System.IO.FileAccess.ReadWrite,System.IO.FileShare.None,65536,System.IO.FileOptions.DeleteOnClose);
   try{for(int at=0;at<frames;at+=Block){int count=Math.Min(Block,frames-at);
    for(int c=0;c<2;c++){Buffer.BlockCopy(source[c],at*4,bytes,0,count*4);stream.Write(bytes,0,count*4);}
   }stream.Flush();}catch{Dispose();throw;}
  }
  public float Read(int channel,int frame){
   int block=frame/Block;if(block!=current){int at=block*Block,count=Math.Min(Block,frames-at);stream.Position=(long)at*8;
    for(int c=0;c<2;c++){int n=0;while(n<count*4){int k=stream.Read(bytes,n,count*4-n);if(k==0)throw new System.IO.EndOfStreamException("stem");n+=k;}Buffer.BlockCopy(bytes,0,cache[c],0,count*4);}
    current=block;
   }return cache[channel][frame%Block];
  }
  public void Dispose(){stream.Dispose();try{if(System.IO.File.Exists(path))System.IO.File.Delete(path);}catch{}}
 }
 """
 a='internal static short[] Generate(Action<string> progress){'
 assert a in s;s=s.replace(a,stem+a,1)
 a='Width(piano,-1.5,.20,180);GC.Collect();'
 b='Width(piano,-1.5,.20,180);using(var pianoSpool=new MobileStem59(piano)){piano=null;GC.Collect();'
 assert a in s;s=s.replace(a,b,1)
 a='var sid=Sid(progress);var retro=Bus();'
 b='var sid=Sid(progress);using(var sidSpool=new MobileStem59(sid)){sid=null;GC.Collect();var retro=Bus();'
 assert a in s;s=s.replace(a,b,1)
 a='(Math.Abs(sid[0][i])+Math.Abs(sid[1][i]))*.5f'
 b='(Math.Abs(sidSpool.Read(0,i))+Math.Abs(sidSpool.Read(1,i)))*.5f'
 assert a in s;s=s.replace(a,b,1)
 a='+piano[c][i]+bass[i]'
 b='+pianoSpool.Read(c,i)+bass[i]'
 assert a in s;s=s.replace(a,b,1)
 a='+sid[c][i]*duck[i]'
 b='+sidSpool.Read(c,i)*duck[i]'
 assert a in s;s=s.replace(a,b,1)
 a='return Master(pad,progress);'
 b='return Master(pad,progress);}}'
 assert a in s;s=s.replace(a,b,1)
 return s
def mobile_solar_audio(s):
 return method_swap(s,'internal static void MixEscorts1088(short[] target,SolarFlight track)','{SolarFilmKernels1160.MixEscorts1088(target,track);}').replace('  internal void Start(){lock(gate){wall.Restart();active=this;}}','  internal void Start(){lock(gate){wall.Restart();active=this;}}\n  internal void Suspend1160(){lock(gate){wall.Stop();}}\n  internal void Resume1160(){lock(gate){wall.Start();}}')

from night_trace64 import adapt as mobile_night_trace64

def stage66_verified_audio(name,original):
 from hashlib import sha256
 original_hash={
  'GravityAscent916.cs':'5359b73340514c5839dfa11e83a78d97ef0616eb26996109d7ae9e44eddc2e55',
  'GravityAscent917.cs':'92b6cd0a39d332937f2d048295a7a00e8928cd4e7ad602a9e435a3e3e49bebf6',
  'EventHorizonSynth973.cs':'fa0bdca918c9b7ac96aff5bae72b0a4cdb5af6dc859795bb6c6d93cf67a6632b',
 }
 if sha256(original.encode()).hexdigest()!=original_hash[name]:raise ValueError('Stage66 audio base differs: '+name)
 import tempfile
 with tempfile.TemporaryDirectory() as tmp:
  f=Path(tmp)/name;f.write_text(original)
  subprocess.run(['patch','--batch','--silent',str(f),str(lab/'stage66_patches'/(name+'.patch'))],check=True)
  stage66_hash,stage69_hash={
 'GravityAscent916.cs':('5a9afde3d5ead6952c8cab68e737e32d58385a3c8bc79a490c6b4c820ea47616','08ab85fd532bd7d4a0cb34d7d81aa72ea08643c2703b0c2a9394dc60240063af'),
 'GravityAscent917.cs':('cfbda7d0066787a444eba900e766504e83e8bcb05eb7d23d343eff4072ab5a11','7f699cfe666b32769f98916158ffef83515972bdb256d80049e74a8b95eb2e16'),
 'EventHorizonSynth973.cs':('dcc8349b99e69df898b631f16341496030f7ccd4bc26045fa1854ec6c07ec6cc','8f3f275e2adc7848fc76065d553702214318f1dba2218b8ce13dfbbac57a7e2f'),
 }[name]
  if sha256(f.read_bytes()).hexdigest()!=stage66_hash:raise ValueError('Stage69 input differs: '+name)
  subprocess.run(['patch','--batch','--silent',str(f),str(lab/'stage69_patches'/(name+'.patch'))],check=True)
  if sha256(f.read_bytes()).hexdigest()!=stage69_hash:raise ValueError('Stage69 output differs: '+name)
  return f.read_text()
def mobile_hud_localization70(s):
 from hashlib import sha256
 if sha256(s.encode()).hexdigest()!='624b964da958eabdefbec0a9555114d3574fde69ea3bd54d2ebc864d990b6c83':raise ValueError('PC localization differs')
 marker='   Add("STATKI W TLE","Background ships","Schiffe im Hintergrund","Корабли на фоне");'
 assert s.count(marker)==1
 additions=[
  '   Add("STATEK W TLE","Background ship","Schiff im Hintergrund","Корабль на фоне");',
  '   Add("TRANSPORT W TLE","Background transport","Transporter im Hintergrund","Транспорт на фоне");',
  '   Add("WIR","Vortex","Wirbel","Вихрь");',
  '   Add("BRYLY","Parts","Teile","Части");',
  '   Add("HP GRUP","Group HP","Gruppen-HP","ОЗ групп");',
  '   Add("KOOP","Co-op","Koop","Кооп");',
 ]
 for line in additions:assert line not in s
 result=s.replace(marker,marker+'\n'+'\n'.join(additions),1)
 if sha256(result.encode()).hexdigest()!='a051e671d0748d1b4bd56c3d1e18048c00a00ed40245c77bf539ecbc9f46ebc9':raise ValueError('translation output differs')
 return result
table={
 '../Shared/Gameplay/Localization1104.cs':mobile_hud_localization70,
 '../Shared/Gameplay/GravityAscent916.cs':lambda s:stage66_verified_audio('GravityAscent916.cs',s),
 '../Shared/Gameplay/EventHorizonSynth973.cs':lambda s:stage66_verified_audio('EventHorizonSynth973.cs',s),
 '../Shared/Gameplay/NightTrace.cs':mobile_night_trace64,
 'src/MusicSynth.cs':mobile_music_bank,
 'src/MusicAudio.cs':mobile_music_audio,
 '../Shared/Gameplay/StartupPlaylist.cs':mobile_startup_playlist,
 '../Shared/Gameplay/GravityAscent917.cs':lambda s:stage66_verified_audio('GravityAscent917.cs',mobile_gravity917(s)),
 '../Shared/Gameplay/SolarStartup.cs':mobile_solar_audio,
 'src/Combat69.cs':lambda s:method_swap(method_swap(s,shot_tint_sig,'{return ProjectileMuzzle1160.ShotTint69(kind);}'),trail_sig,'{return ProjectileMuzzle1160.FriendlyTrailTime707(g);}'),
 'src/GpuTriangleRocks774.cs':replace_triangle,
 'src/GpuSphere67.cs':replace_actor_stamps,
 'src/GpuRockInstancing75.cs':replace_rock,
 'src/GpuAether673.cs':replace_aether,
 '../Shared/Gameplay/WorldView1054.cs':replace_world,
 '../Shared/Gameplay/UiJelly860.cs': lambda s:method_swap(s,'internal static string PlanetTitle(int sector)', '{return MissionPlanetCatalog1160.Title(sector);}'),
 'src/GpuPlanetGltf463.cs': lambda s:method_swap(s,'internal static PlanetDescriptor DescribeMissionPlanet(int level)', '''{var d=MissionPlanetCatalog1160.Describe(level);return new PlanetDescriptor(PlanetRole.Mission,(PlanetSurfaceKind)d.Surface,d.AssetLevel,d.Level);}'''),
 'src/PlanetBiomes.cs': lambda s:s.replace('UiAtlas860.PlanetTitle(level)','MissionPlanetCatalog1160.Title(level)')
}
args=shlex.split(next(l for l in (working/'build.sh').read_text().splitlines() if 'mcs.dll' in l))[2:]
refs=[str(next((rt/'lib/mono/gac'/a).glob('*/'+a+'.dll'))) for a in ('System','System.Core','System.Drawing')]
cmd=[str(lab/'dotnet/dotnet'),str(lab/'dotnet/sdk/10.0.405/Roslyn/bincore/csc.dll'),'-nologo','-nostdlib+','-target:library','-langversion:7.3','-r:'+str(rt/'lib/mono/4.5/mscorlib.dll')]
for a in args:
 if a=='${refs[@]}':cmd.extend('-r:'+p for p in refs)
 elif a.startswith('-out:'):cmd.append('-out:'+str(lab/'core_candidate/Asteroidy.dll'))
 elif a in table:
  source=working/a;dst=gen/source.name;dst.write_text(table[a](source.read_text()));cmd.append(str(dst))
 else:cmd.append(a)
cmd.append(str(lab/'stage66_patches'/'MobileAudioStem66.cs'));cmd.append(str(ov/'MissionPlanetCatalog1160.cs'));cmd.append(str(camera_file));cmd.append(str(ae_file));cmd.append(str(stamp_file));cmd.append(str(actor_file));cmd.append(str(muzzle_file))
pose_file=gen/'PlanetPose1160.cs'
subprocess.run(['python3',str(lab/'generate_planet_pose1160.py'),str(working/'src/H55Renderer.cs'),str(pose_file)],check=True)
cmd.append(str(pose_file));cmd.append(str(carrier_file));cmd.append(str(legacy_file));cmd.append(str(orbit_file));cmd.append(str(traffic_file))
boss_file=gen/'BossGalleryPose1160.cs'
subprocess.run(['python3',str(lab/'generate_boss_gallery1160.py'),str(working/'src/GpuBossGallery82.cs'),str(boss_file)],check=True)
cmd.append(str(boss_file))
final_file=gen/'FinalSdfFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_final_sdf1160.py'),str(working/'src/GpuFinalBoss685.cs'),str(final_file),str(root/'ios_candidate/ASTEROIDYiOS/NP1160FinalSdf.metal')],check=True)
cmd.append(str(final_file))


fracture_file=gen/'FractureFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_fracture1160.py'),str(working/'../Shared/Gameplay/ShipFracture966.cs'),str(working/'../Shared/Gameplay/HostileFracture967.cs'),str(fracture_file)],check=True)
cmd.append(str(fracture_file))
gold_file=gen/'GoldGeometry1160.cs'
subprocess.run(['python3',str(lab/'generate_gold1160.py'),str(working/'src/GoldMelter517.cs'),str(working/'src/GpuPlasma146.cs'),str(gold_file),str(root/'ios_candidate/ASTEROIDYiOS/NP1160Gold.metal')],check=True)
cmd.append(str(gold_file))
relay_fx_file=gen/'RelayFx1160.cs'
subprocess.run(['python3',str(lab/'generate_relay_fx1160.py'),str(working/'../Shared/Gameplay/RelayVisual956.cs'),str(relay_fx_file)],check=True)
cmd.append(str(relay_fx_file))
burrow_file=gen/'BurrowFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_burrow1160.py'),str(working/'../Shared/Gameplay/BurrowWorld1081.cs'),str(working/'../Shared/Gameplay/Burrow1078.cs'),str(burrow_file)],check=True)
cmd.append(str(burrow_file))
dust_file=gen/'DustFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_dust1160.py'),str(working/'src/GpuCosmicDust747.cs'),str(dust_file)],check=True)
cmd.append(str(dust_file))
atmos_file=gen/'AtmosphereAssets1160.cs'
subprocess.run(['python3',str(lab/'generate_atmosphere1160.py'),str(working/'src/GpuAtmosphere733.cs'),str(atmos_file)],check=True)
cmd.append(str(atmos_file))
smoke_file=gen/'SmokeFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_smoke1160.py'),str(working/'../Shared/Gameplay/MissionSmoke.cs'),str(smoke_file)],check=True)
cmd.append(str(smoke_file))
dome_file=gen/'DomeFrame1160.cs'
subprocess.run(['python3',str(lab/'generate_dome1160.py'),str(working/'../Shared/Gameplay/PlanetDome887.cs'),str(dome_file)],check=True)
cmd.append(str(dome_file))
special_file=gen/'SpecialGeometry1160.cs'
subprocess.run(['python3',str(lab/'generate_special1160.py'),str(working/'src'),str(special_file)],check=True)
cmd.append(str(special_file))
portal_file=gen/'PortalPresentation1160.cs'
subprocess.run(['python3',str(lab/'generate_portal1160.py'),str(working/'../Shared/Gameplay'),str(portal_file)],check=True)
cmd.append(str(portal_file))
trophy_path=gen/'TrophyPath1160.cs'
subprocess.run(['python3',str(lab/'generate_trophy_path1160.py'),str(working/'../Shared/Gameplay/TrophySequence891.cs'),str(trophy_path)],check=True)
cmd.append(str(trophy_path))
trophy_sequence=gen/'TrophySequence1160.cs'
subprocess.run(['python3',str(lab/'generate_trophy_sequence1160.py'),str(working/'../Shared/Gameplay/TrophySequence891.cs'),str(trophy_sequence)],check=True)
cmd.append(str(trophy_sequence))
transition=gen/'TransitionEffects1160.cs'
subprocess.run(['python3',str(lab/'generate_transition1160.py'),str(working/'../Shared/Gameplay/TransitionVisual909.cs'),str(transition)],check=True)
cmd.append(str(transition))
# Original GPU-independent finale map, shared with the source flight model.
startup_src=(pc/'Shared/Gameplay/StartupSpace.cs').read_text()
final_map=extract_method(startup_src,'static double[] FinalSkyMap970')
final_file=gen/'FinalSky1160.cs'
final_file.write_text('using System;namespace Asteroidy{internal static class FinalSky1160{\n'+final_map+"""
static readonly StartupFlight flight=new StartupFlight();
internal static double[] Map(TunnelRoute909 route,TransitionCamera909 camera){
 var end=route.Frame(route.Length);double[] f,r,u;
 StartupFlight.BasisAt936(StartupFlight.CourseYaw,StartupFlight.CoursePitch,out f,out r,out u);
 double scale=2.4*StartupFlight.Speed/100/(route.Total/60);
 var data=new double[18];
 Array.Copy(FinalSkyMap970(TransitionCamera909.Sub(camera.Eye,end.Center),end,f,r,u,scale),0,data,0,3);
 Array.Copy(FinalSkyMap970(camera.Forward,end,f,r,u,1),0,data,3,3);
 Array.Copy(FinalSkyMap970(camera.Right,end,f,r,u,1),0,data,6,3);
 Array.Copy(FinalSkyMap970(camera.Up,end,f,r,u,1),0,data,9,3);
 Array.Copy(flight.Course,0,data,12,3);Array.Copy(flight.Sun,0,data,15,3);return data;
}
}}""")
cmd.append(str(final_file))
# Authentic 2x source GPU finale text+button atlas. EN and PL are identical
# in NP1160 source; only unique three atlas resources are packaged.
import gzip,hashlib
subprocess.run(['python3',str(lab/'build_finale_atlas1160.py')],check=True)
finale_atlas=lab/'finale_atlas'
finale_hashes={0:'9acb409e2539a34f9dd743e4e7ce42ffcfca34c667c7481bd785d6c8eb0ee4fc',2:'cbea68fe4a5c5f89ad782c8f306c6e59b390992cb9fed5f7cc93f89033fe22db',3:'c74c7e452871400c2bf6170a093375ee73f446b18ec7436f3a503f3693db0f9d'}
for lang,digest in finale_hashes.items():
    path=finale_atlas/('finale%d.rgba.gz'%lang)
    decoded=gzip.decompress(path.read_bytes())
    assert len(decoded)==2560*512*4 and hashlib.sha256(decoded).hexdigest()==digest,('source finale atlas',lang)
    cmd.append('-resource:'+str(path)+',NP1160.FinaleAtlas'+str(lang))
startup_policy=gen/'StartupPolicy1160.cs'
subprocess.run(['python3',str(lab/'generate_startup_policy1160.py'),str(pc/'Shared/Gameplay/StartupSpace.cs'),str(startup_policy)],check=True)
cmd.append(str(startup_policy))
digits=lab/'startup_digits.bin'
assert hashlib.sha256(digits.read_bytes()).hexdigest()=='a2bd2469aad6e6bec0326d3108653fc10d08b6273f71539f13e53a6f233026c8'
cmd.append('-resource:'+str(digits)+',NP1160.StartupDigits')
prompt=lab/'startup_prompt.rgba.gz'
assert hashlib.sha256(gzip.decompress(prompt.read_bytes())).hexdigest()=='3be49a43ec037300181e6656a8fc31fe8b73028f50b6a39db9e6d883862c0757'
cmd.append('-resource:'+str(prompt)+',NP1160.StartupPrompt')
solar_kernels=gen/'SolarFilmKernels1160.cs'
subprocess.run(['python3',str(lab/'generate_solar_film1160.py'),str(pc/'Shared/Gameplay'),str(solar_kernels)],check=True)
cmd.append(str(solar_kernels))
newui=gen/'NativeNewPolicy1160.cs'
subprocess.run(['python3',str(lab/'generate_new_ui1160.py'),str(working/'src/MainMenu229.cs'),str(newui)],check=True)
cmd.append(str(newui))
atlasui=gen/'NativeAtlasPolicy1160.cs'
subprocess.run(['python3',str(lab/'generate_atlas_ui1160.py'),str(working/'src/MainMenu229.cs'),str(atlasui)],check=True)
cmd.append(str(atlasui))
musicui=gen/'NativeMusicPolicy1160.cs'
subprocess.run(['python3',str(lab/'generate_music_ui1160.py'),str(working/'src/MusicLibrary.cs'),str(pc/'Shared/Gameplay/UiJelly860.cs'),str(musicui)],check=True)
# The PC prefetches library-only Event Horizon on opening. On a
# memory-constrained phone, defer that same exact generator until selected;
# cancel when leaving it. The shared synthesis gate above prevents concurrent
# PCM allocation on all Apple devices.
ms=musicui.read_text()
old="musicOpen973=value;EventHorizon973.SetLibraryOpen(value);"
assert old in ms
ms=ms.replace(old,"musicOpen973=value;if(!value||!MusicBank.PhoneStartupActive)EventHorizon973.SetLibraryOpen(value);",1)
old="if(MusicOpen&&MusicSelection==EventHorizon973.Index)EventHorizon973.SetLibraryOpen(true);"
assert old in ms
ms=ms.replace(old,"if(MusicBank.PhoneStartupActive)EventHorizon973.SetLibraryOpen(MusicOpen&&MusicSelection==EventHorizon973.Index);else if(MusicOpen&&MusicSelection==EventHorizon973.Index)EventHorizon973.SetLibraryOpen(true);",1)
musicui.write_text(ms)
cmd.append(str(musicui))
subprocess.run(['python3',str(lab/'generate_arrival_rocks1160.py')],check=True)
cmd.append(str(lab/'core_generated/ArrivalRockField1160.cs'))
subprocess.run(['python3',str(lab/'generate_summary_ui1160.py')],check=True)
cmd.append(str(lab/'core_generated/NativeSummaryMath1160.cs'))
subprocess.run(['python3',str(lab/'generate_orbit_belt1160.py')],check=True)
cmd.append(str(gen/'NativeOrbitBelt1160.cs'))
subprocess.run(['python3',str(lab/'generate_hud_status1160.py')],check=True)
cmd.append(str(gen/'NativeHudMath1160.cs'))
for filename in ('NP1160DevUI.cs','NP1160Keyboard.cs','NP1160Photo.cs','NP1160TunnelPlasma.cs','NP1160WorldHUD.cs','NP1160CinematicHUD.cs','NP1160PauseUI.cs','NP1160CombatHUD.cs','NP1160WheelUI.cs','NP1160JumpUI.cs','NP1160OrbitUI.cs','NP1160SummaryUI.cs','NP1160PostShopUI.cs','NP1160MusicUI.cs','NP1160SettingsCore.cs','NP1160EquipmentUI.cs','NP1160AtlasUI.cs','NP1160NewUI.cs','NP1160HomeUI.cs','NP1160NativeAudio.cs','NP1160SolarFilm.cs','NP1160StartupSequence.cs','NP1160StartupFlight.cs','NP1160TransitionWorld.cs','NP1160CoreSession.cs','NP1160RenderSnapshot.cs','NP1160Assets.cs','NP1160CampaignSession.cs','NP1160ProjectileGeometry.cs','NP1160ExplosionGeometry.cs','NP1160GroundRay.cs','NP1160FractureAssets.cs','NP1160LanceGeometry.cs','NP1160DepthSprites.cs','NP1160RelayPresentation.cs','NP1160RobotFrame.cs','NP1160VortexFrame.cs','NP1160SearchlightFrame.cs','NP1160DefenseFrame.cs','NP1160SpecialFrame.cs','NP1160PortalAssets.cs','NP1160TrophyWorld.cs','NP1160PortalFlight.cs','NP1160TrophyBoss.cs'):cmd.append(str(ov.parent/filename))
(lab/'core_candidate').mkdir(exist_ok=True)
env=os.environ.copy();env.update(MONO_PATH=str(rt/'lib/mono/4.5'),MONO_CFG_DIR=str(rt/'etc'),LD_LIBRARY_PATH=str(rt/'lib'))
subprocess.run(cmd,cwd=working,env=env,check=True)

