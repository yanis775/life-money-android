using UnityEngine;
using UnityEngine.Rendering;

public sealed partial class RivageDemo {
    readonly RivageLamps street=new RivageLamps();
    ReflectionProbe surroundings;
    float nextProbe;
    int captureId=-1;
    bool noProbe;
    void Lighting(float daylight){
        float dusk=Mathf.Clamp01(1-Mathf.Abs(daylight-.42f)*2.1f)*(1-.36f*d.weather);
        RenderSettings.sun.color=Color.Lerp(new Color(1,.97f,.92f),new Color(1,.62f,.34f),dusk);
        RenderSettings.ambientEquatorColor=Color.Lerp(new Color(.07f,.095f,.16f),new Color(.44f,.47f,.51f),Inside?.7f:daylight);
        RenderSettings.ambientGroundColor=Color.Lerp(new Color(.04f,.04f,.06f),new Color(.26f,.225f,.185f),Inside?.8f:daylight);
        Shader.SetGlobalVector("_RivageClimate",new Vector4(Inside?0:d.weather==2?1:0,daylight,d.quality,dusk));
        street.Tick(Pos,Inside?1:daylight,d.quality);
        if(noProbe)return;
        try{
            bool active=d.quality>=2&&!Inside;
            if(surroundings)surroundings.enabled=active;
            if(!active||menu!=""||Time.time<nextProbe)return;
            if(!surroundings){
                QualitySettings.realtimeReflectionProbes=true;
                surroundings=new GameObject("Reflets du quartier").AddComponent<ReflectionProbe>();
                surroundings.mode=ReflectionProbeMode.Realtime;
                surroundings.refreshMode=ReflectionProbeRefreshMode.ViaScripting;
                surroundings.timeSlicingMode=ReflectionProbeTimeSlicingMode.IndividualFaces;
                surroundings.resolution=d.quality==3?256:128;
                surroundings.size=new Vector3(220,100,220);
                surroundings.nearClipPlane=.5f;surroundings.farClipPlane=58;
                surroundings.shadowDistance=0;surroundings.hdr=false;
                surroundings.cullingMask=~(1<<2);
            }
            if(captureId>=0&&!surroundings.IsFinishedRendering(captureId))return;
            int desired=d.quality==3?256:128;
            if(surroundings.resolution!=desired){
                surroundings.resolution=desired;captureId=-1;
            }
            surroundings.farClipPlane=d.quality==3?102:58;
            if(captureId>=0&&(surroundings.transform.position-Pos).sqrMagnitude<100&&Time.time<nextProbe+5)return;
            surroundings.transform.position=Pos+Vector3.up*2.35f;
            captureId=surroundings.RenderProbe();
            nextProbe=Time.time+2.5f;
        }catch(System.Exception err){
            noProbe=true;if(surroundings)surroundings.enabled=false;
            Debug.LogWarning(err.Message);
        }
    }
}
