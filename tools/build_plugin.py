"""Build the virtual catalogue plugin with Python 3 and Clang/LLD."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import zlib
from elf_to_nro import convert

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'src'
TARGET=ROOT/'mods/mhxx-usj-restoration/romfs/nativeNX/plugins/mhxx_event_restoration.nro'

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--clang',default='clang',help='Clang executable with the ARM target and LLD')
    ap.add_argument('--output',type=Path,help='Output NRO (default: build/mhxx_event_restoration.nro)')
    ap.add_argument('--install',action='store_true',help='Replace the NRO in this repository mod folder')
    args=ap.parse_args()
    clang=shutil.which(args.clang)
    if not clang:ap.error('Clang was not found. Use --clang with the executable path.')
    # Refuse stale catalogue headers: record CRCs are embedded in the plugin.
    rows=re.findall(r'\{(0x[0-9a-f]+),(0x[0-9a-f]+),(0x[0-9a-f]+),', (SRC/'catalogue.h').read_text())
    if len(rows)!=15:raise ValueError('Expected 15 catalogue entries')
    for qid,catalog,crc in rows:
        path=TARGET.parent/'mhxx_event_restoration/quests'/f'{int(qid,16)}.bin'
        if zlib.crc32(path.read_bytes())!=int(crc,16):raise ValueError(f'Quest CRC mismatch: {path.name}')
    folder=ROOT/'build';folder.mkdir(exist_ok=True)
    elf=folder/'mhxx_event_restoration.elf'
    env=dict(os.environ);env['PATH']=str(Path(clang).parent)+os.pathsep+env.get('PATH','')
    cmd=[clang,'--target=armv7a-none-eabi','-march=armv7-a','-marm','-mfloat-abi=softfp','-mfpu=vfpv3-d16',
         '-fPIC','-ffreestanding','-fno-builtin','-fno-stack-protector','-fvisibility=hidden','-fno-unwind-tables',
         '-fno-asynchronous-unwind-tables','-Os','-nostdlib','-fuse-ld=lld','-Wall','-Wextra','-Werror','-I'+str(SRC),
         '-Wl,-shared,--hash-style=sysv,-Bsymbolic,-z,text','-Wl,-T,'+str(SRC/'plugin.ld'),
         str(SRC/'start.S'),str(SRC/'plugin.c'),'-o',str(elf)]
    subprocess.run(cmd,env=env,check=True)
    data=bytes(convert(elf.read_bytes()))
    output=args.output or folder/'mhxx_event_restoration.nro'
    output.parent.mkdir(parents=True,exist_ok=True);output.write_bytes(data)
    if args.install:TARGET.write_bytes(data)
    print(json.dumps(dict(output=str(output),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                         installed=args.install),indent=2))

if __name__=='__main__':main()
