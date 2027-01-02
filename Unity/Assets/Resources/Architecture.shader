Shader "LifeMoney/Architecture" {
    Properties {
        _Surface ("Surface",Float)=0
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
        float _Surface;
        float4 _RivageClimate;
        struct Input { float3 pos; float3 face; float4 pane; float3 worldPos; };
        void vert(inout appdata_full v,out Input o) {
            UNITY_INITIALIZE_OUTPUT(Input,o);
            if(_Surface==1){
                float3 p=v.vertex.xyz;
                float shape=sin(p.x*7+p.y*5)*cos(p.z*8-p.y*4);
                float crown=smoothstep(.85,2.4,p.y);
                float clump=sin(4.2*p.x+2.6*p.z)*sin(p.y*4.3-p.z*3.1);
                v.vertex.xyz+=v.normal*((shape*.085+clump*.19)*(.42+.58*crown));
                v.vertex.x+=.027*sin(_Time.y*1.6+p.z+p.y*1.5);
            }
            o.pos=v.vertex.xyz;
            o.face=v.normal;
            o.pane=v.texcoord1;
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
                if(_Mapped>1.5){
                    float sun=saturate(i.face.y*.52+.48);
                    float cluster=sin(i.pos.x*2+i.pos.y)*cos(i.pos.z*3-i.pos.y);
                    o.Albedo*=(.56+.62*sun)*lerp(float3(.78,.93,.91),float3(1.09,1,.77),.5+.5*cluster);
                    o.Smoothness=.16;
                    o.Emission=o.Albedo*float3(.12,.15,.06)*sun*_RivageClimate.y;
                    o.Alpha=1;
                    return;
                }
                float3 orm=mapped(_Packed,p,weights);
                o.Occlusion=orm.r;
                o.Smoothness=1-orm.g;
                float2 bump=(mapped(_NormalMap,p,weights).xy*2-1)*.62;
                o.Normal=normalize(float3(bump,1));
            }
            float wet=_RivageClimate.x;
            float day=_RivageClimate.y;
            float3 p0=i.pos;
            if(_Surface==2){
                float3 detail=tex2D(_MainTex,p0.xz*.067+float2(.33,.68)).rgb;
                float3 second=tex2D(_MainTex,float2(p0.z,-p0.x)*.31+.17).rgb;
                float patchWeight=saturate(detail.g*2.7);
                o.Albedo=lerp(o.Albedo,second,.32*patchWeight);
                o.Albedo*=lerp(float3(.72,.79,.69),float3(1.14,1.06,.92),patchWeight);
                o.Smoothness=min(o.Smoothness,.32)+.08*wet;
            }
            if(_Surface==3){
                float puddle=smoothstep(.26,.64,tex2D(_Packed,p0.xz*.087).g)*wet;
                float streetAxis=abs(frac(p0.x/48+.5)-.5)<.084?p0.x:p0.z;
                float lane=abs(frac(streetAxis/48+.5)-.5)*48;
                float track=1-smoothstep(.16,.47,abs(abs(lane-1.92)-.78));
                float grain=tex2D(_MainTex,p0.zx*.081+.38).g;
                o.Albedo*=(.91+.45*grain)*(1-.105*track)*(1-.32*wet);
                o.Smoothness+=track*.085;
                o.Smoothness=lerp(o.Smoothness,.88,.36*wet+.58*puddle);
            }
            float3 roomLight=0;
            if(_Surface==4){
                o.Metallic=.55;o.Smoothness=.94;o.Albedo*=.60;
                if(dot(i.pane,i.pane)>.0001){
                    float2 uv=i.pane.xy;
                    float seed=i.pane.z;
                    float3 eye=normalize(_WorldSpaceCameraPos-i.worldPos);
                    float2 shift=float2(lerp(eye.x,eye.z,i.pane.w),eye.y);
                    float2 ray=uv-.33*shift;
                    float edge=min(min(uv.x,1-uv.x),min(uv.y,1-uv.y));
                    float wall=step(.49,max(abs(ray.x-.5),abs(ray.y-.5)));
                    float shade=step(1.0-seed*.52,uv.y);
                    float blind=shade*(.53+.25*cos(uv.y*126));
                    float curtain=1-smoothstep(.04,.10+.16*seed,min(uv.x,1-uv.x));
                    float pleat=curtain*(.49+.18*sin(uv.x*103));
                    float reveal=smoothstep(0,.12,edge);
                    float topShadow=.55+.45*smoothstep(.0,.17,1-uv.y);
                    float interior=(.11+.29*wall+blind+pleat)*topShadow;
                    float skyLine=smoothstep(-.08,.14,-eye.y);
                    o.Albedo+=float3(.09,.15,.22)*skyLine*day*reveal;
                    float lit=smoothstep(.49,.54,seed)*(1-day);
                    roomLight=float3(1,.57,.23)*lit*interior*.94;
                    o.Albedo+=float3(.22,.205,.18)*interior;
                    float border=smoothstep(0,.034,edge);
                    roomLight*=border;o.Albedo*=.29+.71*border;
                    o.Smoothness=lerp(.45,.94,border);
                }
            }
            if(_Surface==5){o.Metallic=.64;o.Smoothness=.92;}
            if(_Surface==6){
                float wave=sin(p0.x*6+p0.z*3+_Time.y);
                o.Normal=normalize(float3(.06*wave,.075*cos(p0.z*8-_Time.y),1));
                o.Smoothness=.94;
            }
            if(_Surface==0&&_Mapped>.5){
                float foot=1-smoothstep(.05,.65,i.worldPos.y);
                float weathering=tex2D(_Packed,p0.xz*.19+p0.y*.12).r;
                o.Albedo*=1-(.24+.19*(1-weathering))*foot;
                o.Occlusion*=1-.37*foot;
            }
            o.Emission=roomLight+o.Albedo*_Glow*(_Surface==7?lerp(2.6,.14,day):1);
            o.Alpha=1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
