using UnityEngine;
using UnityEngine.Rendering;

public sealed class RivageDemo : MonoBehaviour {
    CharacterController body;
    Camera view;
    Vector2 move,look,a,b;
    int left=-1,right=-1;
    float yaw,pitch=16;
    float Radius => Mathf.Max(40,Screen.height*.115f);

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot(){
        if(UnityEngine.SceneManagement.SceneManager.GetActiveScene().name=="Rivage")
            new GameObject("Life Money").AddComponent<RivageDemo>();
    }
    void Start(){
        Application.targetFrameRate=60;
        Screen.orientation=ScreenOrientation.LandscapeLeft;
        RenderSettings.ambientMode=AmbientMode.Trilight;
        RenderSettings.ambientSkyColor=new Color(.64f,.72f,.81f);
        RenderSettings.ambientEquatorColor=new Color(.39f,.42f,.44f);
        RenderSettings.ambientGroundColor=new Color(.21f,.19f,.17f);
        RenderSettings.fog=true;
        RenderSettings.fogMode=FogMode.Linear;
        RenderSettings.fogStartDistance=38;
        RenderSettings.fogEndDistance=79;
        RenderSettings.fogColor=new Color(.64f,.77f,.89f);
        var sun=new GameObject("Soleil").AddComponent<Light>();
        sun.type=LightType.Directional;
        sun.intensity=1.2f;
        sun.shadows=LightShadows.Soft;
        sun.transform.rotation=Quaternion.Euler(38,-42,0);
        RenderSettings.sun=sun;
        view=new GameObject("Camera").AddComponent<Camera>();
        view.clearFlags=CameraClearFlags.SolidColor;
        view.backgroundColor=RenderSettings.fogColor;
        view.nearClipPlane=.1f;
        view.farClipPlane=80;
        var city=RivageCity.BuildAsset(new RivageCity.Entry{id="Ville",title="Rivage",count=21614});
        city.transform.position=Vector3.zero;
        var actor=RivagePlayer.Build();
        actor.transform.position=new Vector3(0,.1f,-17);
        body=actor.AddComponent<CharacterController>();
        body.center=Vector3.up*.92f;
        body.height=1.8f;body.radius=.33f;
        body.minMoveDistance=0;
        var ground=new GameObject("Sol").AddComponent<BoxCollider>();
        ground.size=new Vector3(300,.2f,300);
        ground.center=Vector3.down*.02f;
        QualitySettings.shadowDistance=25;
    }
    void OnApplicationFocus(bool focus){
        if(!focus){left=right=-1;move=look=Vector2.zero;}
    }
    void Update(){
        if(!body)return;
        for(int i=0;i<Input.touchCount;i++){
            Touch t=Input.GetTouch(i);
            bool release=t.phase==TouchPhase.Ended || t.phase==TouchPhase.Canceled;
            if(t.phase==TouchPhase.Began){
                if(t.position.x<Screen.width*.5f && left<0){left=t.fingerId;a=t.position;}
                else if(t.position.x>=Screen.width*.5f && right<0){right=t.fingerId;b=t.position;}
            }
            if(t.fingerId==left){
                move=Vector2.ClampMagnitude((t.position-a)/Radius,1);
                if(release){left=-1;move=Vector2.zero;}
            } else if(t.fingerId==right){
                look=Vector2.ClampMagnitude((t.position-b)/Radius,1);
                if(release){right=-1;look=Vector2.zero;}
            }
        }
        float dt=Mathf.Min(Time.deltaTime,.07f);
        yaw+=look.x*145*dt;
        pitch=Mathf.Clamp(pitch-look.y*90*dt,-10,62);
        var dir=Quaternion.Euler(0,yaw,0)*new Vector3(move.x,0,move.y);
        if(dir.sqrMagnitude>.002f)body.transform.rotation=Quaternion.Slerp(body.transform.rotation,Quaternion.LookRotation(dir),1-Mathf.Exp(-13*dt));
        body.Move((dir*5.6f-Vector3.up*3)*dt);
        Vector3 p=body.transform.position;
        if(Mathf.Abs(p.x)>146 || Mathf.Abs(p.z)>146)body.transform.position=new Vector3(Mathf.Clamp(p.x,-146,146),p.y,Mathf.Clamp(p.z,-146,146));
        var target=body.transform.position+Vector3.up*1.35f;
        var rot=Quaternion.Euler(pitch,yaw,0);
        var axis=rot*Vector3.back;
        float len=5.8f;
        if(Physics.Raycast(target,axis,out RaycastHit hit,len))len=Mathf.Max(.45f,hit.distance-.25f);
        view.transform.SetPositionAndRotation(target+axis*len,rot);
    }
    void Pad(Vector2 origin,Vector2 offset,string label){
        float r=Radius;
        origin.y=Screen.height-origin.y;
        GUI.Box(new Rect(origin.x-r,origin.y-r,2*r,2*r),label);
        GUI.Box(new Rect(origin.x+offset.x*r*.72f-r*.23f,origin.y-offset.y*r*.72f-r*.23f,.46f*r,.46f*r),"");
    }
    void OnGUI(){
        GUI.skin.box.fontSize=Mathf.RoundToInt(Screen.height*.026f);
        GUI.Box(new Rect(Screen.width*.26f,Screen.height*.05f,Screen.width*.48f,Screen.height*.06f),body?"LIFE MONEY   •   UNITY   /   RIVAGE":"Chargement de Rivage");
        Pad(left<0?new Vector2(Screen.width*.14f,Screen.height*.22f):a,move,"Marcher");
        Pad(right<0?new Vector2(Screen.width*.86f,Screen.height*.22f):b,look,"Caméra");
    }
}
