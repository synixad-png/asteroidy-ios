#!/usr/bin/env python3
"""Stage93 test-only: apply proven stage90 generator first; replace duplicate
geometry with shared fallback buffers, use frame arena palettes, shared shader
bodies, actual target dimensions + exact depth readback. No release.
"""
from pathlib import Path
import subprocess,re,sys
def once(s,old,new):
 assert s.count(old)==1,(old[:160],s.count(old))
 return s.replace(old,new,1)
a=Path("ASTEROIDYiOS/CarbonisFXStreamingBuffers568.swift")
assert subprocess.check_output(["git","hash-object",str(a)],text=True).strip()=="db99a1ec9bbfa452f485230d79ee67f34e1acb3b"
# Reuse actual three-slot arena (never overwrite before GPU completion).
s=a.read_text();s=once(s,"tunnelPlasmaHUD\n","tunnelPlasmaHUD,eclipseNodePalette,eclipseMaterialPalette\n");a.write_text(s)
# Stage90 already proved shader output; deduplicate body at source, keeping
# ordinary entry point's tokens identical (including no flat slot in original).
p=Path("ASTEROIDYiOS/NP1160StaticGLB.metal")
s=p.read_text()
v=s.index("vertex StaticVarying np1160StaticVertex")
f=s.index("fragment float4 np1160StaticFragment",v)
b=s.index("\n// Generated test-only shader",f)
vb=s.index(" {\n",v)+3
ve=s.rfind("\n}",vb,f)
fb=s.index(" {\n",f)+3
fe=s.rfind("\n}",fb,b)
vbody=s[vb:ve]
fbody=s[fb:fe]
assert "f.nodeNormal" in vbody and "f.node" in vbody and "StaticVarying o;" in vbody
# macros expand to original expressions for baseline, per-vertex palette for batch.
for old,new in (("f.nodeNormal","NP_STATIC_NODE_NORMAL"),("f.node","NP_STATIC_NODE"),("StaticVarying o;","NP_STATIC_VARYING o;"),("    return o;","    NP_STATIC_SLOT\n    return o;")):
 vbody=vbody.replace(old,new)
vheader='// Original shared GLB vertex body; included in both pipeline entry points.\n'+vbody+'\n'
fheader='// Original shared GLB fragment body; included in both pipeline entry points.\n'+fbody+'\n'
Path("ASTEROIDYiOS/NP1160StaticGLBVertexBody.metalh").write_text(vheader)
Path("ASTEROIDYiOS/NP1160StaticGLBFragmentBody.metalh").write_text(fheader)
def vincl(batch):
 return ('#define NP_STATIC_NODE '+("poses[slot].node" if batch else "f.node")+"\n"+
 '#define NP_STATIC_NODE_NORMAL '+("poses[slot].nodeNormal" if batch else "f.nodeNormal")+"\n"+
 '#define NP_STATIC_VARYING '+("EclipseBatchVarying" if batch else "StaticVarying")+"\n"+
 '#define NP_STATIC_SLOT '+("o.slot=slot;" if batch else "")+"\n"+
 ('    uint slot=uint(slots[id]);\n' if batch else '')+
 '#include "NP1160StaticGLBVertexBody.metalh"\n#undef NP_STATIC_SLOT\n#undef NP_STATIC_VARYING\n#undef NP_STATIC_NODE_NORMAL\n#undef NP_STATIC_NODE')
