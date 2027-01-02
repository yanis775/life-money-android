using UnityEngine;
using System.Collections.Generic;
public sealed class RivageWheels:MonoBehaviour {
    public readonly Dictionary<int,Transform> hubs=new Dictionary<int,Transform>();
    float spin,steer;
    public float radius;
    public Transform Hub(int id,Vector3 center){
        if(hubs.TryGetValue(id,out var h))return h;
        var hub=new GameObject("Moyeu").transform;
        hub.SetParent(transform,false);hub.localPosition=center;hubs.Add(id,hub);
        return hub;
    }
    public void Roll(float metres,float input,float dt){
        spin=(spin+metres/radius*Mathf.Rad2Deg)%360;
        steer=Mathf.MoveTowards(steer,input*23,140*dt);
        foreach(var p in hubs)p.Value.localRotation=Quaternion.AngleAxis(p.Key>=2?steer:0,Vector3.up)*Quaternion.AngleAxis(spin,Vector3.right);
    }
}
