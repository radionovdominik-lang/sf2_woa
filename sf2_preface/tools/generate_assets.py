import os, math, random, wave, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT = r"C:\Users\dominik\Documents\deepseek-harness\default-workspace\sf2_preface"
TEX = os.path.join(ROOT, "assets", "textures")
SPR = os.path.join(ROOT, "assets", "sprites")
AUD = os.path.join(ROOT, "assets", "audio")
os.makedirs(TEX, exist_ok=True); os.makedirs(SPR, exist_ok=True); os.makedirs(AUD, exist_ok=True)
random.seed(20270101); np.random.seed(20270101)

INK=(31,26,23); WOOD=(59,36,22); BRONZE=(139,74,43); GOLD=(197,155,66); CINNABAR=(140,45,37); PARCH=(228,210,176); PALE=(245,239,228)
def font(size, bold=True, cjk=False):
    paths = [r"C:\Windows\Fonts\YuGothB.ttc" if cjk else r"C:\Windows\Fonts\georgiab.ttf",
             r"C:\Windows\Fonts\constanb.ttf", r"C:\Windows\Fonts\palab.ttf"]
    for p in paths:
        try: return ImageFont.truetype(p, size)
        except Exception: pass
    return ImageFont.load_default()
def tex(name, img):
    img.save(os.path.join(TEX, name+".png"))
    with open(os.path.join(SPR, name+".asset"), "w", encoding="utf-8") as f:
        f.write("type=sprite\ntexture=textures/%s.png\npixels_per_unit=100\n" % name)
def noise_layer(w,h,amount=10):
    arr=np.random.default_rng(20270101).normal(0, amount, (h,w,1))
    return arr

def parchment(w=1280,h=720):
    y=np.linspace(0,1,h)[:,None]; x=np.linspace(0,1,w)[None,:]
    base=np.zeros((h,w,3),dtype=np.float32)
    base[:,:,0]=228+12*np.sin(x*math.pi)+8*(0.5-y)
    base[:,:,1]=208+13*np.sin(x*math.pi)+6*(0.5-y)
    base[:,:,2]=174+15*np.sin(x*math.pi)+4*(0.5-y)
    grain=noise_layer(w,h,6)
    base += grain
    # gentle warm stains
    rng=np.random.default_rng(77)
    for _ in range(18):
        cx,cy=rng.integers(0,w),rng.integers(0,h); r=int(rng.integers(18,110))
        yy,xx=np.ogrid[:h,:w]; d=np.sqrt((xx-cx)**2+(yy-cy)**2)
        m=np.clip(1-d/r,0,1)*rng.uniform(0.015,0.05)
        base[:,:,0]+=m*35; base[:,:,1]-=m*16; base[:,:,2]-=m*30
    # vignette
    yy,xx=np.mgrid[0:h,0:w]; nx=(xx-w/2)/(w/2); ny=(yy-h/2)/(h/2); v=np.clip(1-0.27*(nx*nx+ny*ny),0.45,1)
    base*=v[:,:,None]
    return Image.fromarray(np.clip(base,0,255).astype(np.uint8),"RGB").convert("RGBA")

def ink_mountains(draw,w,h,base_y,seed,color=(62,52,45,120)):
    rng=random.Random(seed); pts=[(0,h)]; x=0; y=base_y
    while x<w:
        x+=rng.randint(25,80); y+=rng.randint(-40,40); y=max(base_y-100,min(base_y+30,y)); pts.append((x,y))
    pts += [(w,h)]; draw.polygon(pts,fill=color)