# Replace from end so coordinates stay valid.
bv=s.index("vertex EclipseBatchVarying np1160EclipseBatchVertex",b)
bf=s.index("fragment float4 np1160EclipseBatchFragment",bv)
bvb=s.index(" {\n",bv)+3;bve=s.rfind("\n}",bvb,bf)
bfb=s.index(" {\n",bf)+3;bfe=s.rfind("\n}",bfb,s.rindex("#endif"))
# Prove stage90 generated bodies match exact original under the replacements.
expected=s[vb:ve].replace("    const device float *v=vertices+id*8;","    const device float *v=vertices+id*8;\n    uint slot=uint(slots[id]);").replace("f.nodeNormal","poses[slot].nodeNormal").replace("f.node","poses[slot].node").replace("StaticVarying","EclipseBatchVarying").replace("return o;","o.slot=slot;\n    return o;")
assert s[bvb:bve]==expected
assert s[bfb:bfe]=='    StaticMaterial m=materials[in.slot];\n'+fbody
s=s[:bfb]+'    StaticMaterial m=materials[in.slot];\n#include "NP1160StaticGLBFragmentBody.metalh"'+s[bfe:]
s=s[:bvb]+vincl(True)+s[bve:]
s=s[:fb]+'#include "NP1160StaticGLBFragmentBody.metalh"'+s[fe:]
s=s[:vb]+vincl(False)+s[ve:]
p.write_text(s)
# Shared storage has one combined vertex buffer & UInt32 index buffer; the
# 737 fallback draws reference exactly the same bytes via index offsets.
p=Path("ASTEROIDYiOS/NP1160StaticGLBMetal.swift")
s=p.read_text()
s=once(s,"        let vertices,indices,morphDeltas:MTLBuffer","        var vertices,indices:MTLBuffer\n        let morphDeltas:MTLBuffer")
s=once(s,"        let indexType:MTLIndexType","        var indexType:MTLIndexType\n        var indexOffset:Int=0")
s=once(s,"pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState) throws {","pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState,enableEclipseSharedBatch:Bool=false) throws {")
# Explicitly only combat main ECLIPSE; no changes to intro/orbit/other models.
s=once(s,"        draws=result\n","""        #if targetEnvironment(simulator)
        if enableEclipseSharedBatch && source == .eclipse{
            do{eclipseBatchTest=try Self.prepareEclipseSharedBatch(device:device,draws:&result)}
            catch{Logger(subsystem:"com.synixad.nebulance",category:"performance").error("NP1160_ECLIPSE_SHARED_SETUP_FAILED \\(String(describing:error),privacy:.public)")}
            // No individual tile buffer references kept after setup returns.
            meshCache.removeAll()
        }
        #endif
        draws=result
""")
assert s.count("indexBuffer:p.indices,indexBufferOffset:0,instanceCount:count)")==2
s=s.replace("indexBuffer:p.indices,indexBufferOffset:0,instanceCount:count)","indexBuffer:p.indices,indexBufferOffset:p.indexOffset,instanceCount:count)")
s=once(s," ? eclipseBatchPalettes():nil"," ? eclipsePalette:nil")
s=once(s,"    private var eclipseBatchAttempted=false\n    private func prepareEclipseBatchTest(device:MTLDevice)throws{\n        guard !eclipseBatchAttempted else{return}\n        eclipseBatchAttempted=true\n        guard source == .eclipse,draws.count==741 else{return}","""    private var eclipsePalette:(EclipseBatchTest,MTLBuffer,MTLBuffer)?
    private var eclipsePaletteMS:Double=0
    private var eclipsePoses=[EclipseBatchPose](),eclipseMaterials=[Material]()
    private static func prepareEclipseSharedBatch(device:MTLDevice,draws:inout [Draw])throws->EclipseBatchTest?{
        guard draws.count==741 else{return nil}""")
s=once(s,"        }) else{return}\n        var vertices=[Float](),indices=[UInt32](),slots=[UInt16]()","""        }) else{return nil}
        // No other draw may retain a tile buffer; meshCache is cleared at init exit.
        let tileVB=Set(tiles.map{ObjectIdentifier($0.primitive.vertices)})
        let tileIB=Set(tiles.map{ObjectIdentifier($0.primitive.indices)})
        let others=draws.enumerated().filter{$0.offset<1 || $0.offset>=738}.map{$0.element}
        guard tileVB.count==737,tileIB.count==737,
              others.allSatisfy({!tileVB.contains(ObjectIdentifier($0.primitive.vertices)) && !tileIB.contains(ObjectIdentifier($0.primitive.indices))}) else{return nil}
        let oldBytes=tiles.reduce(0){$0+$1.primitive.vertices.length+$1.primitive.indices.length}
        var indexStarts=[Int]()
        var vertices=[Float](),indices=[UInt32](),slots=[UInt16]()""")
