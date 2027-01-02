using UnityEngine;
public sealed class RivageDisplay:MonoBehaviour {
    public Material effect;
    void OnRenderImage(RenderTexture source,RenderTexture destination){
        Graphics.Blit(source,destination,effect);
    }
}
