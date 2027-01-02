using System.Collections.Generic;
using UnityEngine;
public sealed class RivageLamps {
    public static readonly List<Vector3> positions=new List<Vector3>();
    readonly Light[] pool=new Light[4];
    readonly List<Vector3> nearby=new List<Vector3>();
    float refresh;
    public void Tick(Vector3 observer,float day,int quality){
        int n=day>.58f||quality==0?0:quality==1?2:4;
        if(n>0&&Time.time>=refresh){
            nearby.Clear();
            foreach(var p in positions)if((p-observer).sqrMagnitude<28*28)nearby.Add(p);
            nearby.Sort((a,b)=>(a-observer).sqrMagnitude.CompareTo((b-observer).sqrMagnitude));
            refresh=Time.time+.45f;
        }
        for(int i=0;i<pool.Length;i++){
            if(i>=n||i>=nearby.Count){if(pool[i])pool[i].enabled=false;continue;}
            if(!pool[i]){
                Light lamp=new GameObject("Lanterne").AddComponent<Light>();
                lamp.type=LightType.Point;lamp.color=new Color(1,.71f,.42f);
                lamp.range=10;lamp.shadows=LightShadows.None;pool[i]=lamp;
            }
            pool[i].transform.position=nearby[i]-Vector3.up*.27f;
            pool[i].intensity=2.8f*(1-Mathf.SmoothStep(0,1,day/.58f));
            pool[i].enabled=true;
        }
    }
}
