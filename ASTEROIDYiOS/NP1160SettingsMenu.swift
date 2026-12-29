#if NP1160_NATIVE_CORE
import SwiftUI
import Metal
import UIKit
import GameController

/// PC Menu139 metadata exported from original Renderer, never guessed.
struct NP1160SettingsCategory:Decodable {
    let name:[String],rows:[NP1160SettingsRow]
}
struct NP1160SettingsRow:Decodable,Identifiable{
    let id:Int,label:[String],hint:[String],defaultIndex:Int,defaultValue:[String],sliderSteps:Int,count:Int,choices:[[String]]
}
/// Native settings only activate options wired to the actual source owner.
/// Until the remaining renderer bindings are ported they are explicitly disabled.
struct NP1160SettingsMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let completed:()->Void,failed:(String)->Void
    @State private var categories=[NP1160SettingsCategory]()
    @Environment(\.np1160Insets) private var insets
    @State private var values=[Int:Int]()
    @State private var counts=[Int:Int]()
    @State private var rawPercent=[Int:Int]()
    @State private var rawPreview=[Int:Int]()
    @State private var previewEpoch=Date()
    @State private var explosionEpoch=Date()
    @State private var lang=0
    @State private var category=0
    @State private var rowFocus = -1
    @State private var first=0
    @State private var confirm=false
    @State private var yes=false
    @State private var finished=false
    @State private var dirty=false
    @State private var musicOpen=false
    @State private var controlsOpen=false
    @State private var logo:UIImage?
    @State private var lastDpad:Int32=0
    @State private var lastA=false
    @State private var lastB=false
    @State private var lastL=false
    @State private var lastR=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    init(core:NP1160NativeSession,audio:NP1160NativeAudioEngine,completed:@escaping ()->Void,failed:@escaping (String)->Void){
        self.core=core;self.audio=audio;self.completed=completed;self.failed=failed
    }
    private func local(_ x:[String])->String {x.indices.contains(lang) ? x[lang]:(x.first ?? "")}
    private func t(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{local([en,pl,de,ru])}
    private var rows:[NP1160SettingsRow]{categories.indices.contains(category) ? categories[category].rows:[]}
    private func value(_ row:NP1160SettingsRow)->String{
        if let raw=rawPercent[row.id]{return "\(raw)%"}
        let index=values[row.id] ?? row.defaultIndex
        return row.choices.indices.contains(index) ? local(row.choices[index]):local(row.defaultValue)
    }
    private var goldPreview:Bool{rows.contains{$0.id==103}}
    private var explosionPreview:Bool{rows.contains{$0.id==113}}
    private var showPreview:Bool{goldPreview||explosionPreview}
    private func supported(_ row:NP1160SettingsRow)->Bool{row.id==16 || row.id==14 || (counts[row.id] ?? 0)>0}
    var body:some View {
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
                Color(red:11/255,green:20/255,blue:30/255)
                ZStack(alignment:.topLeading){
                    Color(red:11/255,green:20/255,blue:30/255)
                    if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31)}
                    Canvas{c,_ in
                        func line(_ y:CGFloat){var p=Path();p.move(to:CGPoint(x:40,y:y));p.addLine(to:CGPoint(x:1240,y:y));c.stroke(p,with:.color(rule),lineWidth:1)}
                        line(64);line(151);line(652)
                        c.draw(Text(t("SETTINGS","USTAWIENIA","EINSTELLUNGEN","НАСТРОЙКИ")).font(NP1160UIFont.size(3)).foregroundColor(ink),at:CGPoint(x:40,y:92),anchor:.topLeading)
                        c.draw(Text(t("SETTINGS","USTAWIENIA","EINSTELLUNGEN","НАСТРОЙКИ")).font(NP1160UIFont.size(0)).foregroundColor(muted),at:CGPoint(x:1240,y:22),anchor:.topTrailing)
                    }.frame(width:1280,height:720)
                    VStack(alignment:.leading,spacing:0){
                        ForEach(categories.indices,id:\.self){i in
                            Button{category=i;rowFocus = -1;first=0}label:{
                                HStack{Text(local(categories[i].name)).font(NP1160UIFont.size(0));Spacer()}
                                    .padding(.leading,16).frame(width:275,height:28.25)
                                    .foregroundColor(i==category ? pearl:ink)
                                    .background(i==category ? pearl.opacity(0.18):Color.clear)
                                    .overlay(alignment:.bottom){Rectangle().fill(rule).frame(height:1)}
                            }.buttonStyle(.plain)
                        }
                    }.frame(width:275).position(x:177.5,y:172+28.25*CGFloat(categories.count)/2)
                    Text(t("Confirm changes before leaving.","Zmiany zatwierdzisz przed wyjściem.","Änderungen vor dem Verlassen bestätigen.","Подтвердите изменения перед выходом."))
                        .font(NP1160UIFont.size(0)).foregroundColor(muted).frame(width:275,alignment:.leading).position(x:177.5,y:574)
                    if categories.indices.contains(category){
                        Text(local(categories[category].name)).font(NP1160UIFont.size(1)).foregroundColor(ink).frame(width:875,alignment:.leading).position(x:784.5,y:184)
                        ScrollViewReader{proxy in
                            ScrollView{
                                VStack(spacing:0){
                                    ForEach(Array(rows.enumerated()),id:\.element.id){i,r in
                                        HStack(spacing:8){
                                            VStack(alignment:.leading,spacing:2){
                                                Text(local(r.label)).font(NP1160UIFont.size(0)).foregroundColor(rowFocus==i ? pearl:ink)
                                                Text(supported(r) ? local(r.hint):t("Not yet connected","Jeszcze niepodłączone","Noch nicht verbunden","Пока не подключено")).font(.system(size:10)).foregroundColor(muted).lineLimit(1)
                                            }.frame(width:470,alignment:.leading)
                                            if r.id==124{Button{detonate()}label:{HStack{Text(value(r));Spacer();Image(systemName:"arrow.clockwise")}.font(NP1160UIFont.size(0)).foregroundColor(ink)}.buttonStyle(.plain)}else if r.id==16 || r.id==14{Button{if r.id==16{musicOpen=true}else{controlsOpen=true}}label:{HStack{Text(value(r));Spacer();Image(systemName:"arrow.right")}.font(NP1160UIFont.size(0)).foregroundColor(ink)}.buttonStyle(.plain)}else if supported(r),r.sliderSteps>0{
                                                Slider(value:Binding(get:{Double(values[r.id] ?? r.defaultIndex)},set:{change(r,Int($0.rounded()))}),in:0...Double(max(1,(counts[r.id] ?? 1)-1)),step:1).tint(pearl)
                                                Text(value(r)).font(NP1160UIFont.size(0)).foregroundColor(ink).frame(width:84,alignment:.trailing)
                                            }else if supported(r){
                                                Menu{
                                                    ForEach(0..<max(0,counts[r.id] ?? 0),id:\.self){n in
                                                        if r.choices.indices.contains(n){Button(local(r.choices[n])){change(r,n)}}
                                                    }
                                                }label:{HStack{Text(value(r));Spacer();Image(systemName:"chevron.down")}.font(NP1160UIFont.size(0)).foregroundColor(ink)}
                                            }else{Text(value(r)).font(NP1160UIFont.size(0)).foregroundColor(muted).frame(maxWidth:.infinity,alignment:.leading)}
                                        }.padding(.horizontal,15).frame(width:875,height:r.sliderSteps>0 ? 46:51)
                                            .background(rowFocus==i ? pearl.opacity(0.18):Color.clear)
                                            .overlay(alignment:.bottom){Rectangle().fill(rule).frame(height:1)}
                                            .id(i).contentShape(Rectangle()).onTapGesture{rowFocus=i}
                                    }
                                }
                            }.defaultScrollAnchor(.top).onChange(of:rowFocus){_ in if rowFocus>=0{proxy.scrollTo(rowFocus,anchor:.center)}}.onChange(of:category){_ in proxy.scrollTo(0,anchor:.top)}
                        }.frame(width:893,height:showPreview ? 244:368).position(x:793.5,y:showPreview ? 331:393)
                        if showPreview{
                            NP1160EffectPreview(gold:goldPreview,values:rawPreview,choices:values,epoch:previewEpoch,explosionEpoch:explosionEpoch,language:lang)
                                .frame(width:732,height:199).position(x:742,y:560)
                        }
                    }
                    Button{reset()}label:{action(t("RESET","RESET","ZURÜCKSETZEN","СБРОС"),134.5)}.buttonStyle(.plain).position(x:107.25,y:605)
                    Button{confirm=true;yes=true}label:{action(t("APPLY","ZATWIERDŹ","ANWENDEN","ПРИМЕНИТЬ"),134.5)}.buttonStyle(.plain).position(x:247.75,y:605)
                    Button{requestBack()}label:{action(t("BACK","WSTECZ","ZURÜCK","НАЗАД"),104)}.buttonStyle(.plain).position(x:92,y:694.5)
                    Text(t("UP / DOWN: ROW    LEFT / RIGHT: VALUE    ESC / B: BACK    LB/RB: CATEGORIES","GÓRA / DÓŁ: WIERSZ    LEWO / PRAWO: WARTOŚĆ    ESC / B: WRÓĆ    LB/RB: KATEGORIE","HOCH / RUNTER: ZEILE    LINKS / RECHTS: WERT    ESC / B: ZURÜCK","ВВЕРХ / ВНИЗ: СТРОКА    ВЛЕВО / ВПРАВО: ЗНАЧЕНИЕ    ESC / B: НАЗАД")).font(.system(size:12)).foregroundColor(muted).position(x:730,y:686)
                    if controlsOpen{NP1160ControlsMenu(core:core,language:lang,changed:{dirty=true},back:{controlsOpen=false;lastA=true;lastB=true},failed:failed)}
                    if musicOpen{NP1160MusicLibraryMenu(core:core,audio:audio,completed:{musicOpen=false;lastA=true;lastB=true},failed:failed)}
                    if confirm{
                        Color.black.opacity(0.75)
                        VStack(spacing:24){
                            Text(t("CONFIRM CHANGES?","ZATWIERDZIĆ ZMIANY?","ÄNDERUNGEN BESTÄTIGEN?","ПОДТВЕРДИТЬ ИЗМЕНЕНИЯ?")).font(NP1160UIFont.size(1)).foregroundColor(ink)
                            HStack{
                                Button{finish(save:false)}label:{action(t("NO / EXIT","NIE / WYJDŹ","NEIN / BEENDEN","НЕТ / ВЫЙТИ"),264).background(!yes ? pearl.opacity(0.18):Color.clear)}
                                Button{finish(save:true)}label:{action(t("YES / SAVE","TAK / ZAPISZ","JA / SPEICHERN","ДА / СОХРАНИТЬ"),264).background(yes ? pearl.opacity(0.18):Color.clear)}
                            }.buttonStyle(.plain)
                        }.frame(width:620,height:190).background(Color(red:11/255,green:20/255,blue:30/255)).position(x:640,y:355)
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{open()}.onDisappear{if !finished{_ = try? core.settings(.cancel);try? applyVolumes()}}.onReceive(tick){_ in pollPad()}
    }
    private func action(_ label:String,_ width:CGFloat)->some View {
        Text(label).font(NP1160UIFont.size(0)).foregroundColor(ink).frame(width:width,height:35).overlay(alignment:.bottom){Rectangle().fill(rule).frame(height:1)}
    }
    private func open(){
        do{
            guard NP1160UIFont.loaded,let schema=Bundle.main.url(forResource:"SettingsSchema1160",withExtension:"json")else{throw NP1160NativeSession.Failure.create}
            categories=try JSONDecoder().decode([NP1160SettingsCategory].self,from:Data(contentsOf:schema))
            guard try core.settings(.begin)==1 else{throw NP1160NativeSession.Failure.command(-1)}
            logo=try NP1160MenuLogo.load()
            previewEpoch=Date();explosionEpoch=previewEpoch
            try refresh()
            #if targetEnvironment(simulator)
            if (ProcessInfo.processInfo.environment["NP1160_TEST_NIGHT_TRACE"]=="1" || ProcessInfo.processInfo.environment["NP1160_TEST_ALL_MUSIC"]=="1"){musicOpen=true}
            #endif
        }catch{failed(String(describing:error))}
    }
    private func refresh()throws{
        lang=Int(try core.settings(.choice,id:195))
        for cat in categories{for r in cat.rows{
            var n=Int(try core.settings(.count,id:Int32(r.id)))
            if r.id==7, MTLCreateSystemDefaultDevice().map({NP1160MSAA2.supported($0)}) != true{n=0}
            counts[r.id]=n
            if n>0{values[r.id]=Int(try core.settings(.choice,id:Int32(r.id)));if (85...89).contains(r.id){rawPercent[r.id]=Int(try core.settings(.raw,id:Int32(r.id)))};if (103...110).contains(r.id)||(115...122).contains(r.id){rawPreview[r.id]=Int(try core.settings(.raw,id:Int32(r.id)))}}
        }}
        try applyVolumes()
    }
    private func applyVolumes()throws{
        let m=Float(try core.settings(.choice,id:8))*0.04,e=Float(try core.settings(.choice,id:9))*0.05
        try audio.core.volumes(music:m,effects:e)
    }
    private func detonate(){do{guard try core.settings(.change,id:124,value:0)==1 else{throw NP1160NativeSession.Failure.command(-1)};explosionEpoch=Date();try refresh()}catch{failed(String(describing:error))}}
    private func change(_ row:NP1160SettingsRow,_ value:Int){
        guard row.id != 16,supported(row),value>=0,value<(counts[row.id] ?? 0),(value != values[row.id] || rawPercent[row.id].map{$0 != value*5} == true) else{return}
        do{guard try core.settings(.change,id:Int32(row.id),value:Int32(value))==1 else{throw NP1160NativeSession.Failure.command(-1)};dirty=true;if row.id==113{explosionEpoch=Date()};try refresh()}catch{failed(String(describing:error))}
    }
    private func reset(){do{guard try core.settings(.reset)==1 else{throw NP1160NativeSession.Failure.command(-1)};dirty=true;explosionEpoch=Date();try refresh()}catch{failed(String(describing:error))}}
    private func requestBack(){if dirty{confirm=true;yes=false}else{finish(save:false)}}
    private func finish(save:Bool){
        do{guard try core.settings(save ? .commit:.cancel)==1 else{throw NP1160NativeSession.Failure.command(-1)};try applyVolumes();finished=true;completed()}catch{failed(String(describing:error))}
    }
    private func pollPad(){
        guard !finished,!musicOpen,!controlsOpen,let pad=GCController.current?.extendedGamepad else{return}
        let d:Int32=pad.dpad.up.isPressed ? 38:pad.dpad.down.isPressed ? 40:pad.dpad.left.isPressed ? 37:pad.dpad.right.isPressed ? 39:0
        let a=pad.buttonA.isPressed,b=pad.buttonB.isPressed,l=pad.leftShoulder.isPressed,r=pad.rightShoulder.isPressed
        defer{lastDpad=d;lastA=a;lastB=b;lastL=l;lastR=r}
        if confirm{
            if d != lastDpad && (d==37 || d==39){yes=d==39}
            if a && !lastA{finish(save:yes)}
            if b && !lastB{confirm=false};return
        }
        if b && !lastB{requestBack();return}
        if !categories.isEmpty && ((l && !lastL)||(r && !lastR)){category=(category+(r ? 1:categories.count-1))%categories.count;rowFocus = -1;return}
        if d != 0 && d != lastDpad{
            if d==38{rowFocus=max(-1,rowFocus-1)}else if d==40{rowFocus=min(max(0,rows.count-1),rowFocus+1)}
            else if rows.indices.contains(rowFocus){let item=rows[rowFocus];if supported(item){let n=counts[item.id] ?? 0;change(item,max(0,min(n-1,(values[item.id] ?? item.defaultIndex)+(d==39 ? 1:-1))))}}
        }
        if a && !lastA&&rows.indices.contains(rowFocus){let item=rows[rowFocus];if item.id==16{musicOpen=true;return};if item.id==14{controlsOpen=true;return};if item.id==124{detonate();return};let n=counts[item.id] ?? 0;if n>0, item.sliderSteps==0{change(item,((values[item.id] ?? 0)+1)%n)}}
    }
}
#endif
