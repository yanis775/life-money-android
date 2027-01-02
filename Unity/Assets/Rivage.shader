Shader "LifeMoney/Rivage" {
    SubShader {
        Tags { "RenderType"="Opaque" }
        Cull Off
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows vertex:vert
        #pragma target 3.0
        struct Input { float4 paint; float2 parts; };
        void vert(inout appdata_full v, out Input o) {
            UNITY_INITIALIZE_OUTPUT(Input,o);
            o.paint=v.color;
            o.parts=v.texcoord1.xy;
        }
        void surf(Input i, inout SurfaceOutputStandard o) {
            o.Albedo=i.paint.rgb;
            o.Smoothness=0.28+0.19*i.parts.x-0.18*i.parts.y;
            o.Metallic=0;
            o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
