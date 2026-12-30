using System.Reflection;using System.Diagnostics;using System.Numerics;using Asteroidy;using Nebulance.IOS;
// Test-only pilot: reads genuine route geometry and steers via FrameInput.
// Does not mutate route, HP, hazards, tokens, saves, or invulnerability.
sealed class TunnelPilot {
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 static object Get(object o,string n)=>o.GetType().GetField(n,F)!.GetValue(o)!;
 static double D(object o,string n)=>(double)Get(o,n);
 static (double x,double y) XY(object p)=>(D(p,"X"),D(p,"Y"));
 static double Dist(double x,double y,double ax,double ay,double bx,double by){double vx=bx-ax,vy=by-ay,t=Math.Clamp(((x-ax)*vx+(y-ay)*vy)/Math.Max(vx*vx+vy*vy,1e-8),0,1);return Math.Sqrt(Math.Pow(x-ax-vx*t,2)+Math.Pow(y-ay-vy*t,2));}
 readonly FieldInfo flight=typeof(Game).GetField("TransitionP1_909",F)!;
 double tx,ty;int last=-100;object? prev;
 public FrameInput Input(Game g,int tick){
  var p=flight.GetValue(g);if(p==null)return new FrameInput{Flags=1};
  if(!ReferenceEquals(prev,p)){prev=p;last=-100;tx=ty=0;}
  if(tick-last>=10){
   last=tick;var route=Get(p,"Route");var at=route.GetType().GetMethod("AtTime",F)!;var radius=route.GetType().GetMethod("Radius",F)!;
   double s=D(p,"S"),t=D(p,"Elapsed"),progress=D(p,"Progress");var xy=XY(Get(p,"Position"));
   double speed=Math.Max(.1,(double)at.Invoke(route,new object[]{Math.Min(60,progress+.15)})!-s)/.15;
   double end=(double)at.Invoke(route,new object[]{Math.Min(60,progress+1.6)})!;
   var chords=new List<(double dt,double ax,double ay,double bx,double by)>();
   foreach(var laser in (Array)Get(route,"Lasers")){
    double ls=D(laser!,"S");if(ls<s-2||ls>end)continue;
    double lo=progress,hi=Math.Min(60,progress+1.6);for(int k=0;k<12;k++){double mid=(lo+hi)*.5;if((double)at.Invoke(route,new object[]{mid})!<ls)lo=mid;else hi=mid;}double dt=Math.Max(0,(lo+hi)*.5-progress);
    var pose=laser!.GetType().GetMethod("Pose",F)!;var energy=laser.GetType().GetMethod("Energy",F)!;
    for(int k=-1;k<=1;k++){double when=t+dt+k*.10;if((double)energy.Invoke(laser,new object[]{when})!<=.5)continue;var chord=pose.Invoke(laser,new object[]{when})!;var a=XY(Get(chord,"A"));var b=XY(Get(chord,"B"));chords.Add((dt,a.x,a.y,b.x,b.y));}
   }
   var rocks=g.TunnelItems.Where(i=>!i.Coin&&i.Z>=0&&i.Z<3+speed*1.6).Select(i=>(dt:Math.Max(0,(i.Z-3)/speed),x:(double)i.X,y:(double)-i.Y)).ToArray();
   double best=double.MaxValue;
   for(int ring=0;ring<=3;ring++)for(int k=0;k<(ring==0?1:24);k++){
    double a=k*2*Math.PI/24,r=ring*1.05,maxR=(double)radius.Invoke(route,new object[]{Math.Min(end,s+speed*.45),a,.85})!-1.35;
    if(r>maxR&&ring>0)continue;double x=r*Math.Cos(a),y=r*Math.Sin(a),dist=Math.Sqrt(Math.Pow(x-xy.x,2)+Math.Pow(y-xy.y,2));
    double cost=.12*dist+.025*r*r;
    (double x,double y) At(double dt){double f=dist<.01?1:Math.Clamp(dt*5.2/dist,0,1);return (xy.x+(x-xy.x)*f,xy.y+(y-xy.y)*f);}
    foreach(var ch in chords){var v=At(ch.dt);double d=Dist(v.x,v.y,ch.ax,ch.ay,ch.bx,ch.by);cost+=50*Math.Pow(Math.Max(0,1.52-d),2)/(1+ch.dt);}
    foreach(var rock in rocks){var v=At(rock.dt);double d=Math.Sqrt(Math.Pow(v.x-rock.x,2)+Math.Pow(v.y-rock.y,2));cost+=30*Math.Pow(Math.Max(0,1.65-d),2)/(1+rock.dt);}
    if(cost<best){best=cost;tx=x;ty=y;}
   }
  }
  return new FrameInput{MoveX=(float)Math.Clamp((tx-g.TunnelX)*1.8,-1,1),MoveY=(float)Math.Clamp((-ty-g.TunnelY)*1.8,-1,1),Flags=1};
 }
}
static class CampaignTest{
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Instance;
 static float Clamp(float x,float lo=-1,float hi=1)=>Math.Min(hi,Math.Max(lo,x));
 static int Main(string[] args){
  int difficulty=args.Length>0?int.Parse(args[0]):0,seed=args.Length>1?int.Parse(args[1]):71001;
  var c=new CoreSession(seed);c.ConfigureCampaign(1,difficulty);
  var g=(Game)typeof(CoreSession).GetField("game",F)!.GetValue(c)!;
  var bt=typeof(Game).Assembly.GetType("Asteroidy.BalanceAgent650")!;
  var bot=Activator.CreateInstance(bt,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic,null,new object[]{seed,2},null)!;
  var components=typeof(Game).Assembly.GetType("Asteroidy.Sphere67")!.GetMethod("Components",BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static)!;var pointType=components.GetParameters()[1].ParameterType;var decide=bt.GetMethod("Decide",F)!;var worldDelta=typeof(Game).GetMethod("WorldDelta67",F)!;var screenVector=typeof(Game).GetMethod("ScreenVector67",F)!;
  bool Command(CampaignAction a,int n=0)=>c.CampaignCommand(a,n);
  int buys=0,talents=0,rocketShots=0,tunnels=0,checks=0,oldMask=0,boundLevel=0,boundGen=-1,previousLives=-1,previousAmmo=0;bool pendingTalent=false;int lastTalentLevel=-1,resumeChecks=0,expectedMask=0;var sw=Stopwatch.StartNew();
  var tunnelPilot=new TunnelPilot();TransitionWorld1160? world=null;Mode lastMode=(Mode)(-1);int lastMission=0;string outcome="TIMEOUT";int tick=0,lastAction=-1000;
  if(!Command(CampaignAction.StartFresh))throw new Exception("START");
  for(;tick<120*3600;tick++){
   c.ReadCampaign(out var s);c.Read(out var f);var route=c.CampaignRoute1160();var mode=(Mode)s.Mode;
   if(g.DevEnabled)throw new Exception("DEV unexpectedly enabled");
   if(previousLives>=0&&f.Lives<previousLives)Console.WriteLine($"LIFE_LOST mission={s.Level} mode={mode} lives={f.Lives} hull={g.Hull78}/{g.MaxHull78} armor={g.Armor78}/{g.MaxArmor78} weapon={g.Weapon} ammo={g.IonAmmo} notice={g.Notice}");
   if(mode==Mode.Playing&&previousAmmo>g.IonAmmo)rocketShots+=previousAmmo-g.IonAmmo;
   previousLives=f.Lives;previousAmmo=g.IonAmmo;
   if(s.CompletedMask!=oldMask){int delta=s.CompletedMask & ~oldMask;Console.WriteLine($"CAMPAIGN_MARK mission={s.Level} mask={s.CompletedMask:X6} added={delta:X6} lives={f.Lives} tokens={f.Tokens} score={f.Score} tick={tick}");oldMask=s.CompletedMask;}
   if(mode!=lastMode||s.Level!=lastMission){Console.WriteLine($"MODE={mode} mission={s.Level} lives={f.Lives} tokens={f.Tokens} score={f.Score} tick={tick}");if(lastMode==Mode.Tunnel&&mode!=Mode.GameOver)tunnels++;lastMode=mode;lastMission=s.Level;}
   if(route[7]!=0||mode==Mode.Victory&&BitOperations.PopCount((uint)s.CompletedMask)>=24){outcome="VICTORY";break;}
   if(mode==Mode.GameOver||f.Lives<=0){outcome="DEFEAT";break;}
   if(tick%120==0){
    var h=c.HudUIFrame(tick/120.0); if(h.Length!=392||h.Any(v=>!float.IsFinite(v))||!float.IsFinite(f.Time))throw new Exception("nonfinite HUD/state");checks+=2;
   }
   if(s.Level>=4&&s.Level<=24&&s.Level%4==0){var p=c.TransitionPolicy();if((p[3]&(4|8))!=0&&(boundLevel!=s.Level||boundGen!=p[2])){
      world?.Dispose();world=new TransitionWorld1160(s.Level/4-1);int chunks=0;while(world.Next()!=0)chunks++;if(!world.Complete||!c.BindTransition(world))throw new Exception("route bind "+s.Level);boundLevel=s.Level;boundGen=p[2];Console.WriteLine($"REAL_SOURCE_TUNNEL_BOUND mission={s.Level} chunks={chunks}");}
   }
   FrameInput input=new();
   if(s.SceneBusy==0){
    if(mode==Mode.Menu&&pendingTalent){
     float[] Eq(int action,int key=0,float x=0,float y=0)=>c.EquipmentFrame(tick/120.0,1,action,key,x,y,false);
     float[] Click(float[] f,int index){int j=32+6*index;return Eq(4,0,f[j+2]+f[j+4]/2,f[j+3]+f[j+5]/2);}
     var eq=Eq(1);Console.WriteLine($"STORE_TALENT_OPEN open={eq[0]} trade={eq[20]} earned={g.FreeTrophies78}");
     if(eq[0]>0){eq=Click(eq,5);if((int)eq[15]==5){for(int n=0;n<12;n++){
       int id=Enumerable.Range(0,3).Where(i=>g.TalentUnlocked78(i)&&g.FreeTrophies78>=g.TalentPrice78(i)).OrderBy(i=>g.TalentRank78(i)).ThenBy(i=>i).FirstOrDefault(-1);if(id<0)break;
       int old=g.TalentRank78(id);eq=Click(eq,6+id);eq=Click(eq,12);
       if(g.TalentRank78(id)==old)break;talents++;Console.WriteLine($"TALENT_BUY mission={s.Level} id={id} rank={g.TalentRank78(id)} remaining={g.FreeTrophies78}");
      }}Eq(2,27);}
     pendingTalent=false;if(!Command(CampaignAction.ContinueSaved)){outcome="CONTINUE_FAIL";break;}resumeChecks++;
    }
    else if(mode==Mode.Orbit&&lastTalentLevel!=s.Level&&g.FreeTrophies78>0&&Enumerable.Range(0,3).Any(i=>g.TalentUnlocked78(i)&&g.FreeTrophies78>=g.TalentPrice78(i))){
     pendingTalent=true;lastTalentLevel=s.Level;expectedMask=s.CompletedMask;Command(CampaignAction.ReturnMenu);
    }
    else if(mode==Mode.Orbit){if(expectedMask!=0&&s.CompletedMask!=expectedMask)throw new Exception("save resume lost campaign");expectedMask=0;int target=Enumerable.Range(1,24).FirstOrDefault(m=>(s.CompletedMask&(1<<(m-1)))==0&&(s.UnlockedMask&(1<<(m-1)))!=0);if(target>0){if(s.OrbitTarget!=target)Command(CampaignAction.SelectOrbit,target);var nav=c.OrbitUI1160();if((int)nav[2]==target&&Command(CampaignAction.ConfirmOrbit)){lastAction=tick;}else{var bearing=Activator.CreateInstance(pointType,nav[22],nav[23],nav[24])!;var d=(V)components.Invoke(null,new object[]{g.Ship,bearing})!;var sx=(V)screenVector.Invoke(g,new object[]{new V(1,0)})!;var sy=(V)screenVector.Invoke(g,new object[]{new V(0,1)})!;float len=Math.Max(.001f,d.Length);float x=(d.X*sx.X+d.Y*sx.Y)/len,y=(d.X*sy.X+d.Y*sy.Y)/len;input=new FrameInput{MoveX=x,MoveY=y,AimX=x,AimY=y,Flags=8};}}}
    else if(mode==Mode.Intro&&s.IntroTime>1.0f)Command(CampaignAction.SkipCinematic);
    else if(mode==Mode.Shop&&tick-lastAction>=60){
     // Use actual source shop eligibility and prices. No free inventory.
     foreach(int item in new[]{5,10,11,2,1,3,14,0,7,8,6,9,4}){
       for(int n=0;n<6;n++){
        if(item==5&&g.Lives>=4)break;
        if(item==4&&g.ShieldCharges>=1)break;
        if(item==3&&g.RapidLevel>=2&&g.Bombs>=1)break;
        if(item==11&&g.IonAmmo>=100)break;
        if(item>=6&&item<=9&&g.Tokens<g.Price(item)+100)break;
        if(s.Level>=13&&!g.LanceOwned&&item!=10&&item!=5&&item!=2&&g.Tokens<350)break;
        if(!g.Available(item)||g.Price(item)<=0||g.Tokens<g.Price(item))break;
        if(!Command(CampaignAction.Buy,item))break;buys++;Console.WriteLine($"SHOP_BUY mission={s.Level} item={item} tokens={g.Tokens}");
       }
     }
     if(g.SwarmOwned)Command(CampaignAction.Equip,(int)Weapon.Swarm);else if(g.ScatterOwned&&s.Level<13)Command(CampaignAction.Equip,(int)Weapon.Scatter);if(Command(CampaignAction.ContinueShop))lastAction=tick;
    }
    else if(route[9]!=0&&tick-lastAction>=120){if(Command(CampaignAction.SkipCinematic))lastAction=tick;}
    else if(mode==Mode.Playing&&s.SummaryActive!=0){if(s.SummaryTime>5.2f)input.Flags=tick%120==0?1:0;}
    else if(mode==Mode.Playing&&s.SummaryActive==0&&!g.SectorSecured){
      var i=(Input)decide.Invoke(bot,new object[]{g,1f/120})!;
      var relay=g.Relays956.FirstOrDefault(q=>q.Alive&&q.Landed);
      if(relay!=null&&!g.SectorSecured){var d=(V)worldDelta.Invoke(g,new object[]{relay.P,g.Ship})!;var sx=(V)screenVector.Invoke(g,new object[]{new V(1,0)})!;var sy=(V)screenVector.Invoke(g,new object[]{new V(0,1)})!;float len=Math.Max(.001f,d.Length),ax=(d.X*sx.X+d.Y*sx.Y)/len,ay=(d.X*sy.X+d.Y*sy.Y)/len,pace=Clamp((len-125)/90,-.5f,1f);i.AimX67=ax;i.AimY67=ay;i.MoveX67=ax*pace-ay*.2f;i.MoveY67=ay*pace+ax*.2f;i.Fire=true;}
      if(relay==null&&!g.BossActive&&!i.Tarcza145&&(string?)bt.GetProperty("Decision")!.GetValue(bot)!="DODGE"){var pick=g.Pickups.Where(p=>p.Kind==Supply.Token||p.Kind==Supply.Upgrade||p.Kind==Supply.Bomb).Select(p=>(p,d:(V)worldDelta.Invoke(g,new object[]{p.P,g.Ship})!)).Where(p=>p.d.Length<145).OrderBy(p=>p.d.Length).FirstOrDefault();if(pick.p!=null){var sx=(V)screenVector.Invoke(g,new object[]{new V(1,0)})!;var sy=(V)screenVector.Invoke(g,new object[]{new V(0,1)})!;float len=Math.Max(.001f,pick.d.Length);i.MoveX67=(pick.d.X*sx.X+pick.d.Y*sx.Y)/len;i.MoveY67=(pick.d.X*sy.X+pick.d.Y*sy.Y)/len;}}
      bool rockets=g.IonAmmo>0&&g.LanceOwned&&(g.BossActive||g.Bugs.Count>=3)&&tick%30==0;
      input=new FrameInput{MoveX=i.MoveX67,MoveY=i.MoveY67,AimX=i.AimX67,AimY=i.AimY67,Flags=(i.Fire?1:0)|(rockets?2:0)|(i.Tarcza145?4:0)|8|(i.Boost71?32:0)};
      if(g.Bombs>0&&(g.BossActive||g.Bugs.Count>=7)&&tick%360==0)Command(CampaignAction.UseBomb);
    }
    else if(mode==Mode.Tunnel){input=tunnelPilot.Input(g,tick);if(g.Bombs>0&&g.TunnelItems.Count(i=>!i.Coin&&i.Z<10)>=2&&tick%120==0)Command(CampaignAction.UseBomb);}
   }
   c.Tick(input,new FrameInput());
  }
  world?.Dispose();c.ReadCampaign(out var end);c.Read(out var result);
  Console.WriteLine($"NORMAL_CAMPAIGN outcome={outcome} difficulty={difficulty} seed={seed} completed={BitOperations.PopCount((uint)end.CompletedMask)}/24 tunnels={tunnels} actualShopBuys={buys} talentBuys={talents} resumeChecks={resumeChecks} rocketShots={rocketShots} ticks={tick} checks={checks} lives={result.Lives} score={result.Score} elapsed={sw.Elapsed}");
  return outcome=="VICTORY"?0:2;
 }
}
