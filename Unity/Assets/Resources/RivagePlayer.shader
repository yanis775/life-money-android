Shader "LifeMoney/Rivage" {
    Properties { _Rig("Skeleton",Float)=0
        _FabricRelief("Relief",2D)="gray"{}
        _Cloth("Tissage",2D)="gray"{}
        _Coat("Vêtement",Color)=(1,1,1,1) }
    SubShader {
        Tags { "RenderType"="Opaque" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert addshadow
        #pragma target 3.0
        float4 _Stride,_Coat; float _Rig; sampler2D _Cloth,_FabricRelief; float4 _RivageClimate;
        float2 swing(float2 p,float y,float a){
            p.x-=y;
            return float2(p.x*cos(a)-p.y*sin(a)+y,p.x*sin(a)+p.y*cos(a));
        }
        struct Input { float4 paint; float2 parts; float2 clothCoord; float3 viewDir; };
        void vert(inout appdata_full v, out Input o) {
            UNITY_INITIALIZE_OUTPUT(Input,o);
            o.clothCoord=v.texcoord2.xy*3;
            if(_Rig<.5){
            float id=floor(v.texcoord.x*4+.5);
            float h=v.vertex.y, t=_Stride.x, w=_Stride.y;
            float s=fmod(id+1,2)*2-1;
            float wave=sin(t)*s;
            if(id>.5 && id<2.5){
                float knee=(.18+.95*max(0,cos(t)*s))*w*(1-smoothstep(.42,.56,h));
                float hip=(-.58*wave-.15)*w*(1-smoothstep(.79,.94,h));
                v.vertex.yz=swing(swing(v.vertex.yz,.51,knee),.91,hip);
                v.normal.yz=swing(v.normal.yz,0,knee+hip);
            }else{
                if(id>2.5){
                    float elbow=lerp(-.18-.68*w,-1.15,_Stride.z)*(1-smoothstep(1.02,1.17,h));
                    float arm=lerp(.49*w*wave+.15*w,-.24,_Stride.z)*(1-smoothstep(1.32,1.44,h));
                    v.vertex.yz=swing(swing(v.vertex.yz,1.1,elbow),1.38,arm);
                    v.normal.yz=swing(v.normal.yz,0,arm+elbow);
                }
                v.vertex.yz=swing(v.vertex.yz,.95,.1*w);
                v.vertex.y+=.005*sin(_Stride.w*2.4)*smoothstep(.9,1.4,h);
            }
            v.vertex.y+=.038*w*(1-cos(t*2));
            }
            o.paint=v.color;
            o.parts=v.texcoord1.xy;
        }
        void surf(Input i, inout SurfaceOutputStandard o) {
            o.Albedo=i.paint.rgb*lerp(float3(1,1,1),_Coat.rgb,i.parts.y);
            float3 weave=tex2D(_Cloth,i.clothCoord).rgb;
            o.Albedo*=lerp(float3(1,1,1),.77+weave*.65,i.parts.y);
            float2 fabric=tex2D(_FabricRelief,i.clothCoord).rg*2-1;
            float2 uv=i.clothCoord/3;
            float fold=sin(uv.y*106+sin(uv.x*21)*2.1);
            float joints=exp(-abs(uv.y-1.08)*11)+exp(-abs(uv.y-.51)*16);
            o.Normal=normalize(float3((.41*fabric+float2(.04,.18)*fold*joints)*i.parts.y,1));
            o.Albedo*=1-.16*joints*(.5+.5*fold)*i.parts.y;
            float rim=1-saturate(dot(normalize(i.viewDir),o.Normal));
            float3 skinLight=float3(.18,.062,.032)*i.parts.x;
            o.Emission=o.Albedo*(skinLight*(.53+rim)+.19*rim*rim*i.parts.y)*(.24+.76*_RivageClimate.y);
            o.Smoothness=0.28+0.19*i.parts.x-0.18*i.parts.y;
            o.Metallic=0;
            o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
