#if NP1160_NATIVE_CORE
#include "NP1160TransitionShader.metalh"
struct TransitionLaserV1160{float4 position [[position]];float4 color;float2 detail;};
vertex TransitionLaserV1160 np1160TransitionLaserVertex(uint id [[vertex_id]],device const float* buffer [[buffer(0)]],constant TransitionU1160& uni [[buffer(5)]]){
    const device float* p=buffer+id*9;float3 v=float3(p[0],p[1],p[2])-uni.eye.xyz;float z=dot(v,uni.forward.xyz);float nearP=.09f,farPlane=750.f;
    TransitionLaserV1160 out;out.position=float4(dot(v,uni.right.xyz)*uni.lensViewport.x,dot(v,uni.up.xyz)*uni.lensViewport.y,((farPlane+nearP)/(farPlane-nearP))*z-2.f*farPlane*nearP/(farPlane-nearP),z);
    out.position.z=(out.position.z+out.position.w)*.5f;out.color=float4(p[3],p[4],p[5],p[6]);out.detail=float2(p[7],p[8]);return out;
}
fragment float4 np1160TransitionLaserFragment(TransitionLaserV1160 in [[stage_in]]){
    if(in.color.a<0.f)return float4(in.color.rgb,1.f);
    float d=abs(in.detail.x),a=exp(-d*d*5.5f)*(1.f-smoothstep(.72f,1.f,d));float core=exp(-d*d*190.f);float shell=exp(-d*d*28.f);
    float endGlow=.70f+.30f*pow(abs(in.detail.y*2.f-1.f),8.f);
    float3 rgb=float3(1.f,.017f,.008f)*(a*.26f+shell*.58f)+float3(1.f,.53f,.39f)*core*1.3f;
    return float4(rgb*in.color.a*endGlow,1.f);
}
#endif
