using System.Reflection;using System.Text;using Asteroidy;using Nebulance.IOS;
var type=typeof(Game).Assembly.GetType("Asteroidy.Localization1104")!;
var text=type.GetMethod("Text",BindingFlags.Static|BindingFlags.NonPublic)!;
string L(string s)=>(string)text.Invoke(null,new object[]{s})!;
string[][] expected={
 new[]{"STATEK W TLE","BACKGROUND SHIP","STATEK W TLE","SCHIFF IM HINTERGRUND","КОРАБЛЬ НА ФОНЕ"},
 new[]{"TRANSPORT W TLE","BACKGROUND TRANSPORT","TRANSPORT W TLE","TRANSPORTER IM HINTERGRUND","ТРАНСПОРТ НА ФОНЕ"},
 new[]{"WIR","VORTEX","WIR","WIRBEL","ВИХРЬ"},
 new[]{"BRYLY","PARTS","BRYLY","TEILE","ЧАСТИ"},
 new[]{"HP GRUP","GROUP HP","HP GRUP","GRUPPEN-HP","ОЗ ГРУПП"},
 new[]{"KOOP","CO-OP","KOOP","KOOP","КООП"}
};
int checks=0;void Check(bool ok,string why){if(!ok)throw new Exception(why);checks++;}
var c=new CoreSession(7200);Check(c.UILanguage(-1)==0,"native default EN");
for(int lang=0;lang<4;lang++){
 c.UILanguage(lang);
 foreach(var e in expected){
  var actual=L(e[0]);Check(actual==e[lang+1],$"lang={lang} {e[0]} '{actual}'");var compound=L(e[0]+" · 108 / 108");Check(compound==e[lang+1]+" · 108 / 108","compound");
 }
 foreach(var planet in new[]{"NEW HOME","BOREAS","MIRROR","ECLIPSE","MORPH","AETHER"})Check(L(planet)==planet,"canonical planet "+planet);
 foreach(int mission in new[]{5,21}){
  var s=new CoreSession(7200+mission);s.OpenDiagnostic(mission,1,"hud-localization-"+mission);
  s.UILanguage(lang);string status=Encoding.UTF8.GetString(s.HudUIText(25));
  string suffix=expected[mission==5?0:1][lang+1];
  Check(status.Contains(suffix),$"actual HUD m{mission} l{lang}: {status}");Console.WriteLine($"ACTUAL_HUD_PASS mission={mission} lang={lang} {status}");
 }
}
Console.WriteLine($"LOCALIZATION_PASS checks={checks} languages=4 actual mission HUDs=8");
