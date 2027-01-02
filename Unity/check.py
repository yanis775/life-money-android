import json,pathlib,struct
root=pathlib.Path(__file__).parent
assets=root/'Assets'
data=assets/'Resources/RivageData'
entries=json.loads((data/'Index.json').read_text())['sets']
assert len(entries)==106
assert {e['id'] for e in entries}=={'Ville'}|{f'Auto{i:02}' for i in range(12)}|{f'Logement{i:03}' for i in range(95) if i not in (4,5)}
assert (assets/'RivageData.cs').read_text().count('new Job(')==33
twigs=0
crowns=0
for e in entries:
    with (data/(e['id']+'.bytes')).open('rb') as f:
        def integer():return struct.unpack('<i',f.read(4))[0]
        assert integer()==2903
        shapes=[];drawers=[];n=0
        while True:
            key=integer()
            if key==-1:break
            count=integer()
            if count:
                assert key==len(shapes)
                vertices=list(struct.iter_unpack('<fff',f.read(count*12)))
                shapes.append(vertices)
                f.seek(count*12,1)
                indices=integer()
                assert indices%3==0
                f.seek(indices*4,1)
            label=f.read(integer()).decode()
            f.seek(20,1)
            instances=integer();n+=instances
            for _ in range(instances):
                tr=struct.unpack('<12f',f.read(48))
                if label=='canopy' and e['id']=='Ville':
                    ys=[v[0]*tr[1]+v[1]*tr[4]+v[2]*tr[7] for v in shapes[key]]
                    crowns+=1
                    twigs+=32 if max(ys)-min(ys)>1.2 else 8
                if label=='wood' and e['id'].startswith('Logement'):
                    dims=[]
                    for axis in range(3):
                        line=[sum(v[j]*tr[axis+j*3] for j in range(3)) for v in shapes[key]]
                        dims.append(max(line)-min(line))
                    if abs(dims[0]-1.08)<.01 and abs(dims[1]-.86)<.01:drawers.append(tr[10])
        assert n==e['count'] and not f.read(1)
        if e['id'].startswith('Logement'):
            assert len(drawers)==6 and sum(y<2 for y in drawers)==3,(e,drawers)
assert (assets/'Rivage.unity').is_file()
assert 'Assets/Rivage.unity' in (root/'ProjectSettings/EditorBuildSettings.asset').read_text()
assert len(list((assets/'Resources/Surfaces').glob('*.png')))==36
print('33 missions, ville, 12 voitures, 93 logements, 558 meubles et 36 textures vérifiés')
import re,xml.etree.ElementTree as ET
ET.parse(assets/'link.xml')
catalog=(assets/'RivageIndex.cs').read_text()
assert catalog.count('new RivageCity.Entry{')==len(entries)
for entry in entries:
    assert 'id="'+entry['id']+'"' in catalog
    if entry['id'].startswith('Logement'):assert 0<=int(entry['id'][8:])<95
raw=(assets/'Resources/Rivage.bytes').read_bytes()
vertices,indices=struct.unpack_from('<ii',raw)
assert vertices==33184 and indices%3==0 and len(raw)==8+vertices*40+indices*2
assert max(x[0] for x in struct.iter_unpack('<H',raw[8+vertices*40:]))<vertices
for shader in ['RivagePlayer','RivageSky','RivageFinish','Architecture']:
    assert (assets/'Resources'/(shader+'.shader')).is_file()
game=(assets/'RivageDemo.cs').read_text()
assert 'GameObject.CreatePrimitive' not in game
assert game.index('view.transform.SetPositionAndRotation')<game.index('RivageCity.BuildAsset')
print('Rivage 3.5.0 - modèle joueur, catalogue, shaders, démarrage et configuration IL2CPP vérifiés')
for name in ['grass','brick','concrete','plaster','roof','bark']:
    for suffix in ['normal','albedo','orm']:
        path=assets/'Resources/Surfaces'/(name+'_'+suffix+'.png')
        expect=4096 if path.name=='grass_albedo.png' else 2048
        with path.open('rb') as f:
            assert struct.unpack_from('>II',f.read(24),16)==(expect,expect),path
for file in (assets/'Resources').glob('*.shader'):
    shader=file.read_text()
    assert shader.count('{')==shader.count('}') and shader.count('CGPROGRAM')==shader.count('ENDCG'), file
assert 'm_EnableInstancingVariants: 1' in (assets/'Resources/MeadowInstanced.mat').read_text()
assert {round(struct.unpack_from('<f',raw,8+i*40+24)[0]*4) for i in range(vertices)}==set(range(5))
print('18 textures HD, cinq groupes anatomiques, matériau instancié vérifiés')
# Geometric limits and resource dependencies of the long view.
import math,re
meadow=(assets/'RivageMeadow.cs').read_text()
ranges=list(map(int,re.search(r'ends=\{([0-9,]+)\}',meadow).group(1).split(',')))
assert len(ranges)==3 and 0<ranges[0]<ranges[1]<ranges[2]
assert math.hypot(300,300)+7<480 and '22:480' in game
assert 'RivageMeadow.Draw(view,' in game and 'TestPlanesAABB' in meadow
assert 'MeshInstanced' in meadow and 'batch.Length' in meadow
assert (assets/'Resources/Surfaces/fabric_normal.png').is_file()
print("Rivage 3.5 - portée, herbe et relief textile vérifiés")
phone=(assets/'RivagePhone.cs').read_text()
career=(assets/'RivageEconomy.cs').read_text()
assert all(f'SetRate({n})' in phone for n in (30,45,60,120))
assert all(f'SetLevel({n})' in phone for n in range(4))
assert 'd.fps=120;d.quality=3;d.shortView=false;d.resolution=1;d.blur=false;' in phone
assert 'Application.targetFrameRate=d.fps;' in game and 'ApplyRate();Save();' in phone
assert 'JsonUtility.ToJson(d)' in career and 'JsonUtility.FromJson<SaveData>' in career
assert 'quality>=2' in (assets/'RivageLight.cs').read_text()
assert 'quality==3?1.25f' in meadow
assert 'resolveEdges(uv,col)' in (assets/'Resources/RivageFinish.shader').read_text()
print("Ultra 120 - réglages et chemins de sauvegarde présents")
assert crowns>1000 and 30000<twigs<40000
assert (assets/'Resources/RivageTwig.shader').is_file()
assert 'RivageGrove.Grow' in game and 'RivageGrove.SetQuality' in game
assert 'mesh.uv4=tailoring' in (assets/'RivagePlayer.cs').read_text()
assert 'v.texcoord3.xy' in (assets/'Resources/RivagePlayer.shader').read_text()
print(f"Rivage 3.5 - {crowns} volumes de feuillage, {twigs} rameaux prévus")
