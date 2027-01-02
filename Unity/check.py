import json,pathlib,struct
root=pathlib.Path(__file__).parent
assets=root/'Assets'
data=assets/'Resources/RivageData'
entries=json.loads((data/'Index.json').read_text())['sets']
assert len(entries)==106
assert {e['id'] for e in entries}=={'Ville'}|{f'Auto{i:02}' for i in range(12)}|{f'Logement{i:03}' for i in range(95) if i not in (4,5)}
assert (assets/'RivageData.cs').read_text().count('new Job(')==33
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
