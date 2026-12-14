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
    """The whole WONDERBUILD logo on one line, with the cart-and-bridge scene under it."""
    logo = art.crop((66, 30, 1612, 456))        # 1546 x 426, the one-piece logo
    scene = art.crop((0, 470, 1100, 941))       # cart, truss and plank
    out = (Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0)) if transparent
           else (bg or gradient()).resize((canvas, canvas)).convert("RGBA"))
    s = scale * canvas / N
    lw = int(N * 0.96 * s)
    lh = int(logo.height * lw / logo.width)
    logo = logo.resize((lw, lh), Image.LANCZOS)
    sw = int(N * 0.84 * s)
    sh = int(scene.height * sw / scene.width)
    scene = scene.resize((sw, sh), Image.LANCZOS)
    gap = int(34 * s)
    total = lh + gap + sh
    y = (canvas - total) // 2
    pad = max(6, int(18 * s))
    out.paste(logo.convert("RGBA"), ((canvas - lw) // 2, y), feather(logo.size, int(40 * s), pad))
    y += lh + gap
    card = Image.new("L", scene.size, 0)
    ImageDraw.Draw(card).rounded_rectangle((0, 0, sw - 1, sh - 1), radius=int(46 * s), fill=255)
    out.paste(scene.convert("RGBA"), ((canvas - sw) // 2, y), card)
    return out


if __name__ == "__main__":
    stack(1.0, 512).convert("RGB").save("icon.png")
    stack(0.94, 192).convert("RGB").save("assets/icons/android_main_192.png")
    # Adaptive icon: Android crops the outer third, so the picture sits in the middle two thirds.
    stack(0.70, 432, transparent=True).save("assets/icons/android_foreground_432.png")
    gradient().resize((432, 432)).save("assets/icons/android_background_432.png")
