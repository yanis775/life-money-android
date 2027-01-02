Shader "LifeMoney/Rameaux" {
Properties { _MainTex("Rameau",2D)="white"{} }
SubShader {
Tags {"Queue"="AlphaTest" "RenderType"="TransparentCutout"}
Cull Off
CGPROGRAM
#pragma target 3.0
#pragma surface surf Lambert vertex:vert noforwardadd nolightmap
sampler2D _MainTex;
float4 _RivageClimate;
struct Input {float2 uv_MainTex;float sunlit;};
void vert(inout appdata_full v,out Input o){
    UNITY_INITIALIZE_OUTPUT(Input,o);
    float3 p=v.vertex.xyz;
    float wave=sin(p.z+p.y*1.5+_Time.y*1.6);
    v.vertex.x+=.027*wave+v.texcoord.y*(.03+.035*_RivageClimate.x)*sin(p.x+p.z*2+_Time.y*3.4);
    o.sunlit=.75+.27*v.normal.y+.08*wave;
}
void surf(Input i,inout SurfaceOutput o){
    half4 leaf=tex2D(_MainTex,i.uv_MainTex);
    clip(leaf.a-.39);
    o.Albedo=leaf.rgb*i.sunlit;
    o.Emission=o.Albedo*float3(.12,.17,.055)*_RivageClimate.y;
    o.Alpha=1;
}
ENDCG
}
}
