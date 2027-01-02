Shader "LifeMoney/Ciel" {
SubShader {
Tags {"Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox"}
Cull Off ZWrite Off
Pass {
CGPROGRAM
#pragma vertex vert
#pragma fragment frag
#include "UnityCG.cginc"
float4 _Cycle,_Horizon,_SunDir;
struct v2f {float4 pos:SV_POSITION;float3 dir:TEXCOORD0;};
v2f vert(float4 vertex:POSITION){
    v2f o;o.pos=UnityObjectToClipPos(vertex);o.dir=vertex.xyz;return o;
}
float seed(float2 p){return frac(sin(dot(p,float2(31.37,78.71)))*31744.56);}
float noise2d(float2 p){
    float2 g=floor(p),a=frac(p);a=a*a*(3-2*a);
    return lerp(lerp(seed(g),seed(g+float2(1,0)),a.x),lerp(seed(g+float2(0,1)),seed(g+1),a.x),a.y);
}
float4 frag(v2f input):SV_Target{
    float3 d=normalize(input.dir);
    float h=saturate(d.y);
    float3 zenith=lerp(float3(.003,.007,.039),float3(.09,.36,.78),_Cycle.y);
    float3 sky=lerp(_Horizon.rgb,zenith,sqrt(h));
    float light=saturate(dot(d,_SunDir.xyz));
    sky+=float3(1,.79,.51)*_Cycle.y*(.38*pow(light,12)+.72*pow(light,210)+smoothstep(.9994,.9998,light));
    float2 uv=d.xz/(h+.12)*2+float2(.009,.001)*_Cycle.z;
    float field=.55*noise2d(uv)+.28*noise2d(uv*2.15)+.17*noise2d(uv*5);
    float cloud=smoothstep(.48,.73,field+_Cycle.x*.135)*smoothstep(0,.17,h);
    sky=lerp(sky,float3(.96,.97,1)*(.08+.92*_Cycle.y)*(1-.24*_Cycle.x),cloud);
    return float4(sky,1);
}
ENDCG
}
}
}
