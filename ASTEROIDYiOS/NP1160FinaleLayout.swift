import Foundation
struct NP1160FinaleLayout{
    let x,y,width,height:Int
    init(width w:Int,height h:Int){
        let s=min(Double(w)/1280,Double(h)/720)
        width=max(1,Int((1280*s).rounded(.toNearestOrEven)));height=max(1,Int((720*s).rounded(.toNearestOrEven)))
        x=(w-width)/2;y=(h-height)/2
    }
    func hit(_ x:Double,_ y:Double)->Int32?{
        let px=Float((x-Double(self.x))*1280/Double(width)),py=Float((y-Double(self.y))*720/Double(height))
        guard py>=647,py<695 else{return nil}
        if px>=270,px<690{return 0}
        if px>=706,px<1010{return 1}
        return nil
    }
    static func atlasLanguage(_ language:Int32)->Int32{language<2 ? 96:language==2 ? 97:98}
}
