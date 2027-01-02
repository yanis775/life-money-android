using UnityEngine;

// One tile shared across all tree and shrub batches. Bake small veins and
// overlapping leaf silhouettes once, then let mipmaps filter them at distance.
public static class RivageLeaves {
    public static Texture2D Create(){
        const int N=256;
        var colors=new Color32[N*N];
        var random=new System.Random(2307);
        for(int i=0;i<colors.Length;i++)colors[i]=new Color32(36,61,23,255);
        for(int k=0;k<1100;k++){
            int x=random.Next(N), y=random.Next(N);
            float a=(float)random.NextDouble()*6.283f;
            float dx=Mathf.Cos(a),dy=Mathf.Sin(a);
            float l=random.Next(7,15),w=l*(.3f+.23f*(float)random.NextDouble());
            float v=.58f+.4f*(float)random.NextDouble()+.15f*(k/1100f);
            for(int j=-15;j<=15;j++)for(int i=-15;i<=15;i++){
                float u=(i*dx+j*dy)/l,t=(j*dx-i*dy)/w;
                float r=1-u*u;
                if(r<Mathf.Abs(t))continue;
                float s=v*(.74f+.22f*r+.12f*t+(Mathf.Abs(t)<.085f?.18f:0));
                colors[((y+j)&255)*N+((x+i)&255)]=new Color32((byte)(111*s),(byte)(154*s),(byte)(67*s),255);
            }
        }
        var tile=new Texture2D(N,N,TextureFormat.RGBA32,true,false);
        tile.name="Feuilles de Rivage";tile.wrapMode=TextureWrapMode.Repeat;tile.filterMode=FilterMode.Trilinear;
        tile.SetPixels32(colors);tile.Apply(true,true);return tile;
    }
}
