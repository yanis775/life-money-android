Shader "LifeMoney/Finish" {
Properties{_MainTex("Scene",2D)="white"{}}
SubShader{
Cull Off ZWrite Off ZTest Always
Pass{
CGPROGRAM
#pragma vertex vert_img
#pragma fragment frag
#include "UnityCG.cginc"
sampler2D _MainTex;
float4 _Weather;
float hash(float2 p){return frac(sin(dot(p,float2(41.7,117.3)))*43758.54);}
float4 frag(v2f_img i):SV_Target{
    float2 uv=i.uv;
    float2 p=uv-.5;
    float3 col=tex2D(_MainTex,uv).rgb;
    if(_Weather.z>.001){
        float2 delta=p*_Weather.z;
        col=.5*col+.25*(tex2D(_MainTex,uv+delta).rgb+tex2D(_MainTex,uv-delta).rgb);
    }
    if(_Weather.x>1.5){
        float2 grid=float2((uv.x-.08*uv.y)*180,uv.y*8+_Weather.w*14);
        float streak=step(.8,hash(floor(grid)))*saturate(1-abs(frac(grid.x)-.5)*12)*smoothstep(.65,1,frac(grid.y));
        col+=streak*.24;
    }
    float3 glow=0;
    [unroll] for(int k=0;k<4;k++){
        float2 offset=float2((k%2)*2-1,(k/2)*2-1)*float2(.002,.004);
        glow+=max(0,tex2D(_MainTex,uv+offset).rgb-.82);
    }
    col+=.18*glow;
    col*=lerp(float3(.81,.93,1.09),float3(1.05,1.01,.94),_Weather.y);
    return float4(col*(1-.28*dot(p,p)),1);
}
ENDCG
}
}
}
