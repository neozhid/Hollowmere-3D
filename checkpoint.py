from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import sys
src=Path('Hollowmere')
def checkpoint(version,summary):
    name=Path('snapshots')/('Hollowmere_'+version+'.zip')
    assert not name.exists()
    with ZipFile(name,'x',ZIP_DEFLATED,compresslevel=3) as out:
        for p in sorted(src.rglob('*')):
            if p.is_file() and not any(part.startswith('.') or part in ('checkpoints','__pycache__') for part in p.parts) and p.name not in ['README.md','PROJECT_STATUS.md']:
                out.write(p,p.as_posix())
        out.writestr('Hollowmere/PROJECT_STATUS.md','# Hollowmere '+version+'\n\n'+summary+'\n')
        out.writestr('Hollowmere/README.md','Godot 4.8 Standard / Windows x64. Open project.godot and press F5. See PROJECT_STATUS.md for current scope.')
    with ZipFile(name) as z:
        assert z.testzip() is None
    print(name,name.stat().st_size)
if __name__=='__main__':checkpoint(*sys.argv[1:])
