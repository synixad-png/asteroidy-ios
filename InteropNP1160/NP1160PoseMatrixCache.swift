import simd

/// One resolved transform per source node pose, reused across shadow, world
/// and reflection passes. Invalidation occurs only on a successful pose read.
struct NP1160PoseMatrixCache{
    struct Pair{let matrix,normal:simd_float4x4}
    private var values:[Int:Pair]=[:]
    mutating func clear(){values.removeAll(keepingCapacity:true)}
    mutating func resolve(index:Int,matrix:()->simd_float4x4)->Pair?{
        if let result=values[index]{return result}
        let m=matrix()
        guard abs(simd_determinant(m))>1e-20 else{return nil}
        let result=Pair(matrix:m,normal:simd_transpose(simd_inverse(m)))
        values[index]=result;return result
    }
}
