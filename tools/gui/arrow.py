# Our own guide arrow: a chevron with a lit left half, a shaded right half and a dark rim. White, so the game tints it.
from PIL import Image, ImageDraw, ImageFilter
import sys
S,N=1024,128
def P(l): return [(S*(.5+x*.36), S*(.5+y*.40)) for x,y in l]
tip,r,n,l=(0,-1),(.86,.92),(0,.48),(-.86,.92)
mask=Image.new('L',(S,S),0); ImageDraw.Draw(mask).polygon(P([tip,r,n,l]),fill=255)
rim=mask.filter(ImageFilter.MaxFilter(3))
for _ in range(9): rim=rim.filter(ImageFilter.MaxFilter(5))
rim=rim.filter(ImageFilter.GaussianBlur(6))
im=Image.new('RGBA',(S,S),(0,0,0,0)); im.putalpha(rim.point(lambda v:int(v*.85)))
body=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(body)
d.polygon(P([tip,n,l]),fill=(255,255,255,255)); d.polygon(P([tip,r,n]),fill=(188,188,188,255))
im.alpha_composite(body); im=im.resize((N,N),Image.LANCZOS)
im.save(sys.argv[1]); im.save(sys.argv[2])
