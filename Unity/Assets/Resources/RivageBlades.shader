Shader "LifeMoney/Brins" {
SubShader {
Tags {"RenderType"="Opaque" "Queue"="Geometry+10"}
Cull Off
Pass {
CGPROGRAM
#pragma target 3.0
#pragma vertex vert
#pragma fragment frag
#pragma multi_compile_instancing
#pragma multi_compile_fog
#include "UnityCG.cginc"
float4 _RivageClimate;
struct A {float4 p:POSITION;float4 c:COLOR;UNITY_VERTEX_INPUT_INSTANCE_ID};
struct V {float4 pos:SV_POSITION;float3 color:COLOR;UNITY_FOG_COORDS(0)};
V vert(A v){
    UNITY_SETUP_INSTANCE_ID(v);
    V o;
    float3 w=mul(unity_ObjectToWorld,v.p).xyz;
    float dist=length(w.xz-_WorldSpaceCameraPos.xz);
    float fade=saturate((_RivageClimate.z*6+2-dist)*.35);
    float wind=sin(dot(w.xz,float2(1.91,.73))+_Time.y*2.4);
    w.x+=v.c.a*(.026+.014*_RivageClimate.x)*wind*fade;
    w.y-=v.p.y*(1-fade)+.004;
    o.pos=mul(UNITY_MATRIX_VP,float4(w,1));
    o.color=v.c.rgb*v.c.rgb*(.18+.82*_RivageClimate.y)*(.92+.08*wind);
    UNITY_TRANSFER_FOG(o,o.pos);
    return o;
}
float4 frag(V i):SV_Target{
    float4 col=float4(i.color,1);UNITY_APPLY_FOG(i.fogCoord,col);return col;
}
ENDCG
}
}
}
