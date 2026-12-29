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
    // Source SolarScene.RenderTo1057 layout, generated from actual mission packet.
    static func arrivalRows(_ a:[Float],width:Int,height:Int)->[Float]{
        precondition(a.count==1920 && width>0 && height>0)
        var r=[Float](repeating:0,count:416);let t=a[1],focal=a[5],track=Array(a[12..<42])
        r[1]=t;r[4]=t;r[5]=t;r[6]=focal;r[9]=1;r[10]=1;r[14]=1
        func smooth(_ lo:Float,_ hi:Float,_ x:Float)->Float{let q=max(0,min(1,(x-lo)/(hi-lo)));return q*q*(3-2*q)}
        if t>3 && t<18.5{r[15]=0.82*smooth(3,7,t)*(1-smooth(13,18.5,t))}
        let w=max(width,Int(ceil(Double(height)*1920/900))),h=max(height,Int(ceil(Double(width)*900/1920)))
        r[16]=Float((width-w)/2);r[17]=Float((height-h)/2);r[18]=Float(w);r[19]=Float(h)
        for k in 0..<6{r[24+k]=a[80+k]};r[30]=15;r[31]=15
        for k in 0..<30{r[32+k]=track[k]}
        for j in 0..<3{r[141+j]=track[j];for i in 0..<3{r[132+j*3+i]=track[3+i*3+j]}}
        // Source static world transform: view converted back to positive forward,
        // caldera's authored axes exchange +Y/+Z with centre offset -94.5.
        for i in 0..<3{
            let sign:Float=i==2 ? -1:1
            r[156+i]=a[48+i]*sign;r[159+i]=a[56+i]*sign;r[162+i] = -a[52+i]*sign
            r[165+i]=a[60+i]*sign-94.5*r[159+i]
        }
        let c=Array(r[132..<141]),sun:SIMD3<Float>=SIMD3(-0.262,1,-0.183)
        func v(_ i:Int)->Float{c[i]*sun.x+c[i+3]*sun.y+c[i+6]*sun.z}
        let z=max(0.05,v(2));r[396]=focal*v(0)/z;r[397]=focal*v(1)/z;r[398]=track[29]
        return r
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
        func motor(_ p:[Float])->[Float]{
            var result=[Float](repeating:0,count:3)
            for i in 0..<3{
                let x:Float=r[180+i]*p[0],y:Float=r[183+i]*p[1],z:Float=r[186+i]*p[2]
                result[i]=x+y+z+r[189+i]
            }
            return result
        }
        set("e1",motor(a));set("e2",motor(b))
    }
}
