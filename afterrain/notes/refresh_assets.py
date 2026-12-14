"""Collect all runtime assets in a versioned manifest and a Godot Windows preset."""
from pathlib import Path
import json
proj=Path(__file__).resolve().parents[2]

game=proj/'afterrain'


def to_res(path):
    assert path.is_file(), path
    return 'res://'+path.relative_to(proj).as_posix()
# Use the same list for the editor and for the exported PCK, including dynamically
# loaded audio/atlas textures. None of the old playable scenes is packaged.
pictures={}
sounds={}
def add_images(folder,prefix='',names=None):
    files=[proj/folder/(name+'.png') for name in names.split()] if names else sorted((proj/folder).glob('*.png'))
    for p in files:
        assert prefix+p.stem not in pictures
        pictures[prefix+p.stem]=to_res(p)
# Superseded sheets remain in the source for earlier versions and art history.
retired={'bulwark','scurry','vendor','patrol'}
for image in sorted((game/'art').glob('*.png')):
    if image.stem not in retired:
        pictures[image.stem]=to_res(image)
add_images('prologue/art','','market')
add_images('prologue/items','item_','cell ward credits intel chip')
add_images('assets/portraits','portrait_','ritsu ritsu_thinking ema ema_tea haruka haruka_eager astra astra_sleepy')
add_images('prologue/streetscape','street_','pedestrian2 taxi tree')
for folder in ['afterrain/audio']:
    for p in sorted((proj/folder).iterdir()):
        if p.suffix in ['.wav','.ogg'] and p.stem!='ui':
            assert p.stem not in sounds
            sounds[p.stem]=to_res(p)
def code(d):
    return json.dumps(d,indent='\t',ensure_ascii=False)
r=game/'core/resources.gd'
data='extends RefCounted\n\n# Files in use by Last Call. Paths are stable in the editor and in a PCK.\nconst TEXTURES='+code(pictures)+'\nconst SOUNDS='+code(sounds)+'\n'
if not r.exists() or r.read_text(encoding='utf8')!=data:
    r.write_text(data,encoding='utf8')
sources=[p for p in game.rglob('*') if p.suffix in ['.gd','.gdshader','.tscn','.ttf','.svg'] and 'tests' not in p.parts]
sources += [proj/'prologue/type/Rajdhani-SemiBold.ttf',proj/'game_state.gd']
items=sorted({to_res(p) for p in sources}|set(pictures.values())|set(sounds.values()))

# Keep target paths, platform options and any local templates as configured.
preset=proj/'export_presets.cfg'
cfg=preset.read_text(encoding='utf8')
old=next(line for line in cfg.splitlines() if line.startswith('export_files='))
new='export_files=PackedStringArray('+', '.join(json.dumps(v, ensure_ascii=False) for v in items)+')'
if new != old:
    preset.write_text(cfg.replace(old,new,1),encoding='utf8')
print(f'Windows x64: {len(items)} resources ({len(pictures)} textures and {len(sounds)} audio streams)')