def brush_line(draw, pts, fill, width=4):
    draw.line(pts,fill=fill,width=width,joint="curve")
    for x,y in pts: draw.ellipse((x-width//3,y-width//3,x+width//3,y+width//3),fill=fill)

# ---------- backgrounds ----------
bg=parchment(1280,720); d=ImageDraw.Draw(bg,"RGBA")
# pale red sun, ink mountains, mist bands
d.ellipse((880,90,1080,290),fill=(140,45,37,150))
d.ellipse((895,105,1065,275),fill=(158,55,42,130))
ink_mountains(d,1280,720,530,11,(50,44,41,105))
ink_mountains(d,1280,720,580,22,(42,35,32,150))
ink_mountains(d,1280,720,640,33,(31,26,23,200))
for i in range(8):
    yy=480+i*18; d.arc((100+i*70,yy-25,620+i*50,yy+20),0,180,fill=(245,239,228,50),width=5)
# sumi-e corner strokes
for i in range(4): brush_line(d,[(30+i*8,40+i*4),(90+i*12,60+i*4),(160+i*20,120+i*5)],(31,26,23,70+i*20),3)
for i in range(3): d.arc((940+i*30,540+i*8,1240+i*20,760),185,340,fill=(245,239,228,60),width=4)
bg.save(os.path.join(TEX,"map_preface_bg.png"))

# gem forge background: dark wood, bronze channels, crucible (no baked slots)
w,h=1280,720; yy,xx=np.mgrid[0:h,0:w]
glow=np.exp(-(((xx-990)/260)**2+((yy-190)/180)**2))
base=np.zeros((h,w,3),dtype=np.float32)
base[:,:,0]=32+28*glow+14*(1-yy/h); base[:,:,1]=20+18*glow+9*(1-yy/h); base[:,:,2]=15+10*glow+5*(1-yy/h)
# wood grain
base += (np.random.default_rng(5).normal(0,3,(h,w,1)))
for x0 in range(0,w,160): base[:,x0:x0+3,:]*=0.72
for y0 in range(90,h,190): base[y0:y0+2,:,:]*=0.77
forge=Image.fromarray(np.clip(base,0,255).astype(np.uint8),"RGB").convert("RGBA")
d=ImageDraw.Draw(forge,"RGBA")
# forged frame
for inset,color in [(26,(197,155,66,130)),(34,(80,47,30,230)),(42,(197,155,66,70))]:
    d.rounded_rectangle((inset,inset,w-inset,h-inset),radius=26,outline=color,width=5)
# bronze troughs from each slot lane into the crucible
for sx in (430,560,690):
    pts=[(sx,236),(sx,260),(sx+30,282),(790,282),(920,282),(970,245),(990,218)]
    d.line(pts,fill=(75,42,27,255),width=20,joint="curve")
    d.line(pts,fill=(160,100,58,255),width=11,joint="curve")
    d.line(pts,fill=(215,165,90,150),width=3,joint="curve")
# crucible basin
d.ellipse((905,118,1075,262),fill=(40,24,18,255),outline=(122,80,46,255),width=9)
d.ellipse((923,130,1057,250),outline=(197,155,66,160),width=3)
d.ellipse((990-30,190-30,990+30,190+30),fill=(197,155,66,30))
# corner ornaments
for cx,cy in [(70,70),(w-70,70),(70,h-70),(w-70,h-70)]:
    d.ellipse((cx-22,cy-22,cx+22,cy+22),outline=(197,155,66,130),width=3)
forge.save(os.path.join(TEX,"gem_forge_bg.png"))

# ---------- scroll bg 360x720 ----------
sw,sh=360,720; arr=np.zeros((sh,sw,4),dtype=np.uint8)
y=np.linspace(0,1,sh)[:,None]; x=np.linspace(0,1,sw)[None,:]
arr[:,:,0]=232-20*np.abs(x-0.5)*2+8*(0.5-y); arr[:,:,1]=211-21*np.abs(x-0.5)*2+5*(0.5-y); arr[:,:,2]=176-20*np.abs(x-0.5)*2
arr[:,:,3]=255
scroll=Image.fromarray(np.clip(arr,0,255).astype(np.uint8),"RGBA"); d=ImageDraw.Draw(scroll,"RGBA")
d.rectangle((0,0,sw-1,sh-1),outline=(139,74,43,180),width=5)
for y0 in (0,sh-64):
    d.rounded_rectangle((5,y0,sw-6,y0+64),radius=26,fill=(60,39,25,255),outline=(197,155,66,255),width=5)
    for xx0 in range(35,sw-20,52): d.line((xx0,y0+14,xx0,y0+50),fill=(139,74,43,200),width=2)
d.rounded_rectangle((20,70,sw-21,sh-70),radius=12,outline=(139,74,43,100),width=2)
scroll.save(os.path.join(TEX,"scroll_bg_static.png"))

# ---------- resonance thread ----------
th=Image.new("RGBA",(16,256),(0,0,0,0)); px=th.load()
for y in range(256):
    env=min(1,y/24,(255-y)/24)
    for x in range(16):
        core=max(0,1-abs(x-7.5)/3.0)
        a=int(220*env*max(0.12,core)); g=int(170+60*core); r=int(210+30*core)
        px[x,y]=(r,g,40,a)
th.save(os.path.join(TEX,"resonance_thread.png"))

# ---------- medallion backgrounds and icons ----------
def medallion(size=160, ring=GOLD, inner=PARCH):
    im=Image.new("RGBA",(size,size),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
    d.ellipse((6,6,size-6,size-6),fill=(93,55,33,255))
    d.ellipse((11,11,size-11,size-11),fill=(*BRONZE,255),outline=(*ring,255),width=5)
    d.ellipse((22,22,size-22,size-22),fill=(*inner,245),outline=(100,62,36,255),width=3)
    for ang in range(0,360,30):
        cx=size/2+math.cos(math.radians(ang))*(size/2-13); cy=size/2+math.sin(math.radians(ang))*(size/2-13)
        d.ellipse((cx-3,cy-3,cx+3,cy+3),fill=(*ring,220))
    return im
# icon_dojo: pagoda
im=medallion(); d=ImageDraw.Draw(im,"RGBA")
for i,(wd,y0) in enumerate([(92,62),(76,84),(56,106)]):
    d.polygon([(80-wd//2,y0),(80,y0-22),(80+wd//2,y0),(80+wd//2-8,y0+8),(80-wd//2+8,y0+8)],fill=(*INK,230))
    d.rectangle((80-wd//3,y0+8,80+wd//3,y0+21),fill=(*BRONZE,200))
d.rectangle((66,52,94,63),fill=(*CINNABAR,220)); im.save(os.path.join(TEX,"icon_dojo.png"))
# icon_map
im=medallion(); d=ImageDraw.Draw(im,"RGBA")
d.ellipse((88,40,126,78),fill=(*CINNABAR,210))
d.polygon([(28,118),(62,63),(85,98),(105,52),(134,118)],fill=(*INK,220))
d.polygon([(62,63),(70,77),(62,73),(55,83)],fill=(*PALE,150))
d.polygon([(105,52),(112,70),(105,68),(98,80)],fill=(*PALE,140))
d.arc((22,70,138,155),200,340,fill=(*BRONZE,200),width=4); im.save(os.path.join(TEX,"icon_map.png"))
# icon_inventory crossed blades
im=medallion(); d=ImageDraw.Draw(im,"RGBA")
for flip in (False,True):
    if flip: pts=[(124- (p[0]-36),p[1]) for p in [(36,126),(112,42)]]; hilt=[(36,126),(50,130),(46,116)]
    else: pts=[(36,42),(124,126)]; hilt=[(124,126),(110,130),(114,116)]
    d.line(pts,fill=(*INK,235),width=9); d.line(pts,fill=(*GOLD,150),width=2)
    d.polygon(hilt,fill=(*BRONZE,240))
d.ellipse((72,74,88,90),fill=(*CINNABAR,220)); im.save(os.path.join(TEX,"icon_inventory.png"))
# icon_achievements
im=medallion(ring=GOLD,inner=(235,220,190)); d=ImageDraw.Draw(im,"RGBA")
d.ellipse((50,42,110,102),outline=(*CINNABAR,230),width=7); d.polygon([(80,52),(88,76),(110,76),(92,90),(100,112),(80,98),(60,112),(68,90),(50,76),(72,76)],fill=(*BRONZE,220)); d.ellipse((73,72,87,86),fill=(*GOLD,255)); im.save(os.path.join(TEX,"icon_achievements.png"))

# btn_preface_entry: round seal with PREFACE
im=Image.new("RGBA",(160,160),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
d.ellipse((4,4,156,156),fill=(44,27,18,255)); d.ellipse((8,8,152,152),fill=(*BRONZE,255),outline=(*GOLD,255),width=5); d.ellipse((19,19,141,141),fill=(*PARCH,255),outline=(91,51,28,255),width=3)
d.ellipse((26,26,134,134),outline=(*CINNABAR,130),width=2)
d.text((80,65),"PREFACE",font=font(27),fill=(*INK,255),anchor="mm")
d.line((38,85,122,85),fill=(*CINNABAR,190),width=2)
d.text((80,104),"ENTER THE RIDGE",font=font(12),fill=(*BRONZE,255),anchor="mm")
im.save(os.path.join(TEX,"btn_preface_entry.png"))

# ---------- slots, buttons ----------
def slot(kind):
    im=Image.new("RGBA",(96,96),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
    outer=(*GOLD,240) if kind!="locked" else (105,92,82,220); inner=(18,13,12,255) if kind!="empty" else (29,21,17,255)
    if kind=="glow":
        for r in range(45,28,-2):
            d.ellipse((48-r,48-r,48+r,48+r),fill=(*GOLD,max(4,int(28*(r-28)/17))))
    d.ellipse((5,5,91,91),fill=(*BRONZE,255),outline=outer,width=4)
    d.ellipse((14,14,82,82),fill=inner,outline=(86,58,39,255),width=3)
    if kind=="locked":
        d.rounded_rectangle((31,42,65,68),radius=5,fill=(*BRONZE,220),outline=outer,width=2)
        d.arc((35,25,61,55),180,360,fill=outer,width=4)
        d.ellipse((45,52,51,58),fill=(*INK,255))
    elif kind=="empty":
        d.arc((26,26,70,70),15,160,fill=(104,74,48,160),width=2)
    return im
for k in ("empty","locked","glow"): slot(k).save(os.path.join(TEX,"gem_slot_"+k+".png"))
for nm,fill,edge in [("btn_normal",(198,168,118),GOLD),("btn_pressed",(133,94,55),BRONZE),("btn_disabled",(111,101,88),(90,80,70))]:
    im=Image.new("RGBA",(240,72),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
    d.rounded_rectangle((2,2,238,70),radius=12,fill=(*fill,255),outline=(*edge,255),width=4)
    d.rounded_rectangle((9,7,231,34),radius=8,outline=(255,240,200,45),width=2)
    for xx in (17,223): d.ellipse((xx-3,33,xx+3,39),fill=(*INK,130))
    im.save(os.path.join(TEX,nm+".png"))

# ---------- rarity frames ----------
fcolors={"common":(160,150,132),"tempered":(90,130,100),"masterwork":(197,155,66),"cinnabar":(140,45,37),"relic":(211,170,80)}
for nm,col in fcolors.items():
    im=Image.new("RGBA",(256,256),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
    d.rounded_rectangle((4,4,251,251),radius=18,outline=(*INK,200),width=11)
    d.rounded_rectangle((8,8,247,247),radius=15,outline=(*col,255),width=7)
    d.rounded_rectangle((19,19,236,236),radius=10,outline=(255,240,200,55),width=2)
    for cx,cy in ((24,24),(231,24),(24,231),(231,231)):
        d.polygon([(cx,cy-10),(cx+10,cy),(cx,cy+10),(cx-10,cy)],fill=(*GOLD,255),outline=(*INK,220))
    for cx in (128,): d.polygon([(cx,4),(cx+9,15),(cx,26),(cx-9,15)],fill=(*GOLD,255),outline=(*INK,200))
    im.save(os.path.join(TEX,"frame_"+nm+".png"))

# ---------- gems ----------
palette={"ruby":((156,28,38),(235,98,86),(88,14,24)),"jade":((53,128,87),(151,213,165),(26,77,53)),"amber":((204,126,30),(255,208,104),(133,72,15)),"obsidian":((48,39,61),(139,125,158),(17,13,24)),"moonstone":((158,180,207),(243,248,255),(94,119,155))}
for mineral,(base,light,dark) in palette.items():
    for tier in range(1,5):
        im=Image.new("RGBA",(96,96),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
        cx=cy=48
        if tier==4:
            for r in range(46,29,-2): d.ellipse((48-r,48-r,48+r,48+r),fill=(*light,max(3,int(30*(r-29)/17))))
        R=[16,22,28,33][tier-1]; Wd=[15,20,24,27][tier-1]
        pts=[(cx,cy-R),(cx+Wd,cy-6),(cx+Wd-3,cy+10),(cx,cy+R),(cx-Wd+3,cy+10),(cx-Wd,cy-6)]
        d.polygon(pts,fill=(*base,255),outline=(*dark,255))
        d.line(pts+[pts[0]],fill=(*dark,255),width=2,joint="curve")
        # facets
        d.polygon([(cx,cy-R),(cx+Wd-4,cy-4),(cx,cy+4),(cx-Wd+4,cy-4)],fill=(*light,210))
        d.line((cx,cy-R,cx,cy+R),fill=(*light,160),width=1); d.line((cx-Wd,cy-6,cx,cy+4,cx+Wd,cy-6),fill=(*dark,150),width=1)
        d.line((cx-Wd+6,cy-4,cx-4,cy-R+5),fill=(255,255,255,170),width=2)
        if tier>=2:
            d.ellipse((8,8,87,87),outline=(*GOLD,220 if tier>=3 else 150),width=2)
        if tier==4:
            for ang in range(0,360,45):
                rr=38; px=cx+math.cos(math.radians(ang))*rr; py=cy+math.sin(math.radians(ang))*rr
                d.ellipse((px-2,py-2,px+2,py+2),fill=(255,244,190,230))
        im.save(os.path.join(TEX,"gem_%s_t%d.png"%(mineral,tier)))

# ---------- achievement icons and mark ----------
for i in range(9):
    im=Image.new("RGBA",(96,96),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
    col=[GOLD,(120,150,135),CINNABAR,(210,170,90),(170,115,60),(185,105,70),(230,190,100),(125,95,115),(160,70,50)][i]
    d.ellipse((4,4,91,91),fill=(43,29,22,255),outline=(*col,255),width=5)
    d.ellipse((12,12,83,83),fill=(*PARCH,240),outline=(*BRONZE,255),width=2)
    d.text((48,45),["I","II","III","IV","V","VI","VII","VIII","IX"][i],font=font(24),fill=(*col,255),anchor="mm")
    im.save(os.path.join(TEX,"ach_%d.png"%i))
im=Image.new("RGBA",(160,160),(0,0,0,0)); d=ImageDraw.Draw(im,"RGBA")
d.rounded_rectangle((6,6,153,153),radius=20,fill=(*CINNABAR,255),outline=(*GOLD,255),width=6)
d.rounded_rectangle((20,20,139,139),radius=12,outline=(255,225,160,180),width=2)
d.text((80,80),"序",font=font(82,cjk=True),fill=(255,232,180,255),anchor="mm")
im.save(os.path.join(TEX,"mark_of_preface.png"))

# ---------- portraits 512x512 ----------
def parchment_square(seed, tint=(228,210,176)):
    rng=np.random.default_rng(seed); arr=np.zeros((512,512,4),dtype=np.float32)
    yy,xx=np.mgrid[0:512,0:512]; d=np.sqrt(((xx-256)/300)**2+((yy-250)/320)**2)
    arr[:,:,0]=tint[0]+rng.normal(0,4,(512,512)); arr[:,:,1]=tint[1]+rng.normal(0,4,(512,512)); arr[:,:,2]=tint[2]+rng.normal(0,4,(512,512)); arr[:,:,3]=255
    arr*=np.clip(1-0.35*d,0.45,1)[:,:,None]
    return Image.fromarray(np.clip(arr,0,255).astype(np.uint8),"RGBA")
roles={
 "stranger":dict(robe=(53,60,72),accent=(95,110,125),hair=INK,hat=(107,79,48),skin=(190,151,116),beard=False,label="THE STRANGER"),
 "sensei":dict(robe=(98,83,65),accent=(150,120,76),hair=(200,195,180),hat=None,skin=(181,142,108),beard=True,label="SENSEI"),
 "pupil":dict(robe=(78,55,45),accent=(142,72,54),hair=INK,hat=None,skin=(197,154,117),beard=False,label="REN · PUPIL"),
 "guard":dict(robe=(72,78,85),accent=(140,104,55),hair=(83,69,55),hat="helmet",skin=(182,141,106),beard=False,label="YARD GUARD"),
 "bandit":dict(robe=(91,55,41),accent=(164,107,53),hair=INK,hat="bandana",skin=(173,132,97),beard=True,label="HORI · BANDIT"),
 "seiran":dict(robe=(76,46,54),accent=(150,39,44),hair=(181,175,182),hat=None,skin=(211,177,151),beard=False,label="SEIRAN"),
 "taro":dict(robe=(88,96,77),accent=(182,150,78),hair=(145,133,116),hat=None,skin=(192,151,113),beard=True,label="TARO THE LAPIDARY"),
 "sora":dict(robe=(68,55,64),accent=(163,72,54),hair=(43,33,35),hat=None,skin=(204,165,131),beard=False,label="SORA"),
}
for idx,(slug,r) in enumerate(roles.items()):
    im=parchment_square(300+idx); d=ImageDraw.Draw(im,"RGBA")
    # wash halo and border
    d.ellipse((56,46,456,446),fill=(255,250,235,42),outline=(*BRONZE,110),width=3)
    # shoulders / robe
    d.polygon([(52,490),(113,396),(190,352),(322,352),(400,396),(460,490)],fill=(*r["robe"],255),outline=(*INK,255))
    d.polygon([(220,356),(292,356),(312,420),(256,468),(200,420)],fill=(*r["accent"],220),outline=(*INK,170))
    # neck
    d.rounded_rectangle((226,313,286,390),radius=24,fill=(*r["skin"],255),outline=(*INK,120),width=2)
    # head
    d.ellipse((190,150,322,340),fill=(*r["skin"],255),outline=(*INK,230),width=5)
    # ears
    d.ellipse((177,236,201,284),fill=(*r["skin"],255),outline=(*INK,200),width=2); d.ellipse((311,236,335,284),fill=(*r["skin"],255),outline=(*INK,200),width=2)
    # hair cap
    if r["hair"]:
        d.pieslice((183,133,329,300),180,360,fill=(*r["hair"],255),outline=(*INK,220),width=3)
        if slug in ("pupil","stranger"): d.ellipse((229,117,283,170),fill=(*r["hair"],255),outline=(*INK,220),width=3)
        if slug=="sora": d.ellipse((288,150,356,220),fill=(*r["hair"],255),outline=(*INK,220),width=3)
    if r["hat"] is not None and r["hat"]!="helmet" and r["hat"]!="bandana":
        d.polygon([(106,212),(256,104),(406,212)],fill=(*r["hat"],255),outline=(*INK,230)); d.rectangle((126,207,386,225),fill=(*r["hat"],255),outline=(*INK,220),width=3)
    if r["hat"]=="helmet":
        d.pieslice((173,112,339,305),180,360,fill=(118,120,124,255),outline=(*INK,240),width=5); d.rectangle((180,220,332,247),fill=(98,100,105,255),outline=(*INK,220),width=3); d.polygon([(256,132),(270,195),(242,195)],fill=(*GOLD,230))
    if r["hat"]=="bandana":
        d.rectangle((183,168,329,211),fill=(*r["accent"],255),outline=(*INK,220),width=3)
    # eyebrows, eyes, nose, mouth (sumi-e minimal)
    d.line((214,240,242,235),fill=(*INK,235),width=4); d.line((270,235,298,240),fill=(*INK,235),width=4)
    d.line((216,252,242,255),fill=(*INK,255),width=3); d.line((270,255,296,252),fill=(*INK,255),width=3)
    d.ellipse((229,251,235,257),fill=(*INK,255)); d.ellipse((276,251,282,257),fill=(*INK,255))
    d.line((255,250,250,286,260,288),fill=(*INK,180),width=2)
    d.line((237,306,255,310,276,306),fill=(*INK,230),width=3)
    if r["beard"]:
        d.pieslice((212,279,300,349),0,180,fill=(*r["hair"],230),outline=(*INK,180),width=2)
    # ink signature + name
    d.line((80,470,432,470),fill=(*CINNABAR,150),width=2)
    d.text((256,447),r["label"],font=font(22),fill=(*INK,245),anchor="mm")
    d.text((90,85),"序",font=font(34,cjk=True),fill=(*CINNABAR,170),anchor="mm")
    im.convert("RGB").save(os.path.join(TEX,"portrait_"+slug+".png"))

# ---------- audio (16-bit PCM WAV, permitted by §2 and §12) ----------
def wav(name, dur, freqs, amp=0.3, decay=5.0):
    sr=22050; n=int(sr*dur); data=[]
    for i in range(n):
        t=i/sr; env=math.exp(-decay*t)*(1-math.exp(-80*t))
        s=sum(math.sin(2*math.pi*f*t)/len(freqs) for f in freqs)
        data.append(int(max(-1,min(1,s*amp*env))*32767))
    with wave.open(os.path.join(AUD,name+".wav"),"wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(b"".join(struct.pack("<h",v) for v in data))
wav("scroll_open",0.35,[330,495],0.25,6)
wav("anvil_hit",0.30,[180,540,900],0.35,12)
wav("gem_socket",0.25,[660,990],0.22,10)
wav("combo_chime",0.65,[523,659,784],0.25,4)
print("textures",len([f for f in os.listdir(TEX) if f.endswith('.png')]),"sprites",len([f for f in os.listdir(SPR) if f.endswith('.asset')]),"audio",len(os.listdir(AUD)))
