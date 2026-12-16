"""Assign durable GUIDs for source assets, leave generated assets to AssetDatabase."""
from pathlib import Path
from hashlib import md5
for path in sorted(Path('Assets').rglob('*')):
    if path.suffix=='.meta': continue
    dest=Path(str(path)+'.meta')
    if dest.exists(): continue
    suffix='folderAsset: yes\nDefaultImporter:\n  userData: \n' if path.is_dir() else ''
    if path.suffix=='.cs':
        suffix='MonoImporter:\n  serializedVersion: 2\n  defaultReferences: []\n  executionOrder: 0\n  icon: {instanceID: 0}\n'
    dest.write_text('fileFormatVersion: 2\nguid: '+md5(('Ashwick/'+str(path)).encode()).hexdigest()+'\n'+suffix.replace('userData: ','userData:'))
