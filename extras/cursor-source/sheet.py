import subprocess, sys, io
from PIL import Image
from draw import *
W=150; im=Image.new("RGB",(W*6*2,W*len(STYLES)),"#1c2133"); im.paste("#f2efe9",(W*6,0,W*12,W*len(STYLES)))
for r,(k,*_) in enumerate(STYLES):
    for c,s in enumerate(STATES):
        p=Image.open(io.BytesIO(subprocess.run(["rsvg-convert","-w","130","-h","130"],input=draw(k,s,3).encode(),capture_output=True,check=True).stdout)).convert("RGBA")
        for o in (0,6): im.paste(p,(W*(c+o)+10,W*r+10),p)
for r,(k,*_) in enumerate(STYLES):
    for c,s in enumerate(STATES):
        p=Image.open(io.BytesIO(subprocess.run(["rsvg-convert","-w","32","-h","32"],input=draw(k,s,3).encode(),capture_output=True,check=True).stdout)).convert("RGBA")
        for o in (0,6): im.paste(p,(W*(c+o)+116,W*r+116),p)
im.save(sys.argv[1])
