using UnityEngine;

public sealed partial class RivageDemo {
    void Dot(Rect r,Vector3 center,float zoom,Vector3 point,Color color,float radius,bool pick=false){
        Vector3 p=point-center;
        var pos=r.center+new Vector2(p.x,-p.z)*zoom;
        if(!r.Contains(pos))return;
        var box=new Rect(pos.x-radius,pos.y-radius,2*radius,2*radius);
        Fill(new Rect(box.x-1,box.y-1,box.width+2,box.height+2),navy);Fill(box,color);
        if(pick)taps.Add(new Tap{r=new Rect(pos.x-11,pos.y-11,22,22),fn=()=>Navigate(point)});
    }
    void Map(bool big){
        if(Inside)return;
        var rect=big?new Rect(X+25,101,465,465):new Rect(42,35,168,168);
        float span=big?310:94;
        var c=big?Vector3.zero:Pos;
        if(!map)Fill(rect,slate);else GUI.DrawTextureWithTexCoords(rect,map,new Rect(.5f+(c.x-span*.5f)/310,.5f+(c.z-span*.5f)/310,span/310,span/310));
        float zoom=rect.width/span;
        for(int i=0;i<95;i++)Dot(rect,c,zoom,doors[i],i==d.tip?gold:pink,i==4||i==5?6:2,big);
        foreach(var j in jobs)Dot(rect,c,zoom,j.start,j.kind=="moving"||j.kind=="delivery"?gold:mint,4,big);
        foreach(var p in GARAGE_CENTERS)Dot(rect,c,zoom,p,Color.cyan,5,big);
        Dot(rect,c,zoom,estate,Color.cyan,5,big);Dot(rect,c,zoom,home,Color.cyan,5,big);
        foreach(var car in cars)if(car)Dot(rect,c,zoom,car.transform.position,Color.white,4,big);
        if(gps)Dot(rect,c,zoom,c+Vector3.ClampMagnitude(goal-c,span*.46f),gold,7);
        Dot(rect,c,zoom,Pos,Color.white,6);
        float angle=yaw*Mathf.Deg2Rad;
        Dot(rect,c,zoom,Pos+new Vector3(Mathf.Sin(angle),0,Mathf.Cos(angle))*11/zoom,Color.white,2);
        if(!big)taps.Add(new Tap{r=rect,fn=()=>Menu("Carte")});
        else{
            string[] names={"Travaux","Transport / objectif","Logements et contacts","Services et garages","Véhicules"};
            Color[] palette={mint,gold,pink,Color.cyan,Color.white};
            for(int i=0;i<5;i++){
                Fill(new Rect(X+545,150+i*54,18,18),palette[i]);
                Label(new Rect(X+580,137+i*54,340,43),names[i],20,null,TextAnchor.MiddleLeft);
            }
            Label(new Rect(X+510,440,430,90),"Touche un repère pour le suivre.");
        }
    }
    void Pin(Vector3 p,string title,Color shade){
        var pt=view.WorldToViewportPoint(p);
        if(pt.z<.2f||pt.x<0||pt.x>1||pt.y<0||pt.y>1)return;
        var box=new Rect(W*pt.x-85,640*(1-pt.y)-16,170,32);
        Fill(box,navy);Label(box,title,16,shade);
    }
    void Pad(Vector2 origin,Vector2 offset,string label){
        float r=Radius/Scale;origin/=Scale;origin.y=640-origin.y;
        GUI.color=new Color(.025f,.08f,.13f,.64f);
        GUI.DrawTexture(new Rect(origin.x-r,origin.y-r,2*r,2*r),Texture2D.whiteTexture,ScaleMode.StretchToFill,true,0,Color.white,0,r);
        GUI.color=Color.white;
        Label(new Rect(origin.x-85,origin.y-r-35,170,30),label,17);
        GUI.DrawTexture(new Rect(origin.x+offset.x*r*.72f-21,origin.y-offset.y*r*.72f-21,42,42),Texture2D.whiteTexture,ScaleMode.StretchToFill,true,0,mint,0,21);
    }
    void OnGUI(){
        if(Event.current.type!=EventType.Repaint)return;
        if(failure!=""||!ready){
            GUI.color=Color.black;GUI.DrawTexture(new Rect(0,0,Screen.width,Screen.height),Texture2D.whiteTexture);GUI.color=Color.white;
            var style=new GUIStyle(GUI.skin.label){fontSize=Mathf.Max(18,Screen.height/24),wordWrap=true,alignment=TextAnchor.MiddleCenter};
            style.normal.textColor=Color.white;
            GUI.Label(new Rect(Screen.width*.07f,0,Screen.width*.86f,Screen.height),"LIFE MONEY   3.1.2\n"+(failure==""?"Chargement de Rivage…":failure),style);
            return;
        }
        try{DrawHud();}
        catch(System.Exception error){Problem("Interface",error);}
    }
    void DrawHud(){
        if(textStyle==null)textStyle=new GUIStyle(GUI.skin.label){clipping=TextClipping.Clip,wordWrap=true};
        taps.Clear();
        GUI.matrix=Matrix4x4.Scale(new Vector3(Scale,Scale,1));
        if(scene)GUI.DrawTexture(new Rect(0,0,W,640),scene);
        if(menu!="")Phone();
        else{
            if(Inside){
                for(int i=0;i<drawers.Count;i++)if(values[i]>=-1&&Mathf.Abs(Pos.y-drawers[i].y)<.7f)Pin(baseRoom+drawers[i]+Vector3.up*1.3f,"Fouiller",rare?gold:pink);
                if(Pos.y<1)Pin(baseRoom+new Vector3(0,1.3f,-7),"Sortie",mint);
            }else{
                foreach(var j in jobs)if(Dist(j.start)<14&&work==null)Pin(j.start+Vector3.up*2.35f,j.title.Split('·')[0],mint);
                if(gps)Pin(goal+Vector3.up*1.9f,$"Objectif   {Dist(goal):0} m",gold);
                Map(false);
            }
            Fill(new Rect(225,35,380,67),navy);
            Label(new Rect(230,37,370,31),$"{Money(d.cash)}    •    Jour {d.day}    {(int)d.hour:00}:{(int)(d.hour*60)%60:00}",22,mint);
            string info=site>=0?$"{remaining:0} s   "+(Inside?((Pos.y>1.8f?"Étage":"RDC")+$"   {found}/3"):"Nox"):drive>=0?$"{Mathf.Abs(speed)*3.6f:0} km/h   "+(drive==12?"Prêt":$"{d.fuel[drive]:0} %"):work!=null?work.title:"Patrimoine   "+Money(Worth());
            Label(new Rect(230,68,370,31),info,17);
            if(gps)Label(new Rect(612,40,170,45),$"GPS   {Dist(goal):0} m",19,gold);
            Btn(new Rect(W-223,35,185,59),"Téléphone",()=>Menu("Téléphone"));
            Label(new Rect(W-220,94,180,33),$"{1/rolling:0} i/s    {pixels}p",16);
            Btn(new Rect(W-264,305,224,61),Prompt(),ActionKey,true);
            if(!Inside&&drive<0)Btn(new Rect(W-222,231,182,57),"Voiture",ToggleCar);
            Pad(left<0?new Vector2(Screen.width*.14f,Screen.height*.21f):a,move,drive>=0?"Conduire":"Déplacement");
            Pad(right<0?new Vector2(Screen.width*.86f,Screen.height*.21f):b,look,"Caméra");
        }
        if(Time.unscaledTime<expires){
            var box=new Rect(W/2-350,menu==""?126:590,700,44);Fill(box,navy);Label(box,notice,18,gold);
        }
    }
}
