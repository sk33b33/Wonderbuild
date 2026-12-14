"""Makes the app icons from the title picture (assets/intro/title_wonderbuild.jpg).

Run from the project root with Python 3 and Pillow: python3 tools/make_app_icon.py
Writes icon.png (512) and the Android launcher icons in assets/icons/. Only needed to remake them.
"""
from PIL import Image, ImageFilter, ImageDraw
art=Image.open('assets/intro/title_wonderbuild.jpg').convert('RGB')
N=1024
def gradient(top=(24,150,250), bottom=(92,200,255)):
    g=Image.new('RGB',(1,N))
    for y in range(N):
        t=y/(N-1); g.putpixel((0,y),tuple(int(top[i]+(bottom[i]-top[i])*t) for i in range(3)))
    return g.resize((N,N))
def feather(size,r,blur,hard=None):
    # hard: "right" or "left" keeps that side un-faded (the cut between the two words).
    ext=blur*4
    m=Image.new('L',(size[0]+ext*2,size[1]),0)
    x0=blur+ext; x1=size[0]-blur+ext
    if hard=='right': x1=size[0]+ext*2+blur
    if hard=='left': x0=-blur
    ImageDraw.Draw(m).rounded_rectangle((x0,blur,x1,size[1]-blur),radius=r,fill=255)
    m=m.filter(ImageFilter.GaussianBlur(blur*0.7))
    return m.crop((ext,0,ext+size[0],size[1]))
def stack(scale=1.0, canvas=N, bg=None, transparent=False):
    wonder=art.crop((66,40,1008,452)); build=art.crop((1008,40,1612,452))
    out=(Image.new('RGBA',(canvas,canvas),(0,0,0,0)) if transparent else (bg or gradient()).resize((canvas,canvas)).convert('RGBA'))
    s=scale*canvas/N
    parts=[]
    for im in (wonder,build):
        w=int(im.width*s); h=int(im.height*s); parts.append(im.resize((w,h),Image.LANCZOS))
    gap=int(14*s); total=sum(p.height for p in parts)+gap
    y=(canvas-total)//2
    for p,hard in zip(parts,('right','left')):
        pad=int(18*s)
        m=feather(p.size,int(40*s),max(6,pad),hard)
        out.paste(p.convert('RGBA'),((canvas-p.width)//2,y),m)
        y+=p.height+gap
    return out

if __name__ == "__main__":
    stack(1.0, 512).convert("RGB").save("icon.png")
    stack(0.94, 192).convert("RGB").save("assets/icons/android_main_192.png")
    # Adaptive icon: Android crops the outer third, so the picture sits in the middle two thirds.
    stack(0.70, 432, transparent=True).save("assets/icons/android_foreground_432.png")
    gradient().resize((432, 432)).save("assets/icons/android_background_432.png")
