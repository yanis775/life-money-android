Shader "LifeMoney/Finish" {
Properties{_MainTex("Scene",2D)="white"{}}
SubShader{
Cull Off ZWrite Off ZTest Always
Pass{
CGPROGRAM
#pragma target 3.0
#pragma vertex vert_img
#pragma fragment frag
#include "UnityCG.cginc"
sampler2D _MainTex;
float4 _Weather,_Solar,_MainTex_TexelSize;
UNITY_DECLARE_DEPTH_TEXTURE(_CameraDepthTexture);
float depthAt(float2 p){return LinearEyeDepth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,saturate(p)));}
float crease(float2 uv,float2 r,float z){
    float a=z-depthAt(uv+r),b=z-depthAt(uv-r);
    float local=1-smoothstep(.24,.8,max(abs(a),abs(b)));
    return local*smoothstep(.013,.18,a+b);
}
float hash(float2 p){return frac(sin(dot(p,float2(41.7,117.3)))*43758.54);}
float4 frag(v2f_img i):SV_Target{
    float2 uv=i.uv;
    float2 p=uv-.5;
    float3 col=tex2D(_MainTex,uv).rgb;
    if(_Solar.w>1.5){
        float2 depthUV=uv;
        #if UNITY_UV_STARTS_AT_TOP
            if(_MainTex_TexelSize.y<0)depthUV.y=1-depthUV.y;
        #endif
        float z=depthAt(depthUV);
        float2 r=abs(_MainTex_TexelSize.xy)*clamp(.05*_ScreenParams.y/max(.5,z),2,23);
        float ao=crease(depthUV,r*float2(1,0),z)+crease(depthUV,r*float2(.5,.866),z)+crease(depthUV,r*float2(-.5,.866),z);
        col*=1-.082*ao*(1-smoothstep(12,28,z));
        float2 ray=_Solar.xy-depthUV;
        float falloff=saturate(1-length(ray*float2(1.7,1))*1.65);
        if(falloff>.01&&_Solar.z>0){
            float shafts=0;
            [unroll] for(int j=1;j<=6;j++){
                float2 sampleUV=depthUV+ray*(j*.105);
                shafts+=smoothstep(.88,.996,depthAt(sampleUV)*_ProjectionParams.w);
            }
            col+=float3(1,.82,.59)*.014*shafts*falloff*falloff*_Solar.z;
        }
    }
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
    float luminance=dot(col,float3(.2126,.7152,.0722));
    col=lerp(luminance.xxx,col,1.055);
    col=max(0,(col-.18)*1.045+.18);
    float3 shoulder=max(0,col-.72);
    col=min(col,.72)+shoulder/(1+3.57*shoulder);
    return float4(col*(1-.28*dot(p,p)),1);
}
ENDCG
}
}
}
