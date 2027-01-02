Shader "LifeMoney/Architecture" {
    Properties {
        _Tint ("Teinte",Color)=(1,1,1,1)
        _MainTex ("Couleur",2D)="white"{}
        _NormalMap ("Relief OpenGL",2D)="bump"{}
        _Packed ("Occlusion, rugosité, métal",2D)="white"{}
        _Scale ("Répétition",Float)=1
        _Mapped ("Textures",Float)=0
        _Metal ("Métal",Range(0,1))=0
        _Rough ("Rugosité",Range(0,1))=.7
        _Glow ("Émission",Float)=0
    }
    SubShader {
        Tags { "RenderType"="Opaque" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert addshadow
        #pragma target 3.0
        sampler2D _MainTex, _Packed, _NormalMap;
        float _Scale,_Mapped,_Metal,_Rough,_Glow;
        fixed4 _Tint;
        struct Input { float3 pos; float3 face; };
        void vert(inout appdata_full v,out Input o) {
            UNITY_INITIALIZE_OUTPUT(Input,o);
            o.pos=v.vertex.xyz;
            o.face=v.normal;
            float3 up=abs(v.normal.y)>.9?float3(0,0,1):float3(0,1,0);
            v.tangent=float4(normalize(cross(up,v.normal)),1);
        }
        float3 mapped(sampler2D tex,float3 p,float3 w) {
            return tex2D(tex,p.zy).rgb*w.x+tex2D(tex,p.xz).rgb*w.y+tex2D(tex,p.xy).rgb*w.z;
        }
        void surf(Input i,inout SurfaceOutputStandard o){
            o.Albedo=_Tint.rgb;
            o.Metallic=_Metal;
            o.Smoothness=1-_Rough;
            o.Occlusion=1;
            if(_Mapped>.5){
                float3 weights=pow(abs(i.face),4);
                weights/=max(dot(weights,float3(1,1,1)),.0001);
                float3 p=i.pos*_Scale;
                o.Albedo*=mapped(_MainTex,p,weights);
                float3 orm=mapped(_Packed,p,weights);
                o.Occlusion=orm.r;
                o.Smoothness=1-orm.g;
                float2 bump=(mapped(_NormalMap,p,weights).xy*2-1)*.62;
                o.Normal=normalize(float3(bump,1));
            }
            o.Emission=o.Albedo*_Glow;
            o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
