import Foundation
/// Source TransitionVisual909: order and variant selection are fixed by the
/// original item family and shape ID. Original source transforms are appended
/// to the actual interpolated native item basis; never interpolate rotations twice.
enum NP1160TransitionObjectPlan {
    enum Failure:Error{case source}
    struct Item{let index:Int;let coin:Bool;let variant:Int;let columns:[SIMD4<Float>]}
    static func variant(style:Int32,shape:Int32)->Int{
        switch style{
        case 0,3:return Int(shape&3)
        case 1:return Int(shape&7)%5
        case 2:return Int(shape&0x7fffffff)%5
        case 4:return Int(shape&0x7fffffff)%5*3  // source transition Rock Size=3 => LOD0
        default:return Int(shape&7)*5
        }
    }
    static let identity:[SIMD4<Float>]=[SIMD4(1,0,0,0),SIMD4(0,1,0,0),SIMD4(0,0,1,0),SIMD4(0,0,0,1)]
    static func mul(_ a:[SIMD4<Float>],_ b:[SIMD4<Float>])->[SIMD4<Float>]{
        b.map{a[0]*$0.x+a[1]*$0.y+a[2]*$0.z+a[3]*$0.w}
    }
    static func y(_ degrees:Float)->[SIMD4<Float>]{
        let r=degrees*Float.pi/180,c=cos(r),s=sin(r)
        return[SIMD4(c,0,-s,0),SIMD4(0,1,0,0),SIMD4(s,0,c,0),SIMD4(0,0,0,1)]
    }
    static func x(_ degrees:Float)->[SIMD4<Float>]{
        let r=degrees*Float.pi/180,c=cos(r),s=sin(r)
        return[SIMD4(1,0,0,0),SIMD4(0,c,s,0),SIMD4(0,-s,c,0),SIMD4(0,0,0,1)]
    }
    static func scale(_ s:Float)->[SIMD4<Float>]{[SIMD4(s,0,0,0),SIMD4(0,s,0,0),SIMD4(0,0,s,0),SIMD4(0,0,0,1)]}
    static func plan(_ f:NP1160TransitionFrame,coinBound:SIMD4<Float>)throws->[Item]{
        guard coinBound.x.isFinite,coinBound.y.isFinite,coinBound.z.isFinite,coinBound.w.isFinite,coinBound.w>0 else{throw Failure.source}
        var coins=[Item](),rocks=[Item]()
        for i in 0..<f.items{
            let at=128+i*24,a=f.rows,coin=a[at+17]>0,size=a[at+22],depth=a[at+23]
            // Source DrawTransitionCoins909/DrawTransitionRocks909 conservative depth gate.
            guard depth >= -size && depth <= 750+size else{continue}
            let angle=a[at+16]
            var model=mul(f.columns(at),y(angle*180/Float.pi))
            if coin{
                model=mul(model,scale(0.65/coinBound.w))
                var tr=identity;tr[3]=SIMD4(-coinBound.x,-coinBound.y,-coinBound.z,1)
                model=mul(model,tr)
                coins.append(Item(index:i,coin:true,variant:0,columns:model))
            }else{
                model=mul(mul(mul(model,x(angle*41)),y(angle*23)),scale(size))
                rocks.append(Item(index:i,coin:false,variant:variant(style:f.style,shape:f.shape(item:i)),columns:model))
            }
        }
        return coins+rocks
    }
}
