Shader "LifeMoney/Brins" {
Properties {
    _MainTex("Gazon",2D)="white"{}
    _Range("Transition",Vector)=(12,24,0,0)
}
SubShader {
Tags {"RenderType"="Opaque" "Queue"="Geometry+10"}
Cull Off
CGPROGRAM
#pragma target 3.0
#pragma surface surf Lambert vertex:vert noforwardadd nolightmap
#pragma instancing_options assumeuniformscaling
#include "UnityCG.cginc"
sampler2D _MainTex;
sampler2D _RivageContact;
float _RivageBaked;
float4 _RivageAnchor;
float groundShade(float2 location){
    float2 delta=(location-_RivageAnchor.xy)/max(.1,_RivageAnchor.z);
    float contact=tex2D(_RivageContact,location/300+.5).r*_RivageBaked;
    return (1-contact)*(1-.53*exp(-dot(delta,delta)*1.6)*_RivageAnchor.w);
}
float4 _RivageClimate,_Range;
struct Input {float2 groundUV;float3 shade;};
void vert(inout appdata_full v,out Input o){
    UNITY_INITIALIZE_OUTPUT(Input,o);
    float3 w=mul(unity_ObjectToWorld,v.vertex).xyz;
    float dist=length(w.xz-_WorldSpaceCameraPos.xz);
    float fade=1-smoothstep(_Range.x,_Range.y,dist);
    float wind=sin(dot(w.xz,float2(1.91,.73))+_Time.y*2.4);
    w.x+=v.color.a*(.019+.012*_RivageClimate.x)*wind*fade;
    w.y-=v.vertex.y*(1-fade)+.004;
    v.vertex=mul(unity_WorldToObject,float4(w,1));
    v.normal=float3(0,1,0);
    o.groundUV=w.xz*.49;
    o.shade=lerp(float3(1,1,1),v.color.rgb*1.28,fade);
}
void surf(Input i,inout SurfaceOutput o){
    o.Albedo=tex2D(_MainTex,i.groundUV).rgb*i.shade*groundShade(i.groundUV/.49);
    o.Alpha=1;
}
ENDCG
}
}
