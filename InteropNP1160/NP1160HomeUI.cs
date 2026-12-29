using System;
using System.Drawing;
using System.Text;
using Asteroidy;
namespace Nebulance.IOS{
 public sealed partial class CoreSession{
  // Original Windows RendererW3Home328 / UiHome860. Keep logical rows fixed, use actual
  // Game profile availability and original jelly animation; no renderer/GDI.
  static readonly int[] homeChoices1160={0,7,13,9,1,6,3,5};
  static readonly string[] homeCaptions1160={"NOWA GRA","KONTYNUUJ","KAMPANIA","SKLEP","USTAWIENIA","AUTORZY","WYJŚCIE","ZAPISZ GRĘ"};
  readonly UiJelly860 homeJelly1160=new UiJelly860();
  int homeSelection1160;
  static RectangleF HomeRow1160(int i,bool cont){var r=UiHome860.Row(i-(!cont&&i>=1?1:0));if(r.Bottom>665)r.Height=665-r.Top;return r;}
  readonly float[] homeFrame1160=new float[96];
  static void Rect1160(float[] dest,int i,RectangleF r){dest[i]=r.X;dest[i+1]=r.Y;dest[i+2]=r.Width;dest[i+3]=r.Height;}
  public float[] HomeFrame(double seconds,int action,float x,float y,bool reduced){
   if(double.IsNaN(seconds)||double.IsInfinity(seconds))throw new ArgumentException("UI time");
   bool cont=Game.HasActiveProfile358();int selected=Array.IndexOf(homeChoices1160,homeSelection1160);
   if(selected<0||homeSelection1160==7&&!cont){selected=0;homeSelection1160=0;}
   // 1=up,2=down,3=hover,4=select at point,5=confirm,6=reset focus.
   int hit=-1;
   if(action==1||action==2){do{selected=(selected+(action==1?homeChoices1160.Length-1:1))%homeChoices1160.Length;homeSelection1160=homeChoices1160[selected];}while(homeSelection1160==7&&!cont);}
   if(action==3||action==4)for(int i=0;i<homeChoices1160.Length;i++)if((homeChoices1160[i]!=7||cont)&&HomeRow1160(i,cont).Contains(x,y)){selected=i;homeSelection1160=homeChoices1160[i];if(action==4)hit=homeSelection1160;break;}
   if(action==5)hit=homeSelection1160;if(action==6){homeSelection1160=selected=0;homeJelly1160.Clear();}
   var r=new RectangleF(0,0,1280,720);
   homeJelly1160.Select("home","home-list",homeChoices1160[selected],HomeRow1160(selected,cont),r,seconds,reduced);
   var pose=homeJelly1160.Sample(seconds);bool cue=homeJelly1160.ConsumeMove914();
   Array.Clear(homeFrame1160,0,homeFrame1160.Length);var f=homeFrame1160;var data=game.ReadHomeData860();
   f[0]=homeSelection1160;f[1]=cont?1:0;f[2]=hit;f[3]=cue?1:0;f[4]=data.Ship;f[5]=data.Sector;f[6]=data.Tokens;f[7]=game.Difficulty;
   f[8]=homeJelly1160.Visible?1:0;f[9]=homeJelly1160.Moving?1:0;f[10]=game.CoopEnabled62?1:0;f[11]=Localization1104.Current;
   Rect1160(f,12,pose);Rect1160(f,16,UiHome860.Ship);Rect1160(f,20,homeJelly1160.Destination);
   for(int i=0;i<homeChoices1160.Length;i++){int b=24+i*6;f[b]=homeChoices1160[i];f[b+1]=homeChoices1160[i]!=7||cont?1:0;Rect1160(f,b+2,HomeRow1160(i,cont));}
   return f;
  }
  public byte[] HomeText(int index){
   string s=null;if(index>=0&&index<homeCaptions1160.Length)s=homeCaptions1160[index];
   else if(index>=8&&index<=10)s="";
   else switch(index){
    case 11:s="MENU GŁÓWNE";break;case 12:s="SYNIXAD / NEBULANCE PRIME";break;case 13:s="AKTYWNY STATEK";break;case 14:s="SEKTOR";break;case 15:s="ŻETONY";break;
    case 16:s="↑ ↓  WYBÓR     ENTER / A  ZATWIERDŹ";break;case 17:s="1 / 2 — GRACZE    ← → — TRUDNOŚĆ";break;
    case 18:var data=game.ReadHomeData860();s=data.Ship>=0&&data.Ship<Game.ShipNames.Length?Game.ShipNames[data.Ship]:"—";break;
    case 19:s=game.ReadHomeData860().Sector.ToString("D2");break;case 20:s=game.ReadHomeData860().Tokens.ToString();break;
   }
   if(s==null)throw new ArgumentOutOfRangeException();return Encoding.UTF8.GetBytes(Localization1104.Text(s));
  }
 }
}
