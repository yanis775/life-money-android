using UnityEngine;
using System.Collections.Generic;

public sealed partial class RivageDemo {
    readonly Vector3 home=P(-12,17),estate=P(-12,-13),fence=P(5,29),nox=P(-5,-32),baseRoom=new Vector3(420,0,0);
    readonly Dictionary<string,RivageCity.Entry> models=new Dictionary<string,RivageCity.Entry>();
    readonly List<Vector3> drawers=new List<Vector3>();
    readonly Vector3[] doors=new Vector3[95];
    readonly int[] values=new int[6];
    readonly List<GameObject> grass=new List<GameObject>();
    readonly bool[] fixedParts=new bool[4];
    int site=-1,step,selected=-1,search=-1,found;
    bool rare;
    float remaining,progress;
    GameObject room,zone,parcel;
    Job work;
    Vector3 goal,returnPoint;
    bool gps;
    bool Inside=>site>=0&&site!=5;
    bool Busy=>site>=0||work!=null;
    bool Carry=>work!=null&&(work.kind=="delivery"||work.kind=="moving"&&step%2==0);
    Vector3 Pos=>body.transform.position;
    float Dist(Vector3 p)=>Vector3.Distance(p,Pos);
    int NearDoor(){
        float best=2.5f;int result=-1;
        for(int i=0;i<doors.Length;i++){
            float r=Dist(doors[i]);if(r<best){best=r;result=i;}
        }
        return result;
    }
    int NearJob(){
        float best=3.6f;int result=-1;
        for(int i=0;i<jobs.Length;i++){
            float r=Dist(jobs[i].start);if(r<best){best=r;result=i;}
        }
        return result;
    }
    int NearDrawer(){
        for(int i=0;i<drawers.Count;i++)
            if(values[i]>=-1&&Dist(baseRoom+drawers[i])<1.73f)return i;
        return -1;
    }
    string Prompt(){
        if(drive>=0)return "Descendre";
        if(Inside)return Dist(baseRoom+Vector3.back*6.85f)<1.6f?"Sortir":search>=0?$"Fouille {progress/2.2f:P0}":"Fouiller";
        if(site==5)return "Vendre • 320 €";
        if(work!=null){
            switch(work.kind){
                case "lawn":return $"Tonte {step}/12";
                case "wash":return $"Laver {step}/8";
                case "furniture":return "Assembler";
                case "moving":case "delivery":return Carry?"Déposer":"Prendre";
                default:return $"Ramasser {step}/3";
            }
        }
        int j=NearJob(),k=NearDoor();
        if(j>=0&&(k<0||Dist(jobs[j].start)<=Dist(doors[k])))return $"+{jobs[j].pay} € • Travail";
        if(k>=0)return k==4?"Receleur":k==5?"Nox":"Entrer";
        if(Dist(home)<4)return "Se reposer";
        if(Dist(estate)<4)return "Immobilier";
        foreach(var p in GARAGE_CENTERS)if(Dist(p)<5)return "Garage";
        return "Missions";
    }
    void ActionKey(){
        if(drive>=0){ToggleCar();return;}
        if(Inside){
            if(Dist(baseRoom+Vector3.back*6.85f)<1.6f){FinishNight(true);return;}
            if(search<0){search=NearDrawer();progress=0;if(search<0)Notify("Approche-toi d’un meuble marqué.");}
            return;
        }
        if(site==5){if(Dist(goal)<2.25f)FinishNight(true);else Notify("Rejoins le cercle jaune.");return;}
        if(work!=null){JobAction();return;}
        string t=Prompt();
        if(t.StartsWith("+"))StartJob(jobs[NearJob()]);
        else if(NearDoor()>=0)Menu("Réseau");
        else if(t=="Se reposer"){d.hour=8;Day();}
        else Menu(t);
    }
    void Navigate(Vector3 p){
        if(Busy){Notify("Termine la mission ou abandonne-la dans le téléphone.");return;}
        Target(p);Menu("");
    }
    void Target(Vector3 p){
        goal=p;gps=true;zone.SetActive(true);zone.transform.position=p+Vector3.up*.116f;
        zone.GetComponent<Renderer>().sharedMaterial.SetColor("_Tint",Carry?mint:gold);
    }
    void ClearJob(){
        foreach(var tile in grass){Destroy(tile.GetComponent<Renderer>().sharedMaterial);Destroy(tile);}grass.Clear();
        work=null;step=0;selected=-1;gps=false;zone.SetActive(false);
        System.Array.Clear(fixedParts,0,4);Menu("");
    }
    void StartJob(Job j){
        if(j.wait>0){Notify("Client occupé");return;}
        work=j;step=0;Target(j.start);
        switch(j.kind){
            case "lawn":
                zone.SetActive(false);
                for(int x=0;x<4;x++)for(int z=0;z<3;z++)
                    grass.Add(Prop(PrimitiveType.Cube,P(-23+x*1.35f,25+z*1.35f),new Vector3(1.24f,.16f,1.24f),new Color(.31f,.68f,.19f)));
                Notify("Marche sur les 12 carrés d’herbe.");break;
            case "furniture":Menu("Atelier");break;
            case "wash":Notify("Nettoie la voiture en huit passages.");break;
            case "moving":case "delivery":Target(j.end);Notify("Dépose le carton dans la zone verte.");break;
            default:Collect();break;
        }
    }
    void Collect(){Target(work.start+new Vector3((step-1)*3,0,step==1?-3.3f:-2));}
    void JobAction(){
        if(Dist(goal)>(work.kind=="wash"||work.kind=="furniture"?5:2.25f)){Notify("Rejoins le repère sur la carte.");return;}
        switch(work.kind){
            case "lawn":Notify("Passe sur les carrés verts.");return;
            case "furniture":Menu("Atelier");return;
            case "wash":if(++step<8)return;break;
            case "moving":if(++step<5){Target(Carry?work.end:work.start);return;}break;
            case "harvest":case "recycle":if(++step<3){Collect();return;}break;
        }
        Complete();
    }
    void Complete(){
        float amount=Mathf.Round(work.pay*Mathf.Min(1.5f,1+d.reputation*.006f));
        d.cash+=amount;d.jobs++;d.reputation++;work.wait=25;
        Notify(work.title+"   +"+Money(amount));ClearJob();Save();
    }
    string DoorName(int id)=>models["Logement"+id.ToString("000")].title;
    int Loot(){
        int sum=0;for(int i=0;i<6;i++)sum+=d.loot[i]*VALUE[i];return sum;
    }
    void Tip(){
        var available=new List<int>();
        for(int i=0;i<95;i++)if((i<2||i>5)&&d.visits[i]!=d.day)available.Add(i);
        if(available.Count==0){Notify("Plus d’adresse disponible aujourd’hui");return;}
        d.tip=available[Random.Range(0,available.Count)];d.tipDay=d.day;
        Navigate(doors[d.tip]);Save();
    }
    void Contract(int k){
        if(Busy||drive>=0||NearDoor()!=k)return;
        if(k==4||k==5){
            if(d.deals>=6)return;
            var dest=BUYERS[(d.day-1+d.deals)%3];
            d.deals++;site=5;Target(dest);
            bool far=Vector3.Distance(dest,doors[k])>=90;
            remaining=far?100:75;
            if(far){
                cars[12]=Car(2,true);cars[12].transform.position=k==4?P(2,29):P(-2,-32);
                Notify("Voiture orange prêtée. Descends pour conclure la vente.");
            }else Notify("Rejoins le client à pied.");
        }else{
            if(d.visits[k]==d.day)return;
            drawers.Clear();
            room=RivageCity.BuildAsset(models["Logement"+k.ToString("000")],drawers);
            if(drawers.Count!=6){Destroy(room);Notify("Mobilier incomplet. Visite non décomptée.");return;}
            room.transform.position=baseRoom;
            drawers.Sort((a,b)=>a.y.CompareTo(b.y));
            int low=Random.Range(0,3),high=Random.Range(3,6),n=Random.Range(0,3);
            for(int i=0;i<6;i++)values[i]=(i==low||i>=3&&i!=high)?n++%3:-1;
            returnPoint=Pos;found=0;site=k;d.visits[k]=d.day;
            rare=k==d.tip;if(rare)d.tip=-1;
            remaining=35+5*d.level;gps=false;zone.SetActive(false);
            Warp(baseRoom+new Vector3(0,.15f,-5.75f));yaw=0;pitch=12;
            Notify("Un objet en bas, deux en haut. Ressors par la porte verte.");
        }
        Menu("");Save();
    }
    void FinishNight(bool ok){
        string msg="Contrat perdu";
        if(Inside){
            int sum=0;
            if(ok)for(int i=0;i<6;i++)if(values[i]<=-3){
                int item=-values[i]-3;d.loot[item]++;sum+=VALUE[item];
            }
            if(ok)msg="Butin à revendre   "+Money(sum);
            foreach(var m in room.GetComponentsInChildren<MeshFilter>())Destroy(m.sharedMesh);
            Destroy(room);search=-1;Warp(returnPoint);if(sum>0)Target(fence);
        }else{
            if(drive==12)ExitCar();
            if(cars[12]){foreach(var mesh in cars[12].GetComponentsInChildren<MeshFilter>())Destroy(mesh.sharedMesh);Destroy(cars[12]);cars[12]=null;}
            if(ok){d.cash+=320;msg="Vente   +320 €";}
            gps=false;zone.SetActive(false);
        }
        site=-1;Menu("");Notify(msg);Save();
    }
    void Missions(float dt){
        foreach(var j in jobs)if(j.wait>0)j.wait-=dt;
        if(!Busy&&gps&&Dist(goal)<2){gps=false;zone.SetActive(false);}
        if(work!=null&&work.kind=="lawn"&&drive<0){
            foreach(var tile in grass)if(tile.activeSelf&&Dist(tile.transform.position)<1.05f){
                tile.SetActive(false);step++;
            }
            if(step==12)Complete();
        }
        if(site<0)return;
        remaining-=dt;
        if(remaining<=0||Pos.y< -1){FinishNight(false);return;}
        if(search<0)return;
        if(search!=NearDrawer()){search=-1;Notify("Fouille interrompue");return;}
        progress+=dt;if(progress<2.2f)return;
        int id=values[search];values[search]=-2;
        if(id>=0){if(rare)id+=3;found++;values[search]=-3-id;Notify(ITEMS[id]+"   "+Money(VALUE[id]));}
        else Notify("Meuble vide");
        search=-1;
    }
}
