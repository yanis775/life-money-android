using UnityEngine;
using UnityEngine.Rendering;

public sealed partial class RivageDemo : MonoBehaviour {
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
    string stage="Initialisation",failure="",degraded="";
    Camera output;
    void Problem(string label,System.Exception error){
        Debug.LogException(error);
        string info=label+" · "+error.GetType().Name+" · "+error.Message;
        if(info.Length>220)info=info.Substring(0,220);
        failure=info;
    }
    void Optional(string label,System.Action load){
        try{load();}
        catch(System.Exception error){
            Debug.LogException(error);
            if(degraded=="")degraded=label+" · "+error.GetType().Name;
        }
    }
    System.Collections.IEnumerator Start(){
        yield return null;
        try{StartWorld();}
        catch(System.Exception e){Problem(stage,e);}
        if(!ready)yield break;
        // The player, controls and normal camera work before optional rendering starts.
        yield return null;
        Optional("Feuillage",RivageCity.DetailLeaves);
        Optional("Ombres au sol",RivageGrove.Bake);
        Optional("Mini-carte",CaptureMap);
        yield return null;
        Optional("Rameaux",()=>RivageGrove.Grow(cityRoot,d.quality));
        yield return null;
        Optional("Articulations",SetupRig);
        Optional("Habitants",Populate);
        Optional("Ciel",PrepareSky);
        Optional("Effets",PrepareFinish);
        Optional("Résolution",Quality);
        if(degraded!="")Notify("Mode de secours · "+degraded);
    }
    void StartWorld(){
        LoadCareer();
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
        view.transform.SetPositionAndRotation(new Vector3(0,3,-22),Quaternion.Euler(pitch,0,0));
        stage="Catalogue";
        foreach(var entry in RivageIndex.Entries()){
            models.Add(entry.id,entry);
            if(entry.id.StartsWith("Logement"))doors[int.Parse(entry.id.Substring("Logement".Length))]=new Vector3(entry.x,.10f,entry.z);
        }
        doors[4]=fence;doors[5]=nox;
        stage="Ville";
        var city=RivageCity.BuildAsset(models["Ville"]);
        city.transform.position=Vector3.zero;cityRoot=city.transform;
        stage="Personnage";
        actor=RivagePlayer.Build();actor.layer=2;
        stage="Déplacements";
        actor.transform.position=new Vector3(0,.1f,-17);
        body=actor.AddComponent<CharacterController>();
        body.center=Vector3.up*.92f;
        body.height=1.8f;body.radius=.33f;
        body.minMoveDistance=0;
        var ground=new GameObject("Sol").AddComponent<BoxCollider>();
        ground.size=new Vector3(300,.2f,300);
        ground.center=Vector3.down*.02f;
        Initialize();
    }
    bool ready;
    Transform cityRoot;
    GameObject actor;
    Renderer avatar;
    readonly GameObject[] cars=new GameObject[13];
    int drive=-1;
    float speed,phase,effort,gravity,arm=5,carYaw;
    Light headlights;
    Texture2D map;
    RenderTexture scene;
    Material finish;
    float rolling=1f/60,adaptTime;
    int pixels;
    readonly Color mint=new Color(.27f,.96f,.71f), gold=new Color(1,.74f,.25f), pink=new Color(1,.38f,.62f);
    GameObject Prop(PrimitiveType shape,Vector3 position,Vector3 size,Color color){
        var go=new GameObject(shape.ToString());
        go.AddComponent<MeshFilter>().sharedMesh=RivageShapes.Get(shape==PrimitiveType.Cylinder);
        go.AddComponent<MeshRenderer>();
        go.transform.position=position;go.transform.localScale=size;
        var mat=new Material(Resources.Load<Shader>("Architecture"));
        mat.SetColor("_Tint",color);mat.SetFloat("_Glow",shape==PrimitiveType.Cylinder?.6f:.05f);
        go.GetComponent<Renderer>().sharedMaterial=mat;
        return go;
    }
    Material sky;
    readonly System.Collections.Generic.List<Transform> residents=new System.Collections.Generic.List<Transform>();
    void Resident(Vector3 p,int id){
        var npc=new GameObject("Habitant");
        npc.AddComponent<MeshFilter>().sharedMesh=actor.GetComponent<MeshFilter>().sharedMesh;
        var renderer=npc.AddComponent<MeshRenderer>();
        var coat=new Material(avatar.sharedMaterial);
        coat.SetFloat("_Rig",0);coat.SetColor("_Coat",Color.HSVToRGB(Mathf.Repeat(id*.381f,1),.54f,.91f));
        renderer.sharedMaterial=coat;
        npc.transform.position=p;
        float height=.92f+id%5*.033f;
        npc.transform.localScale=new Vector3(.91f+(id*3)%7*.034f,height,.9f+(id*5)%9*.035f);
        coat.SetFloat("_Complexion",.68f+.12f*(id%6));
        npc.transform.rotation=Quaternion.Euler(0,245+id%4*11,0);
        residents.Add(npc.transform);
    }
    void Initialize(){
        avatar=actor.GetComponent<Renderer>();
        stage="Garage";
        for(int i=0;i<12;i++)if(d.owns[i]){
            cars[i]=Car(i);cars[i].transform.SetPositionAndRotation(d.parking[i],Quaternion.Euler(0,d.angles[i],0));
        }
        stage="Repères et colis";
        zone=Prop(PrimitiveType.Cylinder,Vector3.zero,new Vector3(4.5f,.014f,4.5f),gold);
        parcel=Prop(PrimitiveType.Cube,Vector3.zero,new Vector3(.56f,.44f,.42f),new Color(.74f,.48f,.23f));
        parcel.transform.SetParent(actor.transform,false);parcel.transform.localPosition=new Vector3(0,1.08f,.42f);
        parcel.SetActive(false);zone.SetActive(false);
        headlights=new GameObject("Phares").AddComponent<Light>();
        headlights.type=LightType.Spot;headlights.spotAngle=72;headlights.range=23;headlights.intensity=4;headlights.enabled=false;
        Application.targetFrameRate=d.fps;
        pixels=Screen.height;
        ready=true;
    }
    void PrepareFinish(){
        var shader=Resources.Load<Shader>("RivageFinish");
        if(!shader||!shader.isSupported)return;
        finish=new Material(shader);
        view.gameObject.AddComponent<RivageDisplay>().effect=finish;
        view.depthTextureMode|=DepthTextureMode.Depth;
    }
    RivageRig rig;
    void SetupRig(){
        var skeleton=new RivageRig(actor.transform);
        var skin=skeleton.Bind(actor.GetComponent<MeshFilter>().sharedMesh,avatar.sharedMaterial);
        skin.enabled=avatar.enabled;avatar.enabled=false;avatar=skin;rig=skeleton;
    }
    void Populate(){
        for(int i=0;i<jobs.Length;i++)Resident(jobs[i].start+new Vector3(1.7f,0,-.7f),i);
        Resident(fence+Vector3.right*.8f,33);Resident(nox+Vector3.right*.8f,34);
        for(int i=0;i<3;i++)Resident(BUYERS[i]+Vector3.right*.8f,35+i);
    }
    void PrepareSky(){
        var shader=Resources.Load<Shader>("RivageSky");
        if(!shader||!shader.isSupported)return;
        sky=new Material(shader);
        var field=new Texture2D(256,256,TextureFormat.RGBA32,true,true);
        var random=new System.Random(606);
        var values=new Color32[256*256];
        for(int i=0;i<values.Length;i++)
            values[i]=new Color32((byte)random.Next(256),(byte)random.Next(256),(byte)random.Next(256),255);
        field.SetPixels32(values);field.Apply(true,true);
        field.wrapMode=TextureWrapMode.Repeat;field.filterMode=FilterMode.Trilinear;
        sky.SetTexture("_CloudField",field);
        RenderSettings.skybox=sky;view.clearFlags=CameraClearFlags.Skybox;
    }
    void CaptureMap(){
        bool fog=RenderSettings.fog;RenderSettings.fog=false;
        var cam=new GameObject("Atlas").AddComponent<Camera>();cam.enabled=false;
        cam.orthographic=true;cam.orthographicSize=155;
        cam.transform.SetPositionAndRotation(Vector3.up*260,Quaternion.Euler(90,0,0));
        cam.clearFlags=CameraClearFlags.SolidColor;cam.backgroundColor=new Color(.1f,.2f,.25f);
        RenderTexture rt=null;
        var old=RenderTexture.active;
        try{
        rt=RenderTexture.GetTemporary(768,768,24);
        cam.targetTexture=rt;cam.Render();RenderTexture.active=rt;
        var atlas=new Texture2D(768,768,TextureFormat.RGBA32,false);
        atlas.ReadPixels(new Rect(0,0,768,768),0,0);atlas.Apply(false,true);atlas.wrapMode=TextureWrapMode.Clamp;map=atlas;
        }finally{
        RenderTexture.active=old;cam.targetTexture=null;if(rt)RenderTexture.ReleaseTemporary(rt);Destroy(cam.gameObject);
        RenderSettings.fog=fog;
        }
    }
    void ApplyView(){
        // 300 m square, diagonal 424.3 m plus camera boom and skyline.
        view.farClipPlane=d.shortView?58+d.quality*22:480;
        RenderSettings.fogEndDistance=view.farClipPlane-2;
        RenderSettings.fogStartDistance=d.shortView?view.farClipPlane*.48f:142;
        QualitySettings.shadowDistance=d.shortView?12+9*d.quality:d.quality==3?90:d.quality==2?68:36;
        QualitySettings.shadowCascades=d.quality==3?4:d.quality==2?2:0;
        QualitySettings.shadowResolution=d.quality==3?ShadowResolution.VeryHigh:d.quality==2?ShadowResolution.High:ShadowResolution.Medium;
    }
    void ApplyRate(){
        Application.targetFrameRate=d.fps;
        QualitySettings.vSyncCount=0;
        adaptTime=0;
    }
    void Quality(){
        ApplyRate();
        RivageGrove.SetQuality(d.quality);
        QualitySettings.anisotropicFiltering=d.quality==3?AnisotropicFiltering.ForceEnable:AnisotropicFiltering.Enable;
        QualitySettings.shadows=d.quality==0?ShadowQuality.Disable:ShadowQuality.All;
        ApplyView();
        ResolutionHeight(d.resolution==0?720:d.resolution==1?(d.quality==3?Mathf.Min(2160,Screen.height):1080):d.resolution==2?1440:2160);
    }
    void ResolutionHeight(int h){
        int w=Mathf.Min(3840,Mathf.RoundToInt((float)Screen.width*h/Screen.height));
        h=Mathf.RoundToInt(w*(float)Screen.height/Screen.width);
        bool hdr=d.quality==3&&finish!=null&&SystemInfo.SupportsRenderTextureFormat(RenderTextureFormat.ARGBHalf);
        if(scene&&w==scene.width&&h==scene.height&&hdr==(scene.format==RenderTextureFormat.ARGBHalf))return;
        var next=new RenderTexture(w,h,24,hdr?RenderTextureFormat.ARGBHalf:RenderTextureFormat.Default);
        if(!next.Create()){
            Destroy(next);
            if(!hdr)return;
            next=new RenderTexture(w,h,24);
            if(!next.Create()){Destroy(next);return;}
            hdr=false;
        }
        view.allowHDR=hdr;
        if(!output){
            output=new GameObject("Écran").AddComponent<Camera>();
            output.cullingMask=0;output.depth=5;output.clearFlags=CameraClearFlags.SolidColor;
            output.backgroundColor=Color.black;
        }
        var previous=scene;
        view.targetTexture=next;scene=next;pixels=h;
        if(previous){previous.Release();Destroy(previous);}
    }
    GameObject Car(int i,bool loan=false){
        var go=RivageCity.BuildAsset(models["Auto"+i.ToString("00")]);
        if(loan)foreach(var part in go.GetComponentsInChildren<Renderer>())
            if(part.sharedMaterial.name=="lacquer")part.material.SetColor("_Tint",new Color(1,.42f,.05f));
        var hit=go.AddComponent<BoxCollider>();hit.center=Vector3.up*.71f;hit.size=new Vector3(1.65f+.03f*i,1.25f,3.35f+.12f*i);
        return go;
    }
    void Warp(Vector3 p){
        body.enabled=false;body.transform.position=p;body.enabled=true;gravity=0;arm=.6f;
    }
    void ExitCar(){
        var car=cars[drive];Vector3 outPos=Pos;
        foreach(var side in new[]{car.transform.right,-car.transform.right,-car.transform.forward,car.transform.forward}){
            float len=Mathf.Abs(Vector3.Dot(side,car.transform.forward))>.5f?3:1.75f;
            if(!Physics.SphereCast(Pos+Vector3.up,.36f,side,out _,len,~(1<<2))){outPos+=side*len;break;}
        }
        if(outPos==Pos&&drive!=12){Notify("Espace insuffisant pour ouvrir la porte");return;}
        car.GetComponent<BoxCollider>().enabled=true;
        drive=-1;speed=0;avatar.enabled=true;body.radius=.33f;Warp(outPos);Save();
    }
    void ToggleCar(){
        if(Inside)return;
        if(drive>=0){if(Mathf.Abs(speed)<2)ExitCar();else Notify("Arrête la voiture");return;}
        int nearest=-1;float best=5.6f;
        for(int i=site==5?12:0;i<13;i++)if(cars[i]&&Dist(cars[i].transform.position)<best){best=Dist(cars[i].transform.position);nearest=i;}
        if(nearest<0){Notify(site==5?"Rejoins le véhicule prêté ou poursuis à pied":"Approche-toi d’une voiture de ta collection");return;}
        drive=nearest;var car=cars[drive];car.GetComponent<BoxCollider>().enabled=false;
        avatar.enabled=false;body.radius=.82f;Warp(car.transform.position);carYaw=yaw=car.transform.eulerAngles.y;
    }
    void Locomotion(float dt){
        yaw+=look.x*145*dt;pitch=Mathf.Clamp(pitch-look.y*90*dt,-14,62);
        Vector3 velocity;
        if(drive>=0){
            int i=drive==12?2:drive;
            float throttle=drive==12||d.fuel[i]>0?move.y:0;
            speed=Mathf.MoveTowards(speed,throttle*TOP_SPEED[i]*(throttle<0?.36f:1),dt*(throttle*speed<0?32:ACCELERATION[i]));
            float turn=move.x*dt*105*Mathf.Clamp(speed/4,-1,1);
            carYaw+=turn;if(right<0)yaw+=turn;
            actor.transform.rotation=Quaternion.Euler(0,carYaw,0);
            velocity=actor.transform.forward*speed;
            if(velocity.sqrMagnitude>.0001f&&Physics.SphereCast(Pos+Vector3.up*.98f,.79f,velocity.normalized,out _,1.06f+velocity.magnitude*dt,~(1<<2)))velocity=Vector3.zero;
            if(velocity==Vector3.zero)speed=0;
        }else{
            velocity=Quaternion.Euler(0,yaw,0)*new Vector3(move.x,0,move.y)*(Inside?4.1f:Carry?3.9f:5.6f);
            if(velocity.sqrMagnitude>.01f)actor.transform.rotation=Quaternion.Slerp(actor.transform.rotation,Quaternion.LookRotation(velocity),1-Mathf.Exp(-14*dt));
        }
        gravity=body.isGrounded?-4:Mathf.Max(-30,gravity-24*dt);
        Vector3 before=Pos;
        body.Move((velocity+Vector3.up*gravity)*dt);
        if(!Inside&&(Mathf.Abs(Pos.x)>146||Mathf.Abs(Pos.z)>146||Pos.y< -1))Warp(Pos.y< -1?P(0,17):new Vector3(Mathf.Clamp(Pos.x,-146,146),Pos.y,Mathf.Clamp(Pos.z,-146,146)));
        float delta=Vector3.ProjectOnPlane(Pos-before,Vector3.up).magnitude;
        headlights.enabled=drive>=0&&(d.hour<6.5f||d.hour>18.8f||d.weather==2);
        if(drive>=0){
            var wheels=cars[drive].GetComponent<RivageWheels>();
            if(wheels)wheels.Roll(delta*Mathf.Sign(speed),move.x,dt);
            cars[drive].transform.SetPositionAndRotation(Pos,actor.transform.rotation);
            headlights.transform.SetPositionAndRotation(Pos+Vector3.up*.8f+actor.transform.forward*1.6f,Quaternion.Euler(6,carYaw,0));
            if(drive<12){
                d.parking[drive]=Pos;d.angles[drive]=carYaw;d.fuel[drive]=Mathf.Max(0,d.fuel[drive]-FUEL_RATE[drive]*delta);
            }
        }
        parcel.SetActive(Carry&&drive<0);
        effort=Mathf.MoveTowards(effort,Mathf.Clamp01(delta/Mathf.Max(.001f,dt)/5.6f),dt*6);
        phase+=delta*Mathf.Lerp(4.7f,2.65f,effort);
        if(rig!=null)rig.Pose(phase,effort,look.x,Carry,dt);
        else avatar.sharedMaterial.SetVector("_Stride",new Vector4(phase,effort,Carry?1:0,Time.time));
        var target=Pos+Vector3.up*(drive>=0?1.65f:1.35f);
        var q=Quaternion.Euler(pitch,yaw,0);var axis=q*Vector3.back;
        float len=Inside?2.45f:drive>=0?7:5.8f;
        if(Physics.SphereCast(target,.14f,axis,out RaycastHit hit,len,~(1<<2)))len=Mathf.Max(.24f,hit.distance-.09f);
        arm=Mathf.Min(len,arm+dt*9);view.transform.SetPositionAndRotation(target+axis*arm,q);
    }
    void OnApplicationFocus(bool focus){if(!focus){ResetTouch();Save();}}
    void ResetTouch(){left=right=-1;move=look=Vector2.zero;}
    void Update(){
        if(!ready||failure!="")return;
        try{Frame();}
        catch(System.Exception e){Problem("Partie",e);}
    }
    bool grassUnavailable;
    void Frame(){
        InputFrame();
        float dt=Mathf.Min(Time.deltaTime,.07f);
        if(menu==""){Economy(dt);Locomotion(dt);Missions(dt);}
        rolling=Mathf.Lerp(rolling,Time.unscaledDeltaTime,.045f);
        if(scene&&d.resolution==1&&menu==""&&(adaptTime+=dt)>3){
            adaptTime=0;
            // Do not reduce resolution just because Android is limiting the panel.
            int hz=Screen.currentResolution.refreshRate;
            int goalRate=hz>0?Mathf.Min(d.fps,hz):d.fps;
            if(rolling*goalRate>1.16f&&pixels>730)ResolutionHeight(Mathf.Max(720,pixels-180));
            else if(rolling*goalRate<1.035f&&pixels<Mathf.Min(2160,Screen.height))ResolutionHeight(Mathf.Min(Mathf.Min(2160,Screen.height),pixels+180));
        }
        float light=Mathf.Clamp01(Mathf.Sin((d.hour-6)*Mathf.PI/12)*1.5f+.08f);
        Lighting(light);
        var anchor=Pos;
        Shader.SetGlobalVector("_RivageAnchor",new Vector4(anchor.x,anchor.z,drive>=0?1.26f:.42f,Inside?0:1));
        if(!Inside&&!grassUnavailable){
            try{RivageMeadow.Draw(view,d.quality,d.shortView);}
            catch(System.Exception e){grassUnavailable=true;Debug.LogWarning(e.Message);}
        }
        float solarArc=Mathf.Sin((d.hour-6)*Mathf.PI/12);
        RenderSettings.sun.transform.rotation=Quaternion.Euler(5+63*Mathf.Max(0,solarArc),d.hour*15,0);
        RenderSettings.sun.intensity=Inside?.06f:light*(1.22f-.29f*d.weather);
        RenderSettings.ambientIntensity=.28f+.72f*light;
        RenderSettings.ambientSkyColor=Color.Lerp(new Color(.12f,.16f,.26f),new Color(.64f,.72f,.81f),Inside?.7f:light);
        view.backgroundColor=RenderSettings.fogColor=Color.Lerp(new Color(.025f,.055f,.13f),Color.Lerp(new Color(.6f,.78f,.96f),Color.gray,d.weather*.35f),light);
        float amber=Mathf.Clamp01(1-Mathf.Abs(light-.42f)*2.1f)*(1-.4f*d.weather);
        view.backgroundColor=RenderSettings.fogColor=Color.Lerp(view.backgroundColor,new Color(.84f,.45f,.29f),amber*.46f);
        foreach(var npc in residents){
            bool visible=!Inside&&(!d.shortView||(npc.position-Pos).sqrMagnitude<1156);
            if(visible!=npc.gameObject.activeSelf)npc.gameObject.SetActive(visible);
        }
        if(sky){
        sky.SetVector("_Cycle",new Vector4(d.weather,light,Time.time,Mathf.Clamp01(1-Mathf.Abs(light-.42f)*2.1f)));
        sky.SetColor("_Horizon",view.backgroundColor);
        sky.SetVector("_MoonDir",Quaternion.Euler(9+51*Mathf.Max(0,-solarArc),d.hour*15+180,0)*Vector3.back);
        sky.SetVector("_SunDir",-RenderSettings.sun.transform.forward);
        }
        if(finish){
            var solar=view.WorldToViewportPoint(view.transform.position-RenderSettings.sun.transform.forward*40);
            finish.SetVector("_Solar",new Vector4(solar.x,solar.y,solar.z>0&&!Inside?light:0,d.quality));
        }
        if(finish)finish.SetVector("_Weather",new Vector4(Inside?0:d.weather,light,d.blur?Mathf.Abs(speed)*.00044f:0,Time.time));
    }
}
