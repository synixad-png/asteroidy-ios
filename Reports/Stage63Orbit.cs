using System.Reflection;
static class T{
 static Assembly a=Assembly.Load("Asteroidy");
 const BindingFlags F=BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static|BindingFlags.Instance;
 static int checks;static void Check(bool b,string m){if(!b)throw new Exception(m);checks++;}
 static object? Invoke(object o,string n,params object[] p)=>o.GetType().GetMethod(n,F)!.Invoke(o,p);
 static object? Static(Type t,string n,params object[] p)=>t.GetMethod(n,F)!.Invoke(null,p);
 static object Get(object o,string n)=>o.GetType().GetField(n,F)!.GetValue(o)!;
 static void Put(object o,string n,object v)=>o.GetType().GetField(n,F)!.SetValue(o,v);
 static float XYZ(object p,string k)=>(float)Get(p,k);
 static void Main(){
  var coreType=a.GetType("Nebulance.IOS.CoreSession")!;
  var orbit=a.GetType("Asteroidy.OrbitWorld50")!;
  var mode=a.GetType("Asteroidy.Mode")!;
  var frame=a.GetType("Nebulance.IOS.FrameInput")!;
  var c=Activator.CreateInstance(coreType,1160)!;var game=Get(c,"game");
  Invoke(c,"ConfigureCampaign",1,1);
  // Start real orbit mode without simulating a completed campaign or unlocking a save.
  Put(game,"PlanetHub50",true);Put(game,"SceneTransitions",false);
  Invoke(game,"EnterOrbit50",true);Check(Get(game,"Mode").ToString()=="Orbit","orbit mode");
  Put(game,"DevEnabled",true);
  foreach(int m in Enumerable.Range(1,25)){
   var pos=Get(game,"OrbitPosition50");
   Put(game,"OrbitTarget50",m);
   var zero=Activator.CreateInstance(frame)!;
   for(int t=0;t<3;t++){
    Invoke(c,"Tick",zero,zero);
    var rows=(float[])Invoke(c,"OrbitUI1160")!;
    var bearing=Static(orbit,"Route51",Get(game,"OrbitPosition50"),m)!;
    Check(rows.Length==282 && rows[0]==1 && rows[1]==m,"route header");
    Check(rows[22]==XYZ(bearing,"X")&&rows[23]==XYZ(bearing,"Y")&&rows[24]==XYZ(bearing,"Z"),"source bearing");
    bool ready=(bool)game.GetType().GetProperty("OrbitMissionReady51",F)!.GetValue(game)!;
    Check(rows[25]==(ready?1:0),"readiness");
    for(int k=1;k<=25;k++){
     int i=32+(k-1)*10;var p=Static(orbit,"Beacon",k)!;
     Check(rows[i]==XYZ(p,"X")&&rows[i+1]==XYZ(p,"Y")&&rows[i+2]==XYZ(p,"Z"),"beacon");
     Check(rows[i+9]==((bool)Static(orbit,"Visible",Get(game,"OrbitCamera50"),p)!?1:0),"terrain occlusion");
     Check(rows[i+6]==(k==m?8:2.5f)&&rows[i+8]==(k==m?1:.6f),"beacon ring/alpha");
    }
   }
  }
  Console.WriteLine($"STAGE63_NATIVE_ORBIT_PASS controls={checks} targets=25; actual PC Route51, readiness, visibility, ring");
 }
}
