import Foundation
struct NP1160TransitionFrame {
    enum Failure:Error{case malformed}
    let rows:[Float],style:Int32
    let precise:[Double]?,finalSky:[Double]?
    let items,solid,glow,combat:Int
    let itemRange,solidRange,glowRange,combatRange:Range<Int>
    init(_ a:[Float],style:Int32,precise:[Double]?=nil,finalSky:[Double]?=nil)throws{
        guard a.count>=128,a.count<=2_000_000,a.allSatisfy({$0.isFinite}),(0...5).contains(style),
              a[0]==Float(style),a[1]==Float(4*(style+1)),a[2]>=0,a[4]>=0,a[4]<=60.001,
              a[5]>0,a[5]<180,a[9]>=0,a[9]<=2,a[15]>0,a[47]==1,
              [6,7,10,11,12,13,14].allSatisfy({a[$0]==0||a[$0]==1}),
              [112,113,114,115].allSatisfy({a[$0]>=0&&a[$0]<1_000_000&&a[$0].rounded()==a[$0]})
        else{throw Failure.malformed}
        items=Int(a[112]);solid=Int(a[113]);glow=Int(a[114]);combat=Int(a[115])
        guard items<=62,solid%3==0,glow%3==0,combat%3==0 else{throw Failure.malformed}
        let i=128+24*items,s=i+9*solid,g=s+9*glow,c=g+9*combat
        guard c==a.count else{throw Failure.malformed}
        for item in 0..<items{
            let j=128+24*item
            guard a[j+15]==1,a[j+17]==0||a[j+17]==1,
                  (18...19).allSatisfy({a[j+$0]>=0&&a[j+$0]<=65535&&a[j+$0].rounded()==a[j+$0]})
            else{throw Failure.malformed}
        }
        itemRange=128..<i;solidRange=i..<s;glowRange=s..<g;combatRange=g..<c
        if let precise {
            guard precise.count==16,precise.allSatisfy({$0.isFinite}),
                  Float(precise[12])==a[5],Float(precise[13])==a[2],Float(precise[14])==a[3],Float(precise[15])==a[121],
                  (0..<12).allSatisfy({Float(precise[$0])==a[16+$0]}) else{throw Failure.malformed}
        }
        if let finalSky {guard style==5,a[6]==1,finalSky.count==18,finalSky.allSatisfy({$0.isFinite})else{throw Failure.malformed}}
        rows=a;self.style=style;self.precise=precise;self.finalSky=finalSky
    }
    func v3(_ i:Int)->SIMD3<Float>{SIMD3(rows[i],rows[i+1],rows[i+2])}
    func columns(_ i:Int)->[SIMD4<Float>]{(0..<4).map{j in let n=i+4*j;return SIMD4(rows[n],rows[n+1],rows[n+2],rows[n+3])}}
    func shape(item:Int)->Int32{
        precondition(item>=0&&item<items)
        let i=128+item*24
        return Int32(bitPattern:UInt32(rows[i+18])|(UInt32(rows[i+19])<<16))
    }
}
