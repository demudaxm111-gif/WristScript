import os, json, struct, zlib, math
def chunk(tag, data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
raw=bytearray()
for y in range(1024):
    raw.append(0)
    for x in range(1024):
        a,b=x-512,y-512
        d=math.hypot(a,b)
        c=(14,21+int(21*y/1024),42+int(29*x/1024))
        if 342<d<402:
            c=(74,241,185) if a<0 or b>0 else (46,72,93)
        if abs(abs(a)-134-abs(b)*.76)<41 and abs(b)<127 or abs(a+.31*b)<29 and abs(b)<173:
            c=(245,252,255)
        raw.extend(c)
png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1024,1024,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b'')
for name,platform in [('Watch','watchos'),('Phone','ios')]:
    root=name+'.xcassets'
    path=root+'/AppIcon.appiconset'
    os.makedirs(path,exist_ok=True)
    info={'info':{'version':1,'author':'xcode'}}
    json.dump(info,open(root+'/Contents.json','w'))
    info['images']=[dict(filename='Icon.png',size='1024x1024',idiom='universal',platform=platform)]
    json.dump(info,open(path+'/Contents.json','w'))
    open(path+'/Icon.png','wb').write(png)
