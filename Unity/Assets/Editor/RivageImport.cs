using UnityEditor;
class RivageImport:AssetPostprocessor {
    void OnPreprocessTexture(){
        if(!assetPath.Contains("/Surfaces/"))return;
        var settings=(TextureImporter)assetImporter;
        settings.sRGBTexture=assetPath.EndsWith("_albedo.png");
        settings.maxTextureSize=1024;
    }
}
