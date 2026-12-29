#if NP1160_NATIVE_CORE
import SwiftUI
import NP1160Core

/// Explicit opt-in renderer verification; not the released game/campaign.
struct NP1160NativeCombatProbe:View {
    @State private var driver:NP1160FrameDriver?
    @State private var status="Preparing native scene"
    @StateObject private var controls=Controls()
    private final class Controls:ObservableObject {
        private let lock=NSLock()
        private var value=NPFrameInput()
        func read()->NPFrameInput{lock.lock();defer{lock.unlock()};return value}
        func move(_ size:CGSize){
            lock.lock();defer{lock.unlock()}
            value.move_x=Float(max(-1,min(1,size.width/65)))
            value.move_y=Float(max(-1,min(1,size.height/65)))
        }
        func fire(_ active:Bool){
            lock.lock();defer{lock.unlock()}
            if active{value.flags |= 1}else{value.flags &= ~1}
        }
        func release(){lock.lock();value=NPFrameInput();lock.unlock()}
    }
    var body:some View {
        ZStack{
            Color.black
            if let driver {
                Sector01CarbonisPreview568(nativeDriver:driver,nativeInput:controls.read,nativeStatus:{status=$0})
                    .ignoresSafeArea()
            }
            VStack{
                Text("DIAGNOSTIC — incomplete visuals; not campaign")
                    .font(.caption).foregroundStyle(.white)
                Text(status).font(.caption2).foregroundStyle(.white)
                Spacer()
                HStack{
                    Text("MOVE").padding(30)
                        .background(.black.opacity(0.65),in:Circle())
                        .gesture(DragGesture(minimumDistance:0).onChanged{controls.move($0.translation)}
                                .onEnded{_ in controls.move(.zero)})
                    Spacer()
                    Text("FIRE").padding(30)
                        .background(.black.opacity(0.65),in:Circle())
                        .gesture(DragGesture(minimumDistance:0).onChanged{_ in controls.fire(true)}
                                .onEnded{_ in controls.fire(false)})
                }.foregroundStyle(.white).padding(24)
            }.padding()
        }.onAppear {
            guard driver==nil else{return}
            do {driver=NP1160FrameDriver(core:try NP1160NativeSession(seed:1160,mission:Int32(ProcessInfo.processInfo.environment["NP1160_NATIVE_MISSION"] ?? "1") ?? 1,difficulty:1))}
            catch{status="Native core error: \(error)"}
        }.onDisappear{controls.release()}
    }
}
#endif
