using System;
using Asteroidy;
namespace Nebulance.IOS{
 public sealed class StartupSequence1160{
  readonly StartupPolicy1160 ui;
  readonly StartupFlight1160 flight=new StartupFlight1160(false,new double[4]);
  readonly double[] rows=new double[88];
  double realClock;
  string failure;
  public void RecordFailure(Exception e){failure=e.GetType().FullName+": "+e.Message+"\n"+e.StackTrace;}
  public StartupSequence1160(bool legacy){ui=new StartupPolicy1160(legacy);}
  public Array Data(int attr){if(attr==-1)return System.Text.Encoding.UTF8.GetBytes(failure??"No startup exception recorded");return flight.Data(attr);}
  public double[] Handoff(double dt,double seconds,double aspect){if(ui.StartupStage980!=6)throw new InvalidOperationException("handoff outside film");return flight.Handoff(dt,seconds,aspect);}
  // input actions: 1 request exit, 2 toggle escort, 4 camera drag start,
  // 8 move drag,16 end,32 scroll; 64 real film began,128 real film done.
  // Readiness and work are measured by the existing audio/visual workers.
  public double[] Read(double dt,int effects,int work,bool audioReady,bool visualReady,bool filmReady,int actions,double x,double y,double scroll,int width,int height){
   if(dt<0||double.IsNaN(dt)||double.IsInfinity(dt)||width<1||height<1)throw new ArgumentException("startup frame");
   ui.StartupEffects=effects;ui.StartupReady=audioReady;ui.StartupVisualReady=visualReady;
   bool accepted=false;
   if((actions&64)!=0&&ui.StartupStage980==6)ui.SolarRunning=true;
   if((actions&128)!=0&&ui.SolarRunning)ui.SolarComplete();
   if((actions&1)!=0)accepted=ui.RequestStartupExit();
   if((actions&2)!=0)ui.ToggleStartupEscort932();
   if((actions&4)!=0)ui.BeginStartupCamera933(x,y);
   if((actions&8)!=0)ui.MoveStartupCamera933(x,y);
   if((actions&16)!=0)ui.EndStartupCamera933();
   if((actions&32)!=0)ui.ZoomStartupCamera937(scroll);
   // Original TrySolar owns the frame exclusively in stage 6. The source
   // flight clock advances only during the explicit 1.4s film handoff.
   if(ui.StartupStage980!=6&&ui.StartupStage980!=5){
    ui.StepStartupExit((float)dt);ui.StepStartupCamera933(dt);ui.StepStartupEscort932((float)dt);
    double q=ui.StartupEscortProgress932,mix=q*q*(3-2*q);
    var sky=flight.Read(dt,ui.StartupCameraYaw933,ui.StartupCameraPitch933,mix,ui.StartupCameraLogZoom937,ui.StartupStage980>=3,width/(double)height);
    Array.Copy(sky,rows,44);realClock+=dt;
    if(ui.StartupStage980==3&&mix==0&&flight.SolarStable())ui.BeginSolarFlight980(flight.SolarOrigin());
   }
   int stage=ui.StartupStage980;rows[44]=stage;rows[45]=ui.StartupStageTime980;rows[46]=ui.StartupTitleAge980;rows[47]=ui.StartupLogoAlpha980;rows[48]=MusicWork955.Tenths(effects,work,ui.StartupCanStart);
   rows[49]=ui.StartupCanStart?1:0;rows[50]=ui.StartupEscortProgress932;rows[51]=ui.StartupEscortEnabled932?1:0;rows[52]=accepted?1:0;rows[53]=ui.SolarRunning?1:0;rows[54]=ui.SolarSkip?1:0;rows[55]=realClock;
   var load=StartupPolicy1160.StartupLogoRect(height*1280f/(width*720f));var title=StartupPolicy1160.StartupTitleLogoRect980(width,height);
   rows[56]=load.X;rows[57]=load.Y;rows[58]=load.Width;rows[59]=load.Height;
   rows[60]=title.X;rows[61]=title.Y;rows[62]=title.Width;rows[63]=title.Height;
   float w=title.Width/.88f,h=title.Height/.5443f;rows[64]=title.X-w*.06f;rows[65]=title.Y-h*(.53f-.5443f*.5f);rows[66]=w;rows[67]=h;
   rows[68]=stage==0?((int)rows[48]/10)/100f:stage==1?1f:-.20f+1.48f*(ui.StartupTitleAge980%4.2f)/4.2f;
   rows[69]=stage==0||stage==1?0:1;rows[70]=stage==0?1:ui.StartupLogoAlpha980;
   Array.Clear(rows,71,17);
   if(stage==4){
    double t=StartupFlight.Clamp(ui.StartupStageTime980/StartupPolicy1160.StartupFlySeconds980,0,1);var pose=flight.SolarPose(ui.StartupSolarOrigin980,t);for(int i=0;i<16;i++)rows[71+i]=pose[i];
    float q=(float)StartupFlight.Clamp((t-.25)/.55,0,1);rows[87]=1.04f+1.36f*q*q*(3-2*q);StartupFlySound.Publish(ui.StartupSolarOrigin980,t);
    // Source surface draws this frame before finishing; the next read exposes
    // the film stage, so never skip the last physical pass.
    if(ui.StartupStageTime980>=StartupPolicy1160.StartupFlySeconds980){StartupFlySound.Clear();ui.FinishSolarFlight980(filmReady);}
   }
   return rows;
  }
 }
}
