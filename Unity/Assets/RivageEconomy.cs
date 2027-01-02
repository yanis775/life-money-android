using UnityEngine;
using System;
using Rng = UnityEngine.Random;

public sealed partial class RivageDemo {
    [Serializable] class SaveData {
        public float cash=500, hour=8, market=1;
        public int day=1, reputation, jobs, weather, level, tip=-1, tipDay=-1, deals, quality=1, fps=60, resolution=1;
        public bool blur=true, shortView;
        public int[] loot=new int[6], visits=new int[95], shares=new int[3], slots=new int[12];
        public bool[] owns=new bool[12], garages={true,false,false,false}, homes=new bool[6], renovated=new bool[6];
        public Vector3[] parking=new Vector3[12];
        public float[] angles=new float[12], fuel=new float[12], prices={25,40,60}, trends={.002f,.005f,.001f};
        public string news="Les marchés ouvrent sans tendance nette.", report="";
    }
    SaveData d=new SaveData();
    const string Key="Rivage.Career.1";
    float marketTimer,weatherTimer,saveTimer;
    void LoadCareer(){
        foreach(string key in new[]{Key,Key+".bak"}){
            if(!PlayerPrefs.HasKey(key))continue;
            try{
                var data=JsonUtility.FromJson<SaveData>(PlayerPrefs.GetString(key));
                if(data!=null && data.day>0 && data.visits.Length==95 && data.owns.Length==12){d=data;return;}
            }catch(Exception e){Debug.LogWarning(e.Message);}
        }
        Notify("Tu hérites de 500 €. Trouve un premier travail sur la carte.");
    }
    void Save(){
        if(!ready)return;
        if(PlayerPrefs.HasKey(Key))PlayerPrefs.SetString(Key+".bak",PlayerPrefs.GetString(Key));
        PlayerPrefs.SetString(Key,JsonUtility.ToJson(d));PlayerPrefs.Save();saveTimer=0;
    }
    void OnApplicationPause(bool paused){if(paused)Save();}
    void OnApplicationQuit(){Save();}
    bool Pay(float value){
        if(value<0||value>d.cash){Notify("Solde insuffisant");return false;}
        d.cash-=value;return true;
    }
    float Value(int i)=>Mathf.Round(PRICES[i]*d.market*(d.renovated[i]?1.17f:1));
    float Rent(int i)=>RENTS[i]*(d.renovated[i]?1.25f:1);
    float Worth(){
        float n=d.cash;
        for(int i=0;i<12;i++)if(d.owns[i])n+=CAR_PRICES[i]*.7f;
        for(int i=1;i<4;i++)if(d.garages[i])n+=GARAGE_PRICES[i]*.85f;
        for(int i=0;i<3;i++)n+=d.shares[i]*d.prices[i];
        for(int i=0;i<6;i++)if(d.homes[i])n+=Value(i);
        return n;
    }
    void Day(){
        d.day++;d.deals=0;
        float cost=22,income=0;
        int incidents=0;
        for(int i=0;i<12;i++)if(d.owns[i])cost+=Mathf.Round(6+CAR_PRICES[i]*.0007f);
        for(int i=1;i<4;i++)if(d.garages[i])cost+=6*GARAGE_CAPACITIES[i];
        for(int i=0;i<6;i++)if(d.homes[i]){
            if(Rng.value<(d.renovated[i]?.07f:.17f)){incidents++;cost+=Rent(i)*.55f;}
            else{income+=Rent(i);cost+=Rent(i)*.12f;}
        }
        d.cash=Mathf.Max(0,d.cash+income-cost);
        d.market=Mathf.Clamp(d.market*(1+Rng.Range(-.035f,.04f)),.6f,1.9f);
        int focus=Rng.Range(0,3);bool good=Rng.value>.48f;
        for(int i=0;i<3;i++)d.trends[i]=i!=focus?d.trends[i]*.8f:good?Rng.Range(.007f,.016f):Rng.Range(-.020f,-.009f);
        d.news=COMPANIES[focus]+(good?" en hausse possible":" en difficulté");
        d.report=$"Jour {d.day}   Loyers +{income:0} €   Frais −{cost:0} €   Incidents {incidents}";
        Notify(d.report);Save();
    }
    void Economy(float dt){
        d.hour+=dt*24/210;
        if(d.hour>=24){d.hour-=24;Day();}
        if((marketTimer+=dt)>=12){
            marketTimer=0;
            for(int i=0;i<3;i++){
                float v=i==1?.035f:.017f;
                d.prices[i]=Mathf.Max(2,Mathf.Round(d.prices[i]*(1+d.trends[i]+Rng.Range(-v,v))*100)/100);
            }
        }
        if((weatherTimer+=dt)>=55){weatherTimer=0;d.weather=Rng.Range(0,3);}
        if((saveTimer+=dt)>20)Save();
    }
    int Slot(int garage=-1,int ignore=-1){
        int slot=0;
        for(int g=0;g<4;g++)for(int j=0;j<GARAGE_CAPACITIES[g];j++,slot++){
            if(!d.garages[g]||garage!=-1&&g!=garage)continue;
            bool free=true;
            for(int i=0;i<12;i++)if(i!=ignore&&d.owns[i]&&d.slots[i]==slot)free=false;
            if(free)return slot;
        }
        return -1;
    }
    void Park(int i,int slot){
        if(slot<0){Notify("Aucune place libre");return;}
        d.slots[i]=slot;d.parking[i]=SLOT_POSITIONS[slot];d.angles[i]=0;
        if(!cars[i])cars[i]=Car(i);
        cars[i].transform.SetPositionAndRotation(d.parking[i],Quaternion.identity);
        Save();Navigate(d.parking[i]);
    }
    void Buy(int i){
        int slot=Slot();
        if(slot<0){Notify("Achète un garage pour obtenir des places");return;}
        if(!d.owns[i]&&Pay(CAR_PRICES[i])){d.owns[i]=true;d.fuel[i]=100;Park(i,slot);}
    }
}
