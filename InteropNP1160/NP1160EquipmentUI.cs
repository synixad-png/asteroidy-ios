using System;
using System.Drawing;
using System.Text;
using Asteroidy;
namespace Nebulance.IOS{
 public sealed partial class CoreSession{
  // Source Game owns all ship choice, start, equip, unlock, currency, upgrades,
  // transaction rollback and checkpoint persistence. This is presentation only.
  readonly UiJelly860 equipmentJelly1160=new UiJelly860();
  readonly float[] equipmentFrame1160=new float[120];
  int equipmentPage1160;
  static readonly RectangleF[] shipChoice1160={new RectangleF(84,228,278,338),new RectangleF(420,228,278,338),new RectangleF(756,228,278,338),new RectangleF(84,593,370,78),new RectangleF(470,593,284,78),new RectangleF(784,593,410,78)};
  public float[] EquipmentFrame(double seconds,int page,int action,int key,float x,float y,bool reduced){
   if(double.IsNaN(seconds)||double.IsInfinity(seconds)||page<0||page>1)throw new ArgumentException("equipment input");
   if(action==1){
    equipmentPage1160=page;equipmentJelly1160.Clear();
    if(page==0)game.OpenHangar();else game.OpenUnifiedStore();
   }
   if(equipmentPage1160!=page)throw new InvalidOperationException("equipment page not opened");
   if(page==0){
    if(action==2)game.HangarKey(key);
    else if(action==4)game.HangarClick(x,y);
   }else{
    if(action==2)game.UnifiedStoreKey(key);
    else if(action==3)game.UnifiedStoreHover860(x,y);
    else if(action==4)game.UnifiedStoreClick(x,y);
   }
   var f=equipmentFrame1160;Array.Clear(f,0,f.Length);
   f[0]=(page==0?game.HangarOpen:game.UnifiedStoreOpen)?1:0;f[1]=page;
   f[2]=game.ShipType;f[3]=game.Difficulty;f[4]=game.PlanetHub50?1:0;f[5]=game.CoopEnabled62?1:0;
   f[6]=game.Mode!=Mode.Menu?1:0;f[7]=game.SceneBusy?1:0;f[8]=game.Tokens;f[9]=game.FreeTrophies78;f[10]=game.Level;f[11]=Localization1104.Current;
   f[12]=game.ProfileSession56?1:0;f[13]=(int)game.Weapon;f[14]=game.TotalSpent;
   if(page==0){
    for(int i=0;i<6;i++){int b=32+i*6;f[b]=i;f[b+1]=game.HangarOpen?1:0;Rect1160(f,b+2,shipChoice1160[i]);}
   }else{
    int cat=game.UnifiedStoreCategory,count=Math.Min(6,game.UnifiedStoreCount(cat)),row=Math.Max(0,Math.Min(count-1,game.UnifiedStoreSelection));
    bool purchase=game.UnifiedStorePurchaseFocus860;
    int focus=game.UnifiedStoreFocusZone==0?cat:game.UnifiedStoreFocusZone==1?6+row:game.UnifiedStoreFocusZone==2?12:13;
    if(focus==12&&!purchase)focus=6+row;
    f[15]=cat;f[16]=count;f[17]=row;f[18]=focus;f[19]=purchase?1:0;f[20]=game.UnifiedStoreCanTrade?1:0;
    if(game.UnifiedStoreOpen&&UiStore860.ActiveEnabled(focus,count,purchase))
     equipmentJelly1160.Select("unifiedstore",UiStore860.Region(focus),focus,UiStore860.Rect(false,focus),new RectangleF(0,0,1280,720),seconds,reduced);
    else equipmentJelly1160.Clear();
    var pose=equipmentJelly1160.Sample(seconds);f[21]=equipmentJelly1160.Visible?1:0;f[22]=equipmentJelly1160.Moving?1:0;f[23]=equipmentJelly1160.ConsumeMove914()?1:0;
    Rect1160(f,24,pose);Rect1160(f,28,UiStore860.Preview);
    for(int i=0;i<14;i++){int b=32+i*6;f[b]=i;f[b+1]=UiStore860.ActiveEnabled(i,count,purchase)?1:0;Rect1160(f,b+2,UiStore860.Rect(false,i));}
   }
   return f;
  }
  public byte[] EquipmentText(int page,int i){
   string s=null;
   if(page==0){
    if(i>=0&&i<15){int ship=i/5,part=i%5;switch(part){
     case 0:s=Game.ShipNames[ship];break;case 1:s=Game.ShipRoles[ship];break;
     case 2:s="ŻYCIA  "+Math.Min(5,(game.Difficulty==0?5:3)+(ship==0?-1:ship==2?1:0));break;
     case 3:s=ship==0?"PRĘDKOŚĆ +12% · CIĄG +18%":ship==2?"PRĘDKOŚĆ -14% · CIĄG -18%":"PRĘDKOŚĆ / CIĄG 100%";break;
     case 4:s=ship==0?"OBRÓT +12% · TEMPO OGNIA -7%":ship==2?"OBRÓT -16% · TEMPO OGNIA +4%":"ZWROTNOŚĆ / OGIEŃ 100%";break;
    }}else switch(i){
     case 15:s="NEBULANCE PRIME";break;case 16:s="WYBÓR STATKU";break;case 17:s="WYBIERZ SWÓJ STATEK";break;
     case 18:s="Ten wybór obowiązuje do końca kampanii · trudność: "+game.DifficultyName;break;case 19:s="AKTYWNY";break;
     case 20:s=game.PlanetHub50?"PLANETA TESTOWA":"KAMPANIA KLASYCZNA";break;case 21:s="TAB / R3 — przełącz tryb startu";break;
     case 22:s="← WRÓĆ";break;case 23:s=(game.PlanetHub50?"LOT: ":"START: ")+Game.ShipNames[game.ShipType]+" →";break;
     case 24:s="← → wybór statku    ENTER / A start    ESC / B powrót";break;
     case 25:s="1 / 2 — gracze    "+game.DifficultyName+"    STATEK: "+Game.ShipNames[game.ShipType];break;
    }
   }else if(page==1){
    int cat=game.UnifiedStoreCategory,count=Math.Min(6,game.UnifiedStoreCount(cat)),row=Math.Max(0,Math.Min(count-1,game.UnifiedStoreSelection));
    if(i>=0&&i<6)s=Game.UnifiedStoreCategories[i]+(cat==i?" *":"");
    else if(i>=6&&i<24){int item=(i-6)/3,part=(i-6)%3;s=item>=count?"":part==0?game.UnifiedStoreName(cat,item)+(row==item?" *":""):part==1?game.UnifiedStoreStatus(cat,item):game.UnifiedStorePrice(cat,item)+(cat==5?" TROF.":" Ż");}
    else switch(i){
     case 24:s="SKLEP";break;case 25:s="SKLEP GŁÓWNY";break;
     case 26:s=game.ProfileSession56?"ŻETONY: "+game.Tokens+"  ·  TROFEA: "+game.FreeTrophies78+"  ·  SEKTOR: "+game.Level.ToString("D2"):"BRAK AKTYWNEJ KAMPANII";break;
     case 27:s="KATALOG / "+Game.UnifiedStoreCategories[cat];break;
     case 28:s="SZCZEGÓŁY WYPOSAŻENIA";break;
     case 29:s=count>0?game.UnifiedStoreName(cat,row):"";break;
     case 30:s=count>0?game.UnifiedStoreStatus(cat,row):"";break;
     case 31:s=count>0?game.UnifiedStoreDetail(cat,row):"";break;
     case 32:s=count>0?"WYMAGANY SEKTOR: "+game.UnifiedStoreRequiredMission(cat,row).ToString("D2"):"";break;
     case 33:s=count>0?"KOSZT: "+game.UnifiedStorePrice(cat,row)+(cat==5?" TROFEA":" ŻETONY"):"";break;
     case 34:s=game.UnifiedStorePurchaseFocus860?"KUP / WYPOSAŻ":"AKTUALNIE WYPOSAŻONY";break;
     case 35:s=game.UnifiedStoreMessage;break;case 36:s="WSTECZ";break;
     case 37:s="STRZAŁKI / DPAD — WYBÓR     ENTER / A — ZATWIERDŹ     ESC / B — WSTECZ";break;
    }
   }
   if(s==null)throw new ArgumentOutOfRangeException();return Encoding.UTF8.GetBytes(Localization1104.Text(s));
  }
 }
}
