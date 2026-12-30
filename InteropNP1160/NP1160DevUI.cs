using System;using System.Drawing;using System.Globalization;using System.Text;using Asteroidy;
namespace Nebulance.IOS{
 public sealed partial class CoreSession{
  // One source DEV state. Touch sends the same row clicks and key actions as PC.
  bool devTunnelPending1160;
  readonly float[] devFrame1160=new float[144];
  static readonly string[] devLabels1160={"PLANSZA / SEKTOR","SCENA","NIESKOŃCZONE ŻYCIA","NIESKOŃCZONE ŻETONY","CAŁY ARSENAŁ","ULEPSZENIA NA MAX","BROŃ TESTOWA","URUCHOM TEST →","WRÓĆ"};
  static readonly string[] devArrivalLabels1160={"PLANETA / SEKTOR","STATEK","ODTWÓRZ PRZERYWNIK","WRÓĆ DO DEV"};
  internal CoreSession(Game preview){game=preview??throw new ArgumentNullException("preview");}
  public CoreSession DevPreview1160(){return game.DevArrival1060==null?null:new CoreSession(game.DevArrival1060);}
  public float[] DevFrame1160(double now,int action,int key,float x,float y,bool advance){
   if(double.IsNaN(now)||double.IsInfinity(now))throw new ArgumentException("DEV clock");
   bool launch=false;
   if(action==1&&!game.DevOpen)game.OpenDev();
   else if(game.DevOpen){
    if(action==2){float sx=x-90;int step=game.DevLance?30:45;int row=(int)((y-160)/step);
     launch=!game.DevArrivalPicker1060&&game.DevArrival1060==null&&sx>=60&&sx<=1040&&y>=160&&y<160+game.DevRows(9)*step&&row>=0&&row<game.DevRows(9)&&game.DevRowId(row,9)==7;
     game.DevClick(sx,y);
    }else if(action==3){launch=!game.DevArrivalPicker1060&&game.DevArrival1060==null&&key==13&&game.DevSelection==7;game.DevInput(key);}
    else if(action==4)game.CloseDev();
   }
   if(launch&&!game.DevOpen&&game.DevEnabled&&game.DevScene==2&&game.TransitionEligible909)devTunnelPending1160=true;
   if(advance&&game.DevArrival1060!=null)game.TickDevArrival1060(now);
   Array.Clear(devFrame1160,0,devFrame1160.Length);var f=devFrame1160;
   bool picker=game.DevArrivalPicker1060;int count=picker?Game.DevArrivalRows1060:game.DevRows(9);
   f[0]=game.DevOpen?1:0;f[1]=picker?1:0;f[2]=game.DevArrival1060!=null?1:0;f[3]=picker?game.DevArrivalFocus1060:game.DevSelection;f[4]=launch&&!game.DevOpen?1:0;f[5]=count;
   f[6]=game.DevScene;f[7]=game.DevLevel;f[8]=game.DevArrivalShip1060;f[9]=(int)game.Mode;f[10]=game.DevEnabled?1:0;f[11]=devTunnelPending1160?1:0;
   f[12]=90+Game.DevArrivalButtonX1060;f[13]=Game.DevArrivalButtonY1060;f[14]=Game.DevArrivalButtonWidth1060;f[15]=Game.DevArrivalButtonHeight1060;
   for(int row=0;row<count;row++){
    int id=picker?row:game.DevRowId(row,9);int b=16+row*8;int step=picker?Game.DevArrivalStep1060:game.DevLance?30:45;
    f[b]=id;f[b+1]=150;f[b+2]=(picker?Game.DevArrivalTop1060:160)+row*step;f[b+3]=980;f[b+4]=step-(picker?7:5);f[b+5]=id==(picker?game.DevArrivalFocus1060:game.DevSelection)?1:0;
    f[b+6]=!picker&&id>=9&&id<=12?game.LanceSlider(id-9):-1;f[b+7]=0;
   }return f;
  }
  public byte[] DevText1160(int index){
   string s=null;bool picker=game.DevArrivalPicker1060;int row=index/2;bool value=(index&1)!=0;
   if(index>=0&&row<(picker?Game.DevArrivalRows1060:game.DevRows(9))){
    int id=picker?row:game.DevRowId(row,9);
    if(picker){if(!value)s=devArrivalLabels1160[id];else s=id==0?game.DevArrivalSector1060.ToString("00")+" / "+UiAtlas860.PlanetTitle(game.DevArrivalSector1060):id==1?Game.ShipNames[game.DevArrivalShip1060]:id==2?"ODTWÓRZ":"WRÓĆ";}
    else if(id==13)s=value?(game.DevLanceHoming?"WŁĄCZONE":"WYŁĄCZONE"):"LANCE · SAMONAPROWADZANIE";
    else if(id>=9)s=value?game.LanceValue(id-9).ToString(id==12?"0":"0.0",CultureInfo.InvariantCulture):Game.LanceLabels[id-9];
    else if(!value)s=devLabels1160[id];
    else switch(id){
     case 0:s=game.DevLevel.ToString("00")+" / "+UiAtlas860.PlanetTitle(game.DevLevel);break;
     case 1:s=game.DevScene==0?"POZIOM":game.DevScene==1?"BOSS / SEKTOR "+game.DevLevel:game.DevScene==2?"TUNEL PO SEKTORZE "+Game.DevTunnelSector909(game.DevLevel):"PLANETA GŁÓWNA / ORBITA";break;
     case 2:s=game.DevInfinite?"WŁĄCZONE":"WYŁĄCZONE";break;case 3:s=game.DevMoney?"10000 / ODNAWIANE":"WYŁĄCZONE";break;
     case 4:s=game.DevArsenal?"PEŁNY ARSENAŁ + DRON":"BROŃ STARTOWA";break;case 5:s=game.DevMax?"MOC III / TEMPO II / DRON II":"STANDARD";break;
     case 6:s=game.DevLance?"LANCE / RAKIETA 3D":game.DevPlasma500?"PLAZMA LASSO / BEZ LIMITU":"BROŃ STANDARDOWA";break;case 7:s="NOWA SESJA DEV";break;case 8:s="ZAMKNIJ PANEL";break;
    }
   }else switch(index){case 40:s=picker?"DEV / PRZERYWNIKI PLANET":"DEV / LABORATORIUM LOTU";break;case 41:s=picker?"PODGLĄD PODEJŚCIA":"WYBIERZ TEST";break;case 42:s="PRZERYWNIKI PLANET";break;case 43:s=picker?"Wszystkie sektory dostępne. Podgląd nie uruchamia misji ani zapisu.":"↑ ↓ wybór · ← → zmiana · ENTER / A zatwierdź · ESC / B powrót";break;case 44:s="WRÓĆ";break;}
   if(s==null)throw new ArgumentOutOfRangeException("index");return Encoding.UTF8.GetBytes(Localization1104.Text(s));
  }
 }
}
