using System;
using Asteroidy;
using IP=Asteroidy.IntroScene41.P;
namespace Nebulance.IOS {
 // Orbit50 / HomeFlight291: the map uses the original Game navigation
 // rules; no second progression map, motion model or approximate sphere.
 public sealed partial class CoreSession {
  readonly float[] orbitUI1160 = new float[32+25*10];
  public float[] OrbitUI1160(){
   var a=orbitUI1160;Array.Clear(a,0,a.Length);
   if(!game.OrbitVisible50)return a;
   int target=game.OrbitTarget50;IP pos=game.OrbitPosition50,normal=pos.Unit,forward=game.OrbitForward50;
   IP bearing=OrbitWorld50.Route51(pos,target),tangent=(bearing-normal*IntroScene41.Dot(bearing,normal)).Unit,side=IntroScene41.Cross(forward,normal).Unit;
   float course=(float)Math.Atan2(IntroScene41.Dot(tangent,side),IntroScene41.Dot(tangent,forward))*180/Game.PI;
   a[0]=1;a[1]=target;a[2]=game.OrbitEntryMission56;a[3]=game.OrbitDistance50;a[4]=course;
   a[5]=OrbitWorld50.Zone(pos);a[6]=pos.Length-NewHome290.Surface(pos);a[7]=game.OrbitSpeed50;
   a[8]=OrbitHud330.Completed(game);a[9]=Game.AtlasMissionCount276;a[10]=game.ShipType;
   a[11]=game.OrbitTime50;IP wreck=NewHome290.WreckPosition();a[12]=wreck.X;a[13]=wreck.Y;a[14]=wreck.Z;a[15]=NewHome290.WreckScale295;
   a[16]=pos.X;a[17]=pos.Y;a[18]=pos.Z;a[19]=forward.X;a[20]=forward.Y;a[21]=forward.Z;
   a[22]=bearing.X;a[23]=bearing.Y;a[24]=bearing.Z;a[25]=game.OrbitMissionReady51?1:0;
   for(int i=1;i<=Game.AtlasMissionCount276;i++){
    int o=32+(i-1)*10;IP p=OrbitWorld50.Beacon(i),n=p.Unit,bottom=n*(NewHome290.Surface(n)-1f);
    a[o]=p.X;a[o+1]=p.Y;a[o+2]=p.Z;a[o+3]=bottom.X;a[o+4]=bottom.Y;a[o+5]=bottom.Z;
    a[o+6]=i==target?8f:2.5f;a[o+7]=game.MissionCompleted50(i)?2:game.MissionUnlocked50(i)?1:0;
    a[o+8]=i==target?1f:.6f;a[o+9]=OrbitWorld50.Visible(game.OrbitCamera50,p)?1:0;
   }
   return a;
  }
 }
}