s=once(s,"            slots.append(contentsOf:repeatElement(UInt16(slot),count:p.vertexCount))","            slots.append(contentsOf:repeatElement(UInt16(slot),count:p.vertexCount))\n            indexStarts.append(indices.count*4)")
s=once(s,"guard vertices.count==195881*8,indices.count==277281,slots.count==195881 else{return}","guard vertices.count==195881*8,indices.count==277281,slots.count==195881,indexStarts.count==737 else{return nil}")
start=s.index("        eclipseBatchTest=EclipseBatchTest(vertices:vb")
end=s.index("\n    func validateEclipseBatch",start)
s=s[:start]+'''        // Fallback draw order/count/material/node/vertex values are unchanged.
        // Global indices are safe: every tile has zero morph targets and the
        // original vertex body uses vertex_id only for position and morph.
        for i in 1..<738{
            let d=draws[i];var p=d.primitive
            p.vertices=vb;p.indices=ib;p.indexType = .uint32;p.indexOffset=indexStarts[i-1]
            draws[i]=Draw(node:d.node,matrix:d.matrix,normal:d.normal,primitive:p)
        }
        let bytes=vb.length+ib.length+sb.length
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_SETUP ms=\\((ProcessInfo.processInfo.systemUptime-start)*1000,privacy:.public) old_bytes=\\(oldBytes,privacy:.public) new_bytes=\\(bytes,privacy:.public) duplicate_bytes=0")
        return EclipseBatchTest(vertices:vb,indices:ib,slots:sb,indexCount:indices.count,pipeline:pipeline)
    }
    func prepareEclipseSharedPalette(arena:CarbonisFXStreamingBuffers568){
        eclipsePalette=nil;eclipsePaletteMS=0
        guard let batch=eclipseBatchTest else{return}
        let start=ProcessInfo.processInfo.systemUptime
        defer{eclipsePaletteMS=(ProcessInfo.processInfo.systemUptime-start)*1000}
        eclipsePoses.removeAll(keepingCapacity:true);eclipseMaterials.removeAll(keepingCapacity:true)
        eclipsePoses.reserveCapacity(737);eclipseMaterials.reserveCapacity(737)
        for d in draws[1..<738]{
            guard let r=resolvedDraw(d),r.2 == .zero,r.3.x==0,r.3.y==0,r.3.z==0 else{return}
            eclipsePoses.append(EclipseBatchPose(node:r.0,nodeNormal:r.1))
            var m=d.primitive.material;m.coatPolish.z*=sourceMaterial.gloss
            eclipseMaterials.append(m)
        }
        guard MemoryLayout<EclipseBatchPose>.stride==128,MemoryLayout<Material>.stride==96 else{return}
        guard let nodes=arena.upload(eclipsePoses,as:.eclipseNodePalette),
              let mats=arena.upload(eclipseMaterials,as:.eclipseMaterialPalette)else{return}
        eclipsePalette=(batch,nodes,mats)
    }
'''+s[end:]
s=once(s,"                            aspect:Float)throws{\n        try prepareEclipseBatchTest(device:device)\n        let width=320,height=max(1,Int(Float(width)/aspect))","""                            width fullWidth:Int,height fullHeight:Int,aspect:Float)throws{
        let full = pair==1
        let width=full ? fullWidth:320,height=full ? fullHeight:max(1,Int(320/aspect))
        let paletteMS=eclipsePaletteMS""")
s=once(s,"pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare","pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .store")
# Add actual exact depth32Float raw bytes using padded row stride. Metal
# validation failure will fail the candidate; not silently accepted.
s=once(s,"        let mission=frame.level\n        command.addCompletedHandler","""        let depthRowBytes=((width*4+255)/256)*256,depthBytes=depthRowBytes*height
        guard let d0=device.makeBuffer(length:depthBytes,options:.storageModeShared),
              let d1=device.makeBuffer(length:depthBytes,options:.storageModeShared),
              let blit=command.makeBlitCommandEncoder()else{throw Failure.metal}
        for (src,dst) in [(da,d0),(db,d1)]{
            blit.copy(from:src,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                sourceSize:MTLSize(width:width,height:height,depth:1),to:dst,destinationOffset:0,
                destinationBytesPerRow:depthRowBytes,destinationBytesPerImage:depthBytes,options:[])
        }
        blit.endEncoding()
        let mission=frame.level
        command.addCompletedHandler""")
