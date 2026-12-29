#if NP1160_NATIVE_CORE
import SwiftUI
import GameController

/// Source current PC stable IDs; only actual native routes are editable.
struct NP1160ControlsMenu:View{
    let core:NP1160NativeSession,language:Int,changed:()->Void,back:()->Void,failed:(String)->Void
    @State private var keys:[Int:Int]=[:]
    @State private var pads:[Int:Int]=[:]
    @State private var dead=30
    @State private var row=0
    @State private var column=0
    @State private var notice=""
    @State private var previous=0
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),pearl=Color(red:1,green:250/255,blue:242/255)
    private let ids=[0,1,2,3,6,65,21,7,35,8,9,41,64,66]
    private let keyChoices=Array(65...90)+Array(48...57)+[9,32,33,34,37,38,39,40,160,161,162,163,164,165,187,189]+Array(96...105)+Array(112...123).filter{$0 != 117 && $0 != 119}
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    private func name(_ id:Int)->String{
        switch id{
        case 0:return local("Move left","Ruch w lewo","Links bewegen","Движение влево")
        case 1:return local("Move right","Ruch w prawo","Rechts bewegen","Движение вправо")
        case 2:return local("Move forward","Ruch do przodu","Vorwärts","Движение вперёд")
        case 3:return local("Move back","Ruch do tyłu","Rückwärts","Движение назад")
        case 6:return local("Fire","Strzał","Feuer","Огонь")
        case 65:return "LANCE"
        case 21:return local("Shield","Tarcza","Schild","Щит")
        case 7:return local("Bomb","Bomba","Bombe","Бомба")
        case 35:return local("Boost","Dopalacz","Schub","Форсаж")
        case 8:return local("Armory","Koło uzbrojenia","Waffenauswahl","Выбор оружия")
        case 9:return local("Pause","Pauza","Pause","Пауза")
        case 41:return "P2 · "+local("Boost","Dopalacz","Schub","Форсаж")
        case 64:return "P2 · "+local("Shield","Tarcza","Schild","Щит")
        default:return "P2 · LANCE"
        }
    }
    private func keyName(_ v:Int)->String{if v==32{return "SPACE"};if v==9{return "TAB"};return SourceControls586.keyName(v)}
    private func padName(_ v:Int)->String{
        if v==0{return local("None","Brak","Keine","Нет")}
        if v<0{return local("Custom","Własne","Benutzerdefiniert","Своё")}
        if v<=15{return ["✕ / A","○ / B","□ / X","△ / Y","SHARE","PS","OPTIONS","L3","R3","L1","R1","↑","↓","←","→"][v-1]}
        return ["L X","L Y","R X","R Y","L2","R2"][(v-16)/2]+((v-16)%2==0 ? "−":"+")
    }
    var body:some View{
        ZStack{
            Color(red:11/255,green:20/255,blue:30/255)
            VStack(spacing:8){
                HStack{Text(local("CONTROLS","STEROWANIE","STEUERUNG","УПРАВЛЕНИЕ")).font(NP1160UIFont.size(3));Spacer();Button(local("BACK","WRÓĆ","ZURÜCK","НАЗАД"),action:back)}
                HStack{Text(local("ACTION","AKCJA","AKTION","ДЕЙСТВИЕ")).frame(maxWidth:.infinity,alignment:.leading)
                    Text(local("KEYBOARD","KLAWIATURA","TASTATUR","КЛАВИАТУРА")).frame(width:250)
                    Text(local("CONTROLLER","KONTROLER","CONTROLLER","ГЕЙМПАД")).frame(width:250)}
                ScrollViewReader{proxy in
                    ScrollView{VStack(spacing:3){
                        ForEach(Array(ids.enumerated()),id:\.element){n,id in actionRow(id,n).id(n)}
                        HStack{
                            Text(local("STICK DEADZONE","MARTWA STREFA","TOTZONE","МЁРТВАЯ ЗОНА"))
                            Spacer();Slider(value:Binding(get:{Double(dead)},set:{edit(5,0,Int($0.rounded()))}),in:10...60,step:5).frame(width:320).tint(pearl);Text("\(dead)%").frame(width:80)
                        }.padding(9).background(row==ids.count ? pearl.opacity(0.18):.clear).id(ids.count)
                        Button(local("RESTORE DEFAULT CONTROLS","PRZYWRÓĆ DOMYŚLNE STEROWANIE","STANDARDSTEUERUNG","СБРОСИТЬ УПРАВЛЕНИЕ")){edit(6,0,0)}
                            .padding(9).background(row==ids.count+1 ? pearl.opacity(0.18):.clear).id(ids.count+1)
                    }}.onChange(of:row){v in proxy.scrollTo(v,anchor:.center)}
                }
                Text(notice).font(NP1160UIFont.size(0)).foregroundColor(pearl).frame(height:20)
                Text(local("D-PAD: SELECT / CHANGE · A: SWITCH COLUMN · B: BACK","KRZYŻAK: WYBÓR / ZMIANA · A: KOLUMNA · B: WRÓĆ","STEUERKREUZ: AUSWAHL · A: SPALTE · B: ZURÜCK","КРЕСТОВИНА: ВЫБОР · A: СТОЛБЕЦ · B: НАЗАД")).font(.system(size:12))
            }.padding(30)
        }.frame(width:1280,height:720).foregroundColor(ink).font(NP1160UIFont.size(0))
            .buttonStyle(.plain).onAppear{reload();previous=padButtons()}.onReceive(tick){_ in poll()}
    }
    private func actionRow(_ id:Int,_ n:Int)->some View{
        HStack{
            Text(name(id)).frame(maxWidth:.infinity,alignment:.leading)
            if let k=keys[id]{Menu{ForEach(keyChoices,id:\.self){v in Button(keyName(v)){edit(2,id,v)}}}label:{Text(keyName(k)).frame(width:250,height:31).background(row==n && column==0 ? pearl.opacity(0.2):.clear)}}
            else{Text("—").frame(width:250)}
            Menu{ForEach(0...27,id:\.self){v in Button(padName(v)){edit(3,id,v)}}}label:{Text(padName(pads[id] ?? 0)).frame(width:250,height:31).background(row==n && column==1 ? pearl.opacity(0.2):.clear)}
        }.padding(.horizontal,9).background(row==n ? pearl.opacity(0.09):.clear)
    }
    private func reload(){
        do{for id in ids{let k=try core.controls(0,action:Int32(id)),p=try core.controls(1,action:Int32(id));if k>=0{keys[id]=Int(k)};pads[id]=Int(p)};dead=Int(try core.controls(4))}catch{failed(String(describing:error))}
    }
    private func edit(_ op:Int32,_ id:Int,_ value:Int){
        do{let result=try core.controls(op,action:Int32(id),value:Int32(value))
            if result==1{notice="";changed();reload()}
            else{notice=local("Binding unavailable or conflicts","Przypisanie niedostępne lub konflikt","Belegung nicht möglich oder Konflikt","Назначение недоступно или конфликт")}
        }catch{failed(String(describing:error))}
    }
    private func padButtons()->Int{
        guard let p=GCController.current?.extendedGamepad else{return 0}
        return (p.dpad.up.isPressed ? 1:0)|(p.dpad.down.isPressed ? 2:0)|(p.dpad.left.isPressed ? 4:0)|(p.dpad.right.isPressed ? 8:0)|(p.buttonA.isPressed ? 16:0)|(p.buttonB.isPressed ? 32:0)
    }
    private func poll(){
        let now=padButtons(),edge=now & ~previous;previous=now
        if edge&32 != 0{back();return}
        if edge&1 != 0{row=max(0,row-1)};if edge&2 != 0{row=min(ids.count+1,row+1)}
        if edge&16 != 0{if row==ids.count+1{edit(6,0,0)}else{column=1-column}}
        let d=edge&4 != 0 ? -1:edge&8 != 0 ? 1:0
        guard d != 0 else{return}
        if row==ids.count{edit(5,0,max(10,min(60,dead+d*5)));return}
        guard ids.indices.contains(row)else{return};let id=ids[row]
        if column==0,let k=keys[id]{let i=keyChoices.firstIndex(of:k) ?? 0;edit(2,id,keyChoices[(i+d+keyChoices.count)%keyChoices.count])}
        else{let p=max(0,pads[id] ?? 0);edit(3,id,(p+d+28)%28)}
    }
}
#endif
