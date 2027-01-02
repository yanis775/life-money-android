Shader "LifeMoney/Ciel" {
Properties { _CloudField("Champ de vapeur",2D)="gray"{} }
SubShader {
Tags {"Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox"}
Cull Off ZWrite Off
Pass {
CGPROGRAM
#pragma target 3.0
#pragma vertex vert
#pragma fragment frag
#include "UnityCG.cginc"
float4 _Cycle,_Horizon,_SunDir,_MoonDir,_RivageClimate;
struct v2f {float4 pos:SV_POSITION;float3 dir:TEXCOORD0;};
v2f vert(float4 vertex:POSITION){
    v2f o;o.pos=UnityObjectToClipPos(vertex);o.dir=vertex.xyz;return o;
}
sampler2D _CloudField;
float vapour(float2 uv){
    float2 g=floor(uv),a=frac(uv);
    a=a*a*(3-2*a);
    return tex2D(_CloudField,(g+a+.5)/256).r;
}
float bank(float2 p){
    float2 q=float2(.8*p.x-.6*p.y,.6*p.x+.8*p.y);
    return .52*vapour(p)+.29*vapour(q*2.08)+.19*vapour(p*4.4);
}
float4 frag(v2f input):SV_Target{
    float3 d=normalize(input.dir);
    float h=saturate(d.y);
    float day=_Cycle.y,storm=_Cycle.x*.5,twilight=_Cycle.w*(1-storm);
    float facing=dot(d,_SunDir.xyz);
    float light=saturate(facing);
    float3 amber=float3(1,.44,.17);
    float3 zenith=lerp(float3(.003,.007,.026),float3(.047,.245,.62),day);
    zenith=lerp(zenith,float3(.21,.26,.34)*day,storm*.82);
    float3 sky=lerp(_Horizon.rgb,zenith,1-exp(-3.9*h));
    sky+=amber*twilight*exp(-6*h)*(.18+.82*light);
    sky+=lerp(float3(1,.93,.8),amber,twilight)*day*(1-.82*storm)*
        (.33*pow(light,10)+.67*pow(light,185)+1.4*smoothstep(.99984,.99995,light));
    float2 uv=d.xz/(h+.105)*2.8+float2(.009,.001)*_Cycle.z;
    float2 sunward=_SunDir.xz*.19;
    float field=bank(uv);
    if(_RivageClimate.z>2.5){
        // Integrate three displaced cloud slices with a separate wind shear.
        float2 parallax=d.xz/(h+.105)*.086;
        float2 shear=float2(.002,-.001)*_Cycle.z;
        float middle=bank(uv+parallax+shear);
        float upper=bank(uv+parallax*2+shear*1.6);
        field=.56*field+.28*middle+.16*upper+.09*abs(upper-middle);
    }
    if(day<.42){
        float night=1-smoothstep(.06,.42,day);
        float moon=saturate(dot(d,_MoonDir.xyz));
        float lunar=smoothstep(.99979,.99984,moon)*(.65+.32*vapour(d.xy*193));
        float2 stars=d.xz/(1+h)*330;
        float sparkle=smoothstep(.988,1,vapour(floor(stars)));
        float pointLight=1-smoothstep(.025,.19,length(frac(stars)-.5));
        sky+=float3(.64,.77,1)*night*(lunar+.11*pow(moon,225)+sparkle*pointLight*smoothstep(.05,.4,h));
    }
    float edges=.065*(vapour(uv*9.1)-.5)+.035*(vapour(uv*18.6)-.5);
    float density=field+edges+.21*storm;
    float cloud=smoothstep(.506,.684,density)*smoothstep(.012,.19,h);
    float illumination=saturate(.6+3.4*(field-bank(uv+sunward))-.9*(density-.61));
    float3 shade=lerp(float3(.27,.34,.45),float3(.99,.97,.94),illumination);
    shade=lerp(shade,shade*float3(1.38,.68,.44),twilight);
    shade+=float3(.66,.5,.34)*pow(light,7)*(1-cloud);
    float veil=smoothstep(.48,.81,vapour(uv*float2(2,7)+_Cycle.z*.013));
    sky+=veil*.088*day*h;
    sky=lerp(sky,shade*(.038+.962*day)*(1-.59*storm),cloud);
    return float4(sky,1);
}
ENDCG
}
}
}
