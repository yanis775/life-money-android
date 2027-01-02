using UnityEngine;
using System;
using System.Collections.Generic;

public sealed partial class RivageDemo {
    string menu="",notice="";
    int page,carId;
    float expires;
    float Scale=>Screen.height/640f;
    float W=>Screen.width/Scale;
    float X=>(W-940)/2;
    GUIStyle textStyle;
    readonly Color navy=new Color(.025f,.075f,.125f,.95f),slate=new Color(.095f,.18f,.25f,.97f);
    struct Tap {public Rect r;public Action fn;}
    readonly List<Tap> taps=new List<Tap>();
    void Notify(string msg){notice=msg;expires=Time.unscaledTime+4;}
    string Money(float v)=>v.ToString("N0",System.Globalization.CultureInfo.InvariantCulture).Replace(",", " ")+" €";
    void Menu(string title){menu=title;page=0;ResetTouch();taps.Clear();}
    void InputFrame(){
        for(int i=0;i<Input.touchCount;i++){
            Touch t=Input.GetTouch(i);
            bool release=t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled;
            if(t.phase==TouchPhase.Began){
                var pos=new Vector2(t.position.x,Screen.height-t.position.y)/Scale;
                for(int j=taps.Count-1;j>=0;j--)if(taps[j].r.Contains(pos)){
                    var fn=taps[j].fn;taps.Clear();fn();return;
                }
                if(menu!="")continue;
                if(pos.x<W/2&&left<0){left=t.fingerId;a=t.position;}
                else if(pos.x>=W/2&&right<0){right=t.fingerId;b=t.position;}
            }
            if(t.fingerId==left){move=release?Vector2.zero:Vector2.ClampMagnitude((t.position-a)/Radius,1);if(release)left=-1;}
            if(t.fingerId==right){look=release?Vector2.zero:Vector2.ClampMagnitude((t.position-b)/Radius,1);if(release)right=-1;}
        }
        if(Input.touchCount==0)ResetTouch();
        if(Input.GetKeyDown(KeyCode.Escape))Menu(menu==""?"Téléphone":"");
    }
    void Fill(Rect r,Color color){GUI.color=color;GUI.DrawTexture(r,Texture2D.whiteTexture);GUI.color=Color.white;}
    void Label(Rect r,string value,int size=19,Color? ink=null,TextAnchor anchor=TextAnchor.MiddleCenter){
        textStyle.fontSize=size;textStyle.alignment=anchor;textStyle.normal.textColor=ink??Color.white;
        GUI.Label(r,value,textStyle);
    }
    void Btn(Rect r,string value,Action fn,bool accent=false,int size=19){
        Fill(r,accent?mint:slate);Label(r,value,size,accent?navy:Color.white);taps.Add(new Tap{r=r,fn=fn});
    }
    void Row(int row,string title,params (string label,Action fn)[] buttons){
        float y=107+row*68;
        Fill(new Rect(X,y,940,63),new Color(.14f,.22f,.28f,.58f));
        Label(new Rect(X+15,y,910-buttons.Length*160,63),title,18,null,TextAnchor.MiddleLeft);
        for(int b=0;b<buttons.Length;b++)Btn(new Rect(X+940-(buttons.Length-b)*160,y+5,151,53),buttons[b].label,buttons[b].fn,menu=="Réglages"?Selected(row,b):b==0,17);
    }
    bool Selected(int row,int b){
        switch(row){
            case 0:return d.fps==(b==0?30:b==1?45:b==2?60:120);
            case 1:return d.resolution==b;
            case 2:return d.resolution==3;
            case 3:return d.quality==b;
            case 4:return d.blur;
            case 5:return d.shortView==(b==0);
        }
        return false;
    }
    void Ultra120(){
        d.fps=120;d.quality=3;d.shortView=false;d.resolution=1;d.blur=false;
        Quality();Save();Notify("Ultra · 120 i/s visées · résolution adaptative");
    }
    void Pages(int total){
        if(page>0)Btn(new Rect(X,530,155,48),"Précédent",()=>page--);
        Label(new Rect(X+340,530,260,48),$"{page+1} / {total}");
        if(page+1<total)Btn(new Rect(X+785,530,155,48),"Suivant",()=>page++);
    }
    void Phone(){
        Fill(new Rect(0,0,W,640),new Color(.01f,.025f,.05f,.82f));
        Fill(new Rect(X-20,28,980,562),navy);
        Label(new Rect(X,38,480,55),menu,29,mint,TextAnchor.MiddleLeft);
        Label(new Rect(X+420,38,260,55),Money(d.cash),24);
        if(menu!="Téléphone")Btn(new Rect(X+685,40,118,52),"Retour",()=>Menu("Téléphone"));
        Btn(new Rect(X+812,40,128,52),"Fermer",()=>Menu(""));
        switch(menu){
            case "Téléphone":
                Row(0,$"Patrimoine   {Money(Worth())} / 1 000 000 €     •     Réputation {d.reputation}     •     {d.jobs} missions");
                Row(1,Worth()>=1000000?"Objectif atteint !":"Rivage",("Missions",()=>Menu("Missions")),("Carte",()=>Menu("Carte")),("Réseau",()=>Menu("Réseau")));
                Row(2,"Investir",("Bourse",()=>Menu("Bourse")),("Immobilier",()=>Menu("Immobilier")));
                Row(3,"Véhicules",("Concession",()=>Menu("Concession")),("Garage",()=>Menu("Garage")));
                Row(4,"Préférences",("Réglages",()=>Menu("Réglages")),("Sauvegarder",()=>{Save();Notify("Partie enregistrée");}));
                if(Busy)Row(5,"Mission en cours",("Abandonner",()=>{if(site>=0)FinishNight(false);else ClearJob();}));
                else Row(5,d.report==""?"Repos à la maison pour passer au jour suivant":d.report,("GPS maison",()=>Navigate(home)));
                break;
            case "Missions":
                for(int r=0;r<6&&page*6+r<jobs.Length;r++){
                    Job j=jobs[page*6+r];
                    Row(r,j.title+"   •   "+Money(j.pay)+"   "+(j.wait>0?"Occupé":""),($"{Dist(j.start):0} m",()=>Navigate(j.start)));
                }Pages(6);break;
            case "Bourse":
                Row(0,d.news+"   •   Frais de 0,5 % par transaction");
                for(int r=0;r<3;r++){
                    int i=r;
                    Action<int> buy=num=>{if(Pay(d.prices[i]*num*1.005f)){d.shares[i]+=num;Save();}};
                    Row(r+1,$"{COMPANIES[i]}    {d.prices[i]:F2} €    × {d.shares[i]}",("Acheter 1",()=>buy(1)),("Acheter 10",()=>buy(10)),("Vendre tout",()=>{d.cash+=d.shares[i]*d.prices[i]*.995f;d.shares[i]=0;Save();}));
                }Row(4,"Les cours évoluent toutes les 12 secondes de jeu. Les menus suspendent le temps.");break;
            case "Immobilier":
                for(int r=0;r<6;r++){
                    int i=r;string t=IDENTITIES[i]+"   •   Loyer "+Money(Rent(i));
                    Action sell=()=>{d.cash+=Value(i)*.95f;d.homes[i]=d.renovated[i]=false;Save();};
                    if(!d.homes[i])Row(i,t,("Acheter "+Money(Value(i)),()=>{if(Pay(Value(i))){d.homes[i]=true;Save();}}));
                    else if(!d.renovated[i])Row(i,t,("Travaux "+Money(PRICES[i]*.12f),()=>{if(Pay(PRICES[i]*.12f)){d.renovated[i]=true;Save();}}),("Vente "+Money(Value(i)*.95f),sell));
                    else Row(i,t+"   Rénové",("Vente "+Money(Value(i)*.95f),sell));
                }break;
            case "Concession":case "Collection":
                int line=0;
                for(int r=0;r<12;r++){
                    int i=r;if(menu=="Collection"&&!d.owns[i])continue;
                    if(line/6==page){
                        string t=$"{NAMES[i]}    {HORSEPOWER[i]} ch    {TOP_SPEED[i]*3.6f:0} km/h";
                        if(d.owns[i])Row(line%6,t+$"    {d.fuel[i]:0} %",("Gérer",()=>{carId=i;Menu("Voiture");}));
                        else Row(line%6,t,(Money(CAR_PRICES[i]),()=>{if(!Busy)Buy(i);else Notify("Termine la mission");}));
                    }line++;
                }
                if(line==0)Row(0,"Ta collection est vide.",("Concession",()=>Menu("Concession")));
                if(line>6)Pages(2);break;
            case "Garage":
                Row(0,"Stationnement",("Collection",()=>Menu("Collection")),("Concession",()=>Menu("Concession")));
                for(int r=0;r<4;r++){
                    int i=r;string t=GARAGE_NAMES[i]+$"    {GARAGE_CAPACITIES[i]} place(s)";
                    if(d.garages[i])Row(i+1,t,("GPS",()=>Navigate(GARAGE_CENTERS[i])));
                    else Row(i+1,t,(Money(GARAGE_PRICES[i]),()=>{if(Pay(GARAGE_PRICES[i])){d.garages[i]=true;Save();}}));
                }break;
            case "Voiture":{
                int i=carId;float price=Mathf.Round((100-d.fuel[i])*(.65f+.07f*i));
                Row(0,NAMES[i]+$"    Essence {d.fuel[i]:0} %",("GPS",()=>Navigate(d.parking[i])),("Plein "+Money(price),()=>{if(Pay(price)){d.fuel[i]=100;Save();}}));
                if(drive>=0||Busy){Row(1,"Sors du véhicule et termine ta mission pour gérer le stationnement.");break;}
                for(int r=0;r<4;r++){
                    int g=r;if(d.garages[g])Row(1+r,GARAGE_NAMES[g],("Ranger ici",()=>Park(i,Slot(g,i))));
                }
                Row(5,"Revente à 70 % du prix initial",("Vendre "+Money(CAR_PRICES[i]*.7f),()=>Menu("Confirmer")));break;}
            case "Confirmer":
                Row(0,"Vendre "+NAMES[carId]+" ?",("Oui, vendre",()=>{d.owns[carId]=false;foreach(var mesh in cars[carId].GetComponentsInChildren<MeshFilter>())Destroy(mesh.sharedMesh);d.cash+=CAR_PRICES[carId]*.7f;Destroy(cars[carId]);cars[carId]=null;gps=false;zone.SetActive(false);Menu("Collection");Save();}));break;
            case "Réseau":NetworkPage();break;
            case "Réglages":
                Row(0,"Images par seconde",("30",()=>SetRate(30)),("45",()=>SetRate(45)),("60",()=>SetRate(60)),("120",()=>SetRate(120)));
                Row(1,"Hauteur de rendu",("720p",()=>SetRes(0)),("Adaptatif",()=>SetRes(1)),("1440p",()=>SetRes(2)));
                Row(2,"4K maximum, selon le format d’écran",("UHD fixe",()=>SetRes(3)));
                Row(3,"Qualité graphique",("Économie",()=>SetLevel(0)),("Équilibré",()=>SetLevel(1)),("Élevé",()=>SetLevel(2)),("Ultra",()=>SetLevel(3)));
                Row(4,$"{(scene?scene.width:Screen.width)} × {pixels}   •   {d.fps} i/s visées",("Flou "+(d.blur?"oui":"non"),()=>{d.blur=!d.blur;Save();}));
                Row(5,"Vue du décor · "+(d.shortView?"courte":"maximale"),("Courte",()=>SetView(true)),("Maximale",()=>SetView(false)));
                Btn(new Rect(X,522,285,53),"Ultra 120 · adaptatif",Ultra120,d.fps==120&&d.quality==3&&d.resolution==1&&!d.shortView&&!d.blur);
                Label(new Rect(X+300,522,640,53),$"{1/rolling:0} i/s mesurées   •   Écran {Screen.currentResolution.refreshRate} Hz",18);
                break;
            case "Atelier":Assembly();break;
            case "Carte":Map(true);break;
        }
    }
    void SetView(bool limited){d.shortView=limited;ApplyView();Save();}
    void SetRate(int n){d.fps=n;ApplyRate();Save();}
    void SetRes(int n){d.resolution=n;Quality();Save();}
    void SetLevel(int n){d.quality=n;Quality();Save();}
    void NetworkPage(){
        int k=NearDoor();
        if(Busy||drive>=0){Row(0,"Descends de voiture et termine la mission en cours.");return;}
        Row(0,"Butin   "+Money(Loot())+"    •    Ventes restantes "+(6-d.deals)+"/6",("Receleur",()=>Navigate(fence)),("Nox",()=>Navigate(nox)));
        if(k==4){
            if(Loot()>0)Row(1,string.Join("   ",Array.ConvertAll(new[]{0,1,2,3,4,5},i=>d.loot[i]>0?ITEMS[i]+" × "+d.loot[i]:"")),("Tout vendre",()=>{d.cash+=Loot();Array.Clear(d.loot,0,6);Save();}));
            if(d.level<5)Row(2,$"Alarme   {d.level}/5   •   {35+5*d.level} s",("+5 s   "+Money(COST[d.level]),()=>{if(Pay(COST[d.level])){d.level++;Save();}}));
            if(d.tip<0&&d.day>=d.tipDay+2)Row(3,"Adresse rare   •   Jusqu’à 2 900 €",("Demander",Tip));
        }
        if(k==4||k==5){
            if(d.deals<6){
                bool longRoute=Vector3.Distance(doors[k],BUYERS[(d.day-1+d.deals)%3])>=90;
                string details=longRoute?"100 s avec voiture de prêt":"75 s à pied";
                Action startSale=()=>Contract(k);
                Row(4,"Nox   •   "+details,("Vente 320 €",startSale));
            }
        }else if(k>=0){
            if(d.visits[k]==d.day)Row(2,"Adresse déjà visitée aujourd’hui");
            else Row(2,DoorName(k)+$"   •   {35+d.level*5} s   •   2 niveaux",("Cambrioler",()=>Contract(k)));
        }else Row(2,"Approche-toi d’un repère rose ou d’une porte sur la carte.");
        if(d.tip>=0)Row(5,"Adresse rare   "+DoorName(d.tip),("GPS",()=>Navigate(doors[d.tip])));
    }
    void Assembly(){
        Label(new Rect(X,105,940,50),"Touche une pièce puis le contour correspondant pour assembler l’étagère.");
        for(int n=0;n<4;n++){
            int i=n;bool side=i<2;
            var src=side?new Rect(X+70+i*114,170,54,208):new Rect(X+40,405+(i-2)*72,260,49);
            var dest=side?new Rect(X+500+i*320,230,54,220):new Rect(X+554,230+(i-2)*171,266,49);
            Color wood=new Color(.69f,.43f,.23f);
            if(!fixedParts[i]){Fill(src,selected==i?mint:wood);Label(src,(i+1).ToString());taps.Add(new Tap{r=src,fn=()=>selected=i});}
            Fill(dest,fixedParts[i]?wood:slate);Label(dest,(i+1).ToString());
            if(!fixedParts[i])taps.Add(new Tap{r=dest,fn=()=>{
                if(selected<0||selected/2!=i/2){Notify("Choisis une pièce de la bonne forme");return;}
                if(selected!=i){Notify("Choisis le contour correspondant au numéro");return;}fixedParts[i]=true;selected=-1;if(++step==4)Complete();
            }});
        }
    }
}
