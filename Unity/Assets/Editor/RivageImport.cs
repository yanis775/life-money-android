using UnityEditor;
class RivageImport:AssetPostprocessor {
    void OnPreprocessTexture(){
        if(!assetPath.Contains("/Surfaces/"))return;
        var settings=(TextureImporter)assetImporter;
        settings.sRGBTexture=assetPath.EndsWith("_albedo.png");
        settings.maxTextureSize=assetPath.EndsWith("grass_albedo.png")?4096:2048;
        settings.mipmapEnabled=true;
        settings.anisoLevel=4;
        var target=settings.GetPlatformTextureSettings("Android");
        target.name="Android";target.overridden=true;
        target.maxTextureSize=settings.maxTextureSize;
        target.format=TextureImporterFormat.ASTC_6x6;
        settings.SetPlatformTextureSettings(target);
    }
}
