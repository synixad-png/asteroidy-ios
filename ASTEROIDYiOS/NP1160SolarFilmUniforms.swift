import Foundation
/// std140 byte layout obtained from the validated SPIR-V, not guessed Swift
/// MemoryLayout. Matrix columns and scalar/vec3 array strides match source.
struct NP1160SolarFilmUniforms {
    typealias Stage=NP1160SolarFilmShaderLayout.Stage
    var floats:[String:[Float]] = [:]
    var integers:[String:Int32] = [:]
    mutating func set(_ key:String,_ value:Float){floats[key]=[value]}
    mutating func set(_ key:String,_ values:[Float]){floats[key]=values}
    mutating func setInt(_ key:String,_ value:Int32){integers[key]=value}
    func pack(_ stage:Stage)->[UInt8]{
        var bytes=[UInt8](repeating:0,count:stage.size)
        func write(_ value:UInt32,_ at:Int){
            precondition(at>=0 && at+4<=bytes.count)
            for i in 0..<4{bytes[at+i]=UInt8(truncatingIfNeeded:value>>UInt32(8*i))}
        }
        for (name,field) in stage.fields{
            if field.kind=="int" {write(UInt32(bitPattern:integers[name] ?? 0),field.offset);continue}
            guard let v=floats[name]else{continue}
            let components=field.kind=="mat3" ? 9:field.kind=="vec4" ? 4:field.kind=="vec3" ? 3:field.kind=="vec2" ? 2:1
            if field.kind=="mat3"{
                precondition(v.count==9 && field.stride==16)
                for i in 0..<9{write(v[i].bitPattern,field.offset+(i/3)*16+(i%3)*4)}
            }else if field.stride>0{
                precondition(v.count%components==0)
                for i in v.indices{write(v[i].bitPattern,field.offset+(i/components)*field.stride+(i%components)*4)}
            }else{
                precondition(v.count==components)
                for i in v.indices{write(v[i].bitPattern,field.offset+i*4)}
            }
        }
        return bytes
    }
    static func original(_ r:[Float],offscreen:Bool,height:Int)->Self{
        precondition(r.count==416)
        var u=Self()
        u.set("npOrientation1160",[offscreen ? 1:0,Float(height),0,0]);u.set("npViewport1160",[1,1,0,0])
        u.set("time",r[1]);u.set("focal",r[6]);u.set("boost",r[57]);u.set("power",r[58])
        u.set("cam",Array(r[132..<141]));u.set("eye",Array(r[141..<144]))
        u.set("portalStrength1065",r[7]);u.set("portalFront1065",r[8])
        u.set("portalRootA1065",[-0.442994,-1.588713,-0.167480])
        u.set("portalRootB1065",[0.445785,-1.589431,-0.183003])
        u.set("portalModel1065",Array(r[180..<189]));u.set("portalOrigin1065",Array(r[189..<192]))
        u.set("A",Array(r[24..<27]));u.set("B",Array(r[27..<30]));u.set("sun",Array(r[30..<32]))
        u.set("engine",r[60]);u.set("fade",r[14]);u.set("flash",r[59]);u.set("blur",r[15])
        let n=Int(r[13]);precondition((0...12).contains(n));u.setInt("escortCount1088",Int32(n))
        var jets=[Float](),powers=[Float]();for j in 0..<n{let b=324+j*4;jets += r[b..<b+3];powers.append(r[b+3])}
        u.set("escortJet1088",jets);u.set("escortPower1088",powers)
        u.set("surge",r[65]);u.set("vel",r[64]);u.set("velocity",r[66]);u.set("center",Array(r[62..<64]))
        u.set("f",r[6]);u.set("t",r[1]);u.set("lum",r[398]);u.set("white",r[3]);u.set("opacity",r[2])
        return u
    }
    mutating func viewport(_ rect:SIMD4<Float>,width:Int,height:Int){
        let w=Float(width),h=Float(height)
        set("npViewport1160",[rect.z/w,rect.w/h,(2*rect.x+rect.z)/w-1,(2*rect.y+rect.w)/h-1])
    }
    mutating func model(_ r:[Float],base:Int){
        set("R",Array(r[base..<base+9]));set("loc",Array(r[base+9..<base+12]))
    }
    mutating func flagship(_ r:[Float]){
        model(r,base:180);setInt("ship",1)
        let a:[Float]=[-0.442994,-1.588713,-0.167480],b:[Float]=[0.445785,-1.589431,-0.183003]
        func motor(_ p:[Float])->[Float]{(0..<3).map{i in r[180+i]*p[0]+r[183+i]*p[1]+r[186+i]*p[2]+r[189+i]}}
        set("e1",motor(a));set("e2",motor(b))
    }
}