s=once(s,"            Logger(subsystem:\"com.synixad.nebulance\",category:\"performance\").notice(\"NP1160_ECLIPSE_BATCH_AB","""            let z0=d0.contents().assumingMemoryBound(to:UInt32.self),z1=d1.contents().assumingMemoryBound(to:UInt32.self)
            var depthChanged=0
            if completed.status == .completed{
                for y in 0..<height{for x in 0..<width{let i=y*depthRowBytes/4+x;if z0[i] != z1[i]{depthChanged+=1}}}
            }else{depthChanged = -1}
            Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_AB""")
s=once(s," pixels=\\(width*height,privacy:.public) painted="," palette_ms=\\(paletteMS,privacy:.public) width=\\(width,privacy:.public) height=\\(height,privacy:.public) full=\\(full ? 1:0,privacy:.public) depth_differences=\\(depthChanged,privacy:.public) pixels=\\(width*height,privacy:.public) painted=")
p.write_text(s)
p=Path("ASTEROIDYiOS/NP1160CombatPass.swift");s=p.read_text()
s=once(s,"                let model=try NP1160StaticGLBMetal(asset:result.get(),source:source,","""                #if targetEnvironment(simulator)
                let sharedBatch=(self.eclipseABEnabled || self.eclipseMainEnabled) && source == .eclipse && family == .planetSurface
                #else
                let sharedBatch=false
                #endif
                let model=try NP1160StaticGLBMetal(asset:result.get(),source:source,""")
s=once(s,"device:self.device,pipeline:pipeline,depth:depth)","device:self.device,pipeline:pipeline,depth:depth,enableEclipseSharedBatch:sharedBatch)")
s=once(s,"    private let eclipseABEnabled=ProcessInfo.processInfo.environment[\"NP1160_TEST_ECLIPSE_BATCH_AB\"]==\"1\"","    private let eclipseABEnabled=ProcessInfo.processInfo.environment[\"NP1160_TEST_ECLIPSE_SHARED_AB\"]==\"1\"\n    private let eclipseMainEnabled=ProcessInfo.processInfo.environment[\"NP1160_TEST_ECLIPSE_SHARED_MAIN\"]==\"1\"")
s=once(s,"                    let morphTrailPercent=","""                    #if targetEnvironment(simulator)
                    if eclipseABEnabled || eclipseMainEnabled,(13...16).contains(frame.level){
                        planet?.prepareEclipseSharedPalette(arena:arena)
                    }
                    #endif
                    let morphTrailPercent=""")
# Existing primary draw stays baseline unless explicitly enabled, other
# routes and production builds never activate this test-only shared path.
s=once(s,"                        let n=planet.encode(encoder,frame:weatherFrame","""                        #if targetEnvironment(simulator)
                        let mainBatch=eclipseMainEnabled && !approach && (13...16).contains(frame.level)
                        #else
                        let mainBatch=false
                        #endif
                        let n=planet.encode(encoder,frame:weatherFrame""")
s=once(s,"relayLight:relayLight,burrowCut:cut,portalCut:portalCut)\n                        if n==0","relayLight:relayLight,burrowCut:cut,portalCut:portalCut,eclipseBatch:mainBatch)\n                        if n==0")
s=once(s,"relayLight:light,burrowCut:cut,portalCut:portalCut,aspect:aspect)","relayLight:light,burrowCut:cut,portalCut:portalCut,width:width,height:height,aspect:aspect)")
s=once(s,"                            eclipseABPairs+=1;eclipseABLast=at",r"""                            eclipseABPairs+=1;eclipseABLast=at
                            Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_MAIN_DRAW mission=\(frame.level,privacy:.public) pair=\(self.eclipseABPairs,privacy:.public) draws=\(n,privacy:.public)")""")
p.write_text(s)
print("STAGE93 generated source-local experiment; actual Xcode/Metal test required")
