#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController

/// Atlas geometry, locked sectors, mission intel and commit are owned by the
/// original NP1160 policy. The native view never changes save progress itself.
struct NP1160AtlasMenu: View {
    let core: NP1160NativeSession
    let audio: NP1160NativeAudioEngine
    let completed: () -> Void
    let back: () -> Void
    let scores: () -> Void
    let failed: (String) -> Void
    var resumeFromScores = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var r = [Float](repeating: 0, count: 216)
    @State private var labels = [String](repeating: "", count: 46)
    @State private var logo: UIImage?
    @State private var textKey = "", lastDpad: Int32 = 0
    @State private var lastAccept = false, lastBack = false, finished = false
    private let tick = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect()
    private let ink = Color(red: 241/255, green: 245/255, blue: 247/255)
    private let muted = Color(red: 169/255, green: 188/255, blue: 203/255)
    private let rule = Color(red: 82/255, green: 104/255, blue: 119/255)
    private let pearl = Color(red: 1, green: 250/255, blue: 242/255)
    private func rect(_ p: Int) -> CGRect {
        CGRect(x: CGFloat(r[p]), y: CGFloat(r[p+1]), width: CGFloat(r[p+2]), height: CGFloat(r[p+3]))
    }
    var body: some View {
        GeometryReader { g in
            let k = min(g.size.width / 1280, g.size.height / 720)
            let intel = r[1] > 0, launch = r[4] > 0, focus = Int(r[3])
            let preview = rect(16)
            ZStack {
                Color.black
                ZStack(alignment: .topLeading) {
                    Color(red: 11/255, green: 20/255, blue: 30/255)
                    if let logo {
                        Image(uiImage: logo).resizable().frame(width: 205, height: 44).position(x: 142.5, y: 31)
                    }
                    Canvas { c, _ in
                        func line(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ color: Color, _ w: CGFloat = 1) {
                            var p = Path(); p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x2, y: y2))
                            c.stroke(p, with: .color(color), lineWidth: w)
                        }
                        func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: Int, _ color: Color, _ anchor: UnitPoint = .topLeading) {
                            c.draw(Text(s).font(NP1160UIFont.size(size)).foregroundColor(color), at: CGPoint(x: x, y: y), anchor: anchor)
                        }
                        line(40,64,1240,64,rule); line(40,64,136,64,pearl,2)
                        text(labels[31],1240,22,0,muted,.topTrailing)
                        text(labels[32],40,92,3,ink)
                        text(labels[33],1240,102,1,muted,.topTrailing)
                        line(40,151,1240,151,rule); line(40,652,1240,652,rule)
                        for i in 0..<31 where !intel || (i >= 25 && i != 30) {
                            let b = rect(26 + 6*i)
                            line(b.minX,b.maxY,b.maxX,b.maxY,rule)
                        }
                        if r[8] > 0 {
                            let b = rect(12), p = Path(roundedRect: b, cornerRadius: min(11,b.height*0.5))
                            c.fill(p, with: .color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
                            c.stroke(p, with: .color(Color(red:244/255,green:240/255,blue:232/255).opacity(191/255)),lineWidth:1)
                        }
                        text(labels[34],40,225,3,ink)
                        text(labels[35],40,286,2,ink)
                        text(labels[36],40,337,1,muted)
                        text(labels[37],40,385,0,ink)
                        if intel { text(labels[38],40,405,0,muted) }
                        if !launch { text(labels[39],preview.midX,preview.midY,1,muted,.center) }
                        if !intel { text(labels[40],40,610,0,muted) }
                        else {
                            text(labels[41],40,501,1,ink); text(labels[42],40,535,0,muted)
                            text(labels[43],40,563,0,muted); text(labels[44],40,603,0,ink)
                        }
                        for i in 0..<31 where !intel || (i >= 25 && i != 30) {
                            let b = rect(26 + 6*i)
                            let locked = i < 25 && labels[i].contains(" -")
                            if i < 25 { text(labels[i],b.minX+7,b.midY,0,focus==i ? pearl : locked ? muted : ink,.leading) }
                            else if i == 28 && !launch { text(labels[i],b.minX+8,b.minY+10,0,muted) }
                            else { text(labels[i],b.minX+15,b.midY,1,focus==i ? pearl : ink,.leading) }
                        }
                        text(labels[45],300,680,0,muted)
                    }.frame(width:1280,height:720)
                    if launch && preview.width > 0 {
                        NP1160AtlasPlanetPreview(mission:Int32(r[2]),failed:failed)
                            .frame(width:preview.width,height:preview.height)
                            .position(x:preview.midX,y:preview.midY)
                            .allowsHitTesting(false)
                    }
                    ForEach(0..<31,id:\.self) { i in
                        if r[25+6*i] > 0 {
                            let b = rect(26+6*i)
                            Button {
                                step(action:4,x:Float(b.midX),y:Float(b.midY))
                            } label: {
                                Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)
                            }.buttonStyle(.plain)
                             .accessibilityLabel(labels[i])
                             .position(x:b.midX,y:b.midY)
                        }
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear {
            do {
                guard NP1160UIFont.loaded else { throw NP1160NativeSession.Failure.create }
                let l=try NP1160NativeAssets.ownedData(.startupLogo)
                guard l.count==476*138*4,let p=CGDataProvider(data:l as CFData),let img=CGImage(width:476,height:138,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:476*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue),provider:p,decode:nil,shouldInterpolate:true,intent:.defaultIntent) else { throw NP1160NativeSession.Failure.create }
                logo=UIImage(cgImage:img)
                step(action:resumeFromScores ? 5:1)
            } catch { failed(String(describing:error)) }
        }.onReceive(tick) { _ in
            guard !finished else { return }
            var key: Int32 = 0
            if let pad=GCController.current?.extendedGamepad {
                let d:Int32=pad.dpad.up.isPressed ? 38:pad.dpad.down.isPressed ? 40:pad.dpad.left.isPressed ? 37:pad.dpad.right.isPressed ? 39:0
                let a=pad.buttonA.isPressed,b=pad.buttonB.isPressed
                if d != 0 && d != lastDpad { key=d }
                if a && !lastAccept { key=13 }; if b && !lastBack { key=27 }
                lastDpad=d;lastAccept=a;lastBack=b
            } else { lastDpad=0;lastAccept=false;lastBack=false }
            step(action:key==0 ? 0:2,key:key)
        }
    }
    private func step(action:Int32,key:Int32=0,x:Float=0,y:Float=0) {
        guard !finished else { return }
        do {
            r=try core.atlasFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,key:key,x:x,y:y,reduced:reduced)
            let current="\(r[1]):\(r[2]):\(r[4]):\(r[7]):\(r[11]):\(r[20]):\(r[21])"
            if current != textKey { labels=try (0..<46).map { try core.atlasText(Int32($0)) };textKey=current }
            if r[10]>0 { try audio.core.control(.menuCue) }
            if r[5]>0 {
                guard try core.commitAtlasMenu() else { throw NP1160NativeSession.Failure.command(-1) }
                finished=true;completed()
            } else if r[6]>0 {
                finished=true;scores()
            } else if r[0]==0 {
                finished=true;back()
            }
        } catch { failed(String(describing:error)) }
    }
}
#endif
