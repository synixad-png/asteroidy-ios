using System;
using System.IO;
using System.Collections.Generic;
using Asteroidy;
namespace Nebulance.IOS {
 // Own the exact source v909 route and stream each original procedural chunk
 // to the renderer. Chunk leases are valid only until the consumer releases them.
 public sealed class TransitionWorld1160:IDisposable {
  internal readonly TunnelRoute909 Route;
  internal int Style{get{return Route.Style;}}
  readonly TransitionEffects1160 effects;
  IEnumerator<TransitionProcedural909.Chunk> chunks;
  TransitionProcedural909.MirrorPack mirror;
  float[] vertices;byte[] indices;double[] finalSky;readonly int[] chunkInfo=new int[5];
  readonly double[] bounds=new double[6],precise=new double[16];
  readonly float[] hall=new float[12];
  bool begun,finished,disposed;
  float[] frame=new float[8192];
  readonly float[] ship=new float[16];
  public TransitionWorld1160(int style){
   if(style<0||style>5)throw new ArgumentOutOfRangeException("style");
   using(var s=typeof(TunnelRoute909).Assembly.GetManifestResourceStream("Asteroidy.Transition909.route"+style)){if(s==null)throw new InvalidDataException("route resource");Route=new TunnelRoute909(s);}
   if(Route.Style!=style)throw new InvalidDataException("route style");
   effects=new TransitionEffects1160(Route);
   var h=Route.Frame(Route.Length);Put(hall,0,h.Center);Put(hall,3,h.Forward);Put(hall,6,h.Right);Put(hall,9,h.Up);
  }
  public bool Complete{get{return finished&&!disposed;}}
  public int Next(){
   if(disposed)throw new ObjectDisposedException("transition");
   vertices=null;indices=null;
   if(finished)return 0;
   if(!begun){
    begun=true;IEnumerable<TransitionProcedural909.Chunk> src;
    if(Style==3){using(var minerals=TrophyRoute891.Resource("minerals892"))src=TransitionProcedural909.BuildEclipse(Route,minerals);}
    else if(Style==2)src=TransitionProcedural909.BuildMirror(Route,out mirror);
    else src=TransitionProcedural909.Build(Route);
    chunks=src.GetEnumerator();
   }
   if(!chunks.MoveNext()){chunks.Dispose();chunks=null;finished=true;return 0;}
   var source=chunks.Current;var a=source.Vertices;int width=source.Width,n=a.Count/width;
   if(n<1||a.Count%width!=0||(!source.Points&&n%3!=0))throw new InvalidDataException("transition topology");
   float x=float.PositiveInfinity,y=x,z=x,X=float.NegativeInfinity,Y=X,Z=X;
   for(int i=0;i<a.Count;i+=width){x=Math.Min(x,a[i]);y=Math.Min(y,a[i+1]);z=Math.Min(z,a[i+2]);X=Math.Max(X,a[i]);Y=Math.Max(Y,a[i+1]);Z=Math.Max(Z,a[i+2]);}
   bounds[0]=((double)x+X)*.5;bounds[1]=((double)y+Y)*.5;bounds[2]=((double)z+Z)*.5;
   bounds[3]=((double)X-x)*.5;bounds[4]=((double)Y-y)*.5;bounds[5]=((double)Z-z)*.5;
   uint indexType=0;if(Style!=4)TransitionProcedural909.PackHome(source,out vertices,out indices,out indexType);else vertices=a.ToArray();
   int v=vertices.Length/width;
   // Same original packed vertex layouts, no redundant UV on MIRROR.
   if(Style==2){for(int j=1;j<v;j++)Array.Copy(vertices,j*11,vertices,j*9,9);width=9;}
   if(Style==3){TransitionProcedural909.CompactEclipseMeta(vertices);width=13;}
   if(vertices.Length!=v*width)Array.Resize(ref vertices,v*width);
   chunkInfo[0]=n;chunkInfo[1]=v;chunkInfo[2]=width;chunkInfo[3]=source.Points?1:0;chunkInfo[4]=indexType==0x1403?2:indexType==0x1405?4:0;
   a.Clear();a.Capacity=0;
   return 1;
  }
  public int[] Info(){return chunkInfo;}
  public Array Data(int attr){
   switch(attr){case 0:return vertices;case 1:return indices;case 2:return bounds;case 3:return mirror==null?null:mirror.Data;
    case 4:return mirror==null?null:new int[]{mirror.Width,mirror.Height,mirror.Nodes,mirror.ReverseRoot,mirror.TriOffset};case 5:return hall;case 6:return precise;case 7:return finalSky;case 8:return Style==5?StartupFlight.CreateStars():null;case 9:return Style==5?StartupFlight.CreateNoise():null;default:throw new ArgumentOutOfRangeException("attr");}
  }
  public void ReleaseMirror(){mirror=null;}
  public void Dispose(){if(disposed)return;disposed=true;if(chunks!=null)chunks.Dispose();chunks=null;vertices=null;indices=null;mirror=null;}
  static void Put(float[] a,int i,TunnelVec3_909 p){a[i]=(float)p.X;a[i+1]=(float)p.Y;a[i+2]=(float)p.Z;}
  static void Put(double[] a,int i,TunnelVec3_909 p){a[i]=p.X;a[i+1]=p.Y;a[i+2]=p.Z;}
  internal int Read(Game g,float phase,out float[] data){
   data=null;if(disposed||g.TransitionP1_909==null||!ReferenceEquals(g.TransitionP1_909.Route,Route)||!(g.Mode==Mode.Tunnel||g.Mode==Mode.Paused&&g.PausedFrom==Mode.Tunnel))return 0;
   var view=g.ReadTunnelView1154(phase);var p=view.First;double fov=79;var c=g.FinalSky970?TransitionCamera909.FinalCameraView1154(g,p,view.ExitTime,out fov):TransitionCamera909.At(Route,p.S,p.Position,p.Camera);
   Put(precise,0,c.Eye);Put(precise,3,c.Right);Put(precise,6,c.Up);Put(precise,9,c.Forward);precise[12]=fov;precise[13]=p.Elapsed;precise[14]=p.S;precise[15]=Route.Wide;
   finalSky=g.FinalSky970?FinalSky1160.Map(Route,c):null;
   effects.Read(g,view,c);
   int itemCount=g.TunnelItems.Count,solid=effects.transitionSolid909.Count,glow=effects.transitionGlow909.Count,combat=effects.transitionCombat909.Count;
   int size=checked(128+itemCount*24+solid+glow+combat);if(frame.Length<size)Array.Resize(ref frame,Math.Max(size,frame.Length*2));Array.Clear(frame,0,128);
   frame[0]=Style;frame[1]=g.Level;frame[2]=(float)p.Elapsed;frame[3]=(float)p.S;frame[4]=(float)p.Progress;frame[5]=(float)fov;frame[6]=g.FinalSky970?1:0;frame[7]=g.FinalExit970?1:0;frame[8]=(float)view.ExitTime;
   frame[9]=g.ShipType;frame[10]=g.TunnelHit>0?1:0;frame[11]=g.TunnelHit62>0?1:0;bool second=g.CoopEnabled62&&!g.CoopEliminated2_62&&g.TransitionP2_909!=null;frame[12]=second?1:0;frame[13]=p.BoostActive909?1:0;frame[14]=second&&view.Second.BoostActive909?1:0;frame[15]=(float)g.TransitionHullScale909;
   Put(frame,16,c.Eye);Put(frame,19,c.Right);Put(frame,22,c.Up);Put(frame,25,c.Forward);frame[28]=Math.Max(0,(int)Math.Ceiling(TunnelRoute909.Seconds-g.TransitionP1_909.Progress-1e-8));frame[29]=g.TunnelBank;frame[30]=g.TunnelLost;frame[31]=g.TunnelCollected;
   TransitionEffects1160.TransitionShipViewPose1154(p,g.TransitionHullScale909,ship);Array.Copy(ship,0,frame,32,16);
   if(second){TransitionEffects1160.TransitionShipViewPose1154(view.Second,g.TransitionHullScale909,ship);Array.Copy(ship,0,frame,48,16);}
   Array.Copy(effects.transitionFlyPos909,0,frame,64,12);Array.Copy(effects.transitionFlyColor909,0,frame,76,12);Array.Copy(effects.boreasPos,0,frame,88,4);Array.Copy(effects.boreasColor,0,frame,92,4);Array.Copy(effects.transitionHeads909,0,frame,96,16);
   frame[112]=itemCount;frame[113]=solid/9;frame[114]=glow/9;frame[115]=combat/9;frame[116]=effects.TransitionShotDraws909;frame[117]=effects.TransitionDebrisDraws909;frame[118]=effects.TransitionVisibleLasers909;frame[119]=g.FinalExit970?(float)(1-Game.FinalEase970((p.S-Route.End)/6)):1;
   frame[120]=(float)Route.End;frame[121]=(float)Route.Wide;Array.Copy(Route.Shape,0,frame,122,4);frame[126]=(float)Route.Length;frame[127]=(float)Route.Total;
   int at=128;
   foreach(var item in g.TunnelItems){
    var pose=TunnelMotion1154.At(item.PriorMotion1154,TunnelMotion1154.Of(item),item.MotionSample1154,view);
    var f=Route.Frame(Math.Min(Route.End,p.S+pose.Z-3));var center=TransitionCamera909.Local(f,pose.X,-pose.Y);
    Array.Clear(frame,at,24);Put(frame,at,f.Right);Put(frame,at+4,f.Up);Put(frame,at+8,f.Forward);Put(frame,at+12,center);frame[at+15]=1;
    frame[at+16]=pose.Angle;frame[at+17]=item.Coin?1:0;frame[at+18]=(uint)item.Shape&65535;frame[at+19]=(uint)item.Shape>>16;
    frame[at+20]=item.HitFlash;frame[at+21]=item.Health;frame[at+22]=item.Coin?.65f:.82f*Game.ObjectScale;frame[at+23]=(float)TransitionCamera909.Dot(TransitionCamera909.Sub(center,c.Eye),c.Forward);
    at+=24;
   }
   effects.transitionSolid909.CopyTo(frame,at);at+=solid;effects.transitionGlow909.CopyTo(frame,at);at+=glow;effects.transitionCombat909.CopyTo(frame,at);at+=combat;
   if(at!=size)throw new InvalidOperationException("transition packet");data=frame;return size;
  }
 }
 public sealed partial class CoreSession{
  TransitionWorld1160 transitionWorld1160;int transitionGeneration1160=-1;
  // Campaign cannot silently fall back to the legacy tunnel. The renderer
  // explicitly arms the exact route only after all mesh/resources are ready.
  void InstallTransitionGate1160(){game.TransitionEntry909=TransitionGate1160;}
  TunnelRoute909 TransitionGate1160(Game g,out string error){
   if(transitionWorld1160!=null&&transitionWorld1160.Complete&&transitionWorld1160.Style==TunnelRoute909.StyleForMission(g.Level)&&transitionGeneration1160==g.TrophyMissionGeneration898){error=null;return transitionWorld1160.Route;}
   error="Transition world not prepared";return null;
  }
  public bool BindTransition(TransitionWorld1160 world){
   if(world==null||!world.Complete||game.Level<4||game.Level>24||game.Level%4!=0||world.Style!=TunnelRoute909.StyleForMission(game.Level)||!(game.TransitionKeepMission909||game.TransitionEligible909))return false;
   TunnelHull909.Get(game.ShipType);transitionWorld1160=world;transitionGeneration1160=game.TrophyMissionGeneration898;InstallTransitionGate1160();if(devTunnelPending1160){game.StartTunnel();if(game.Mode!=Mode.Tunnel)return false;devTunnelPending1160=false;}return true;
  }
  public int[] TransitionPolicy(){
   bool active=game.TransitionP1_909!=null&&(game.Mode==Mode.Tunnel||game.Mode==Mode.Paused&&game.PausedFrom==Mode.Tunnel);
   return new[]{game.Level,game.ShipType,game.TrophyMissionGeneration898,(active?1:0)|(game.TransitionPreloadMission909?2:0)|(game.TransitionKeepMission909?4:0)|(game.TransitionEligible909?8:0)|(game.Finale969?16:0)};
  }
  public int ReadTransition(TransitionWorld1160 world,float phase,out float[] data){return world.Read(game,phase,out data);}
 }
}
