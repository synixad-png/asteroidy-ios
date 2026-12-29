#if NP1160_NATIVE_CORE
import SwiftUI
import GameController
import MetalKit
import ImageIO
import UniformTypeIdentifiers
import CoreGraphics

/// Capture the actual presented Metal drawable, never rerender a still
/// picture. Only a requested PNG allocates a readback buffer; interactive
/// gameplay keeps framebuffer-only drawables and its original frame pacing.
enum NP1160PhotoCapture{
    enum Failure:Error{case metal,png}
    static func encode(command:MTLCommandBuffer,drawable:MTLTexture,mission:Int32,core:NP1160NativeSession)throws{
        let w=drawable.width,h=drawable.height,stride=(w*4+255) & ~255
        guard let buffer=drawable.device.makeBuffer(length:stride*h,options:.storageModeShared),
              let blit=command.makeBlitCommandEncoder()else{throw Failure.metal}
        blit.copy(from:drawable,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),sourceSize:MTLSize(width:w,height:h,depth:1),to:buffer,destinationOffset:0,destinationBytesPerRow:stride,destinationBytesPerImage:stride*h)
        blit.endEncoding()
        command.addCompletedHandler{[weak core] completed in
            do{
                guard completed.status == .completed else{throw Failure.metal}
                let bytes=Data(bytes:buffer.contents(),count:stride*h)
                guard let provider=CGDataProvider(data:bytes as CFData),
                      let image=CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:stride,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:[.byteOrder32Little,CGBitmapInfo(rawValue:CGImageAlphaInfo.noneSkipFirst.rawValue)],provider:provider,decode:nil,shouldInterpolate:false,intent:.defaultIntent)
                else{throw Failure.png}
                let root=try FileManager.default.url(for:.documentDirectory,in:.userDomainMask,appropriateFor:nil,create:true)
                let file=root.appendingPathComponent("NEBULANCE_M"+String(format:"%02d",Int(mission))+"_"+String(UUID().uuidString.prefix(8))+".png")
                guard let out=CGImageDestinationCreateWithURL(file as CFURL,UTType.png.identifier as CFString,1,nil)else{throw Failure.png}
                CGImageDestinationAddImage(out,image,nil);guard CGImageDestinationFinalize(out)else{throw Failure.png}
                DispatchQueue.main.async{core?.photoSavedURL=file;core?.photoCaptureError=nil}
            }catch{DispatchQueue.main.async{core?.photoCaptureError=String(describing:error)}}
        }
    }
}

struct NP1160PhotoControls:View{
    let core:NP1160NativeSession,close:()->Void,failed:(String)->Void
    @State private var left=CGSize.zero
    @State private var right=CGSize.zero
    @State private var lift:Float=0
    @State private var fast=false
    @State private var edges=0
    @State private var saved:URL?
    @State private var message=""
    @State private var language:Int32=0
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][Int(max(0,min(3,language)))]}
    var body:some View{
        VStack{
            HStack{
                Button(local("PAUSE","PAUZA","PAUSE","ПАУЗА"),action:close)
                Spacer()
                if let saved{ShareLink(item:saved){Text(local("SHARE PNG","UDOSTĘPNIJ PNG","PNG TEILEN","ПОДЕЛИТЬСЯ PNG"))}}
                Button(local("RESET","RESET","RESET","СБРОС")){command(4)}
                Button(local("PNG","PNG","PNG","PNG")){snapshot()}
            }.padding(16)
            if !message.isEmpty{Text(message).font(.caption).padding(5).background(.black.opacity(0.5))}
            Spacer()
            HStack(alignment:.bottom){
                stick($left)
                VStack(spacing:8){
                    hold("+",value:1);hold("−",value:-1)
                    Button(local("FAST","SZYBKO","SCHNELL","БЫСТРО")){fast.toggle()}.opacity(fast ? 1:0.65)
                }
                Spacer()
                stick($right)
            }.padding(16).opacity(0.65)
        }.foregroundStyle(pearl).font(NP1160UIFont.size(1)).buttonStyle(.bordered)
        .onAppear{language=(try? core.language()) ?? 0;edges=padEdges()}
        .onReceive(tick){_ in advance()}
        .onDisappear{left = .zero;right = .zero;lift=0}
    }
    private func stick(_ binding:Binding<CGSize>)->some View{
        ZStack{Circle().stroke(pearl.opacity(0.5),lineWidth:1);Circle().fill(pearl.opacity(0.3)).frame(width:36,height:36).offset(binding.wrappedValue)}
            .frame(width:116,height:116).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged{v in
                binding.wrappedValue=CGSize(width:max(-50,min(50,v.translation.width)),height:max(-50,min(50,v.translation.height)))
            }.onEnded{_ in binding.wrappedValue = .zero})
    }
    private func hold(_ s:String,value:Float)->some View{
        Text(s).frame(width:44,height:36).background(.black.opacity(0.4)).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged{_ in lift=value}.onEnded{_ in lift=0})
    }
    private func padEdges()->Int{
        guard let p=GCController.current?.extendedGamepad else{return 0}
        var n=0;if p.buttonA.isPressed{n|=1};if p.buttonB.isPressed||p.buttonMenu.isPressed{n|=2};if p.buttonY.isPressed{n|=4};return n
    }
    private func command(_ op:Int32){do{_ = try core.photoCommand(op)}catch{failed(String(describing:error))}}
    private func snapshot(){core.photoCapturePending=true;message=local("CAPTURING…","ZAPISYWANIE…","AUFNAHME…","СОХРАНЕНИЕ…")}
    private func advance(){
        guard core.photoActive else{close();return}
        let current=padEdges(),edge=current & ~edges;edges=current
        if edge&2 != 0{close();return}
        if edge&1 != 0{snapshot()}
        if edge&4 != 0{command(4)}
        var strafe=Float(left.width/50),travel=Float(-left.height/50),yaw=Float(right.width/50),pitch=Float(-right.height/50),vertical=lift,quick=fast
        if let p=GCController.current?.extendedGamepad{
            func axis(_ v:Float)->Float{abs(v)<0.18 ? 0:(v<0 ? -1:1)*(abs(v)-0.18)/0.82}
            strafe=axis(p.leftThumbstick.xAxis.value);travel=axis(p.leftThumbstick.yAxis.value)
            yaw=axis(p.rightThumbstick.xAxis.value);pitch=axis(p.rightThumbstick.yAxis.value)
            vertical=(p.leftShoulder.isPressed ? 1:0)-(p.rightShoulder.isPressed ? 1:0);quick=p.buttonX.isPressed
        }
        do{_ = try core.photoCommand(3,now:ProcessInfo.processInfo.systemUptime,strafe:strafe,travel:travel,lift:vertical,yaw:yaw,pitch:pitch,fast:quick)}catch{failed(String(describing:error))}
        if let url=core.photoSavedURL,url != saved{saved=url;message=local("PNG SAVED","ZAPISANO PNG","PNG GESPEICHERT","PNG СОХРАНЁН")}
        if let error=core.photoCaptureError{message=error}
    }
}
#endif
