using System;
using System.Text;
using Asteroidy;
namespace Nebulance.IOS {
 // DrawJump (BossTunnelRenderer.cs) uses a 2D logical Canvas. The C# packet
 // preserves the actual Game clock, line geometry, progress, and source
 // strings instead of a new animation or asynchronous mobile timer.
 public sealed partial class CoreSession {
  readonly float[] jump1160=new float[300];
  public float[] JumpUIFrame(){
   var a=jump1160;Array.Clear(a,0,a.Length);bool paused=game.Mode==Mode.Paused&&game.PausedFrom==Mode.Jump;
   if(game.Mode!=Mode.Jump&&!paused)return a;
   float t=game.JumpTime;a[0]=1;a[1]=t;a[2]=(int)Math.Min(2,Math.Max(0,t/.95f));a[3]=Math.Min(1f,t/2.8f);a[4]=(float)Math.Ceiling(Math.Max(0,2.8f-t));a[5]=paused?1:0;
   for(int i=0;i<70;i++){
    float angle=i*2.39996f,r=25+((i*53+t*430)%700);V d=Game.Direction(angle),v=new V(550,360)+d*r,w=new V(550,360)+d*(r+40+t*18);
    int o=16+i*4;a[o]=v.X;a[o+1]=v.Y;a[o+2]=w.X;a[o+3]=w.Y;
   }
   for(int i=0;i<4;i++)a[296+i]=40+i*42+t*20;
   return a;
  }
  public byte[] JumpUIText(int index){
   string s;int active=(int)Math.Min(2,Math.Max(0,game.JumpTime/.95f));
   if(index>=1&&index<=3)s=new[]{"WYJŚCIE","TRANZYT","DOLOT"}[index-1];
   else if(index>=4&&index<=6){int i=index-4;s=i<active?"GOTOWE":i==active?"W TOKU":"OCZEKUJE";}
   else switch(index){
    case 0:s="SKOK";break;
    case 7:s="PRZEJŚCIE MIĘDZYGWIEZDNE";break;
    case 8:s=UiAtlas860.PlanetTitle(13);break;
    case 9:s="SEKTORY 13–16  /  SYGNAŁY ŻYCIA WYKRYTE";break;
    case 10:s="STATUS SKOKU";break;
    case 11:s=game.Mode==Mode.Paused?"PAUZA · ENTER / START":new[]{"New arsenal available in the shop after jump","Nowy arsenał dostępny w sklepie po skoku","Neues Arsenal nach Sprung im Shop verfügbar","Новый арсенал доступен в магазине после прыжка"}[Localization1104.Current];break;
    case 12:s="TRANZYT";break;case 13:s="TRASA";break;
    case 14:s=UiAtlas860.PlanetTitle(12)+" → "+UiAtlas860.PlanetTitle(13);break;
    case 15:s="CZAS";break;
    case 16:s=Math.Ceiling(Math.Max(0,2.8f-game.JumpTime)).ToString("0")+" s";break;
    case 17:s="START";break;case 18:s="PRZEJŚCIE MIĘDZY SEKTORAMI";break;
    case 19:s="Skok przebiega automatycznie.";break;default:throw new ArgumentOutOfRangeException();
   }
   return Encoding.UTF8.GetBytes(Localization1104.Text(s));
  }
 }
}
