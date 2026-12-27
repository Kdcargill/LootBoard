"""Draws LootBoard's windows as a web page, from the real addon code: python -I tests/preview.py out_folder
Text widths and some game art are stand-ins, so it is a preview, not a screenshot."""
import pathlib, re, sys, html
here = pathlib.Path(__file__).parent
src = (here / "test_lootboard.py").read_text(encoding="utf-8").split("for name, fn in TESTS.items()")[0]
ns = {"__file__": str(here / "test_lootboard.py")}
exec(compile(src, "test_lootboard.py", "exec"), ns)
RECORD = r"""
-- keep what the tests don't need: texture layers, corners, colors
do local mt = getmetatable(UIParent).__index
  mt.SetAllPoints=function(s) s.points={{"TOPLEFT"},{"BOTTOMRIGHT"}} end
  mt.SetJustifyH=function(s,j) s.justify=j end
  mt.CreateTexture=function(s,_,layer,_,sub) local t=setmetatable({scripts={},events={},points={},shown=true,parent=s,isTex=true,layer=layer or "ARTWORK",sub=sub or 0},{__index=mt}) s.kids=s.kids or {} s.kids[#s.kids+1]=t return t end
  mt.CreateFontString=function(s) local t=setmetatable({scripts={},events={},points={},shown=true,parent=s,isText=true},{__index=mt}) s.kids=s.kids or {} s.kids[#s.kids+1]=t return t end
  mt.GetStringWidth=function(s) return #(s.text or "")*6.4*(s.size or 12)/12 end
  mt.SetFont=function(s,p,size) s.font=p s.size=size end
  mt.SetTextColor=function(s,r,g,b,a) s.color={r,g,b,a or 1} end
end
local make=CreateFrame
Minimap=nil
function CreateFrame(k,n,p) local f=make(k,n,p) if p then p.kids=p.kids or {} p.kids[#p.kids+1]=f end f.kind=k return f end
items={[2140]={"Carving Knife",2,"inv_weapon_shortblade_01"},[12940]={"Dal'Rend's Sacred Charge",3,"inv_sword_43"},[12640]={"Lionheart Helm",4,"inv_helmet_36"}}
setmetatable(items,{__index=function(_,id) return items[2140] end})
C_Item.GetItemInfo=function(l) local it=items[tonumber(l:match("item:(%d+)"))] return it[1],l,it[2],60,60,"","",1,"",it[3] end
ITEM_QUALITY_COLORS={[1]={r=1,g=1,b=1},[2]={r=.12,g=1,b=0},[3]={r=0,g=.44,b=.87},[4]={r=.64,g=.21,b=.93}}
EllesmereUI={GetAccentColor=function() return 1,.96,.41 end}
"""
AX = {"LEFT": (0, .5), "RIGHT": (1, .5), "TOP": (.5, 0), "BOTTOM": (.5, 1), "CENTER": (.5, .5)}
def corner(p):
    return AX.get(p) or ((0 if "LEFT" in p else 1), (0 if "TOP" in p else 1))
def rect(f, parent):
    w, h = f.w, f.h
    if f.isText: h = h or f.size * 1.25
    xs, ys = {}, {}
    for i in range(1, len(f.points) + 1):
        a = [f.points[i][k] for k in range(1, 6)]
        p = a[0]
        rest = [v for v in a[1:] if isinstance(v, (int, float))]
        rel = next((v for v in a[1:] if isinstance(v, str)), p)
        dx, dy = (rest + [0, 0])[:2]
        cx, cy = corner(rel); px, py = corner(p)
        xs[px] = parent[0] + cx * parent[2] + dx
        ys[py] = parent[1] + cy * parent[3] - dy
    def solve(d, size):
        if 0 in d and 1 in d: return d[0], d[1] - d[0]
        size = size if size is not None else 0
        k = next(iter(d)); return d[k] - k * size, size
    x, W = solve(xs, w); y, H = solve(ys, h)
    return x, y, W, H, xs
css = lambda c: "rgba(%d,%d,%d,%s)" % (c[1] * 255, c[2] * 255, c[3] * 255, c[4] if c[4] is not None else 1)
def tex(f):
    if isinstance(f.tex, str):
        t = f.tex
        if "checkmark" in t: return "url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 12 12'%3E%3Cpath d='M1.5 6.5l3 3 6-7' fill='none' stroke='%2333d633' stroke-width='2.2'/%3E%3C/svg%3E\")".replace('"', "&quot;")
        if t.startswith("classicon-"): return f"url(https://wow.zamimg.com/images/wow/icons/medium/class_{t[10:]}.jpg) center/112%"
        if "GroupLoot-Dice" in t: t = "lootroll-icon-need"
        if t.startswith("lootroll-icon-"): return {"need": "url(rolls.png) -365px -35px", "greed": "url(rolls.png) -400px -35px", "pass": "url(rolls.png) -503px -37px"}[t[14:]]
        return f"url(https://wow.zamimg.com/images/wow/icons/large/{t}.jpg) center/116%"
    return css(f.bgcolor) if f.bgcolor else None
def color_text(s):
    s = html.escape(s, quote=False)
    return re.sub(r"\|cff(\w{6})(.*?)\|r", r'<span style="color:#\1">\2</span>', s)
def draw(f, parent, out):
    if not f.shown or f.layer == "HIGHLIGHT": return
    x, y, w, h, xs = rect(f, parent) if len(f.points) else (*parent[:2], f.w or 0, f.h or 0, {})
    box = f"left:{x:.2f}px;top:{y:.2f}px;width:{max(w,0):.2f}px;height:{max(h,0):.2f}px;"
    if f.alpha is not None: box += f"--a:{f.alpha};"
    if f.isTex:
        t = tex(f)
        if t:
            z = {"BACKGROUND": 0, "BORDER": 1, "ARTWORK": 2, "OVERLAY": 3}[f.layer]
            if "rolls.png" in t: out.append((z, f'<i style="{box}overflow:hidden;mix-blend-mode:plus-lighter"><b style="display:block;width:20px;height:20px;background:{t};transform:scale(.75);transform-origin:0 0"></b></i>'))
            else: out.append((z, f'<i style="{box}background:{t}{";mix-blend-mode:plus-lighter" if f.blend == "ADD" else ""}"></i>'))
    elif f.isText:
        if f.text:
            c = css(f.color); just = "right" if f.justify == "RIGHT" else "left"
            if w == 0:
                shift = "translateX(-100%)" if 1 in xs else "translateX(-50%)" if .5 in xs else "none"
                box = f"left:{x:.2f}px;top:{y:.2f}px;height:{h:.2f}px;transform:{shift};"
            out.append((4, f'<i class="t" style="{box}color:{c};font-size:{f.size}px;line-height:{h:.2f}px;text-align:{just}">{color_text(f.text)}</i>'))
    else:
        inner = []
        if f.child:  # a scroll frame: cut off what doesn't fit
            draw(f.child, (0, -(f.scroll or 0), w, h), inner)
            out.append((5, f'<div style="position:absolute;overflow:hidden;left:{x}px;top:{y}px;width:{w}px;height:{h}px">' + "".join(s for _, s in inner) + "</div>")); return
        for k in range(1, len(f.kids or []) + 1): draw(f.kids[k], (x, y, w, h), inner)
        if f.kind == "StatusBar": inner.append((2, f'<i style="left:{x}px;top:{y}px;width:{w*f.value:.2f}px;height:{h}px;background:{css({1:f.fill[1],2:f.fill[2],3:f.fill[3],4:1})}"></i>'))
        inner.sort(key=lambda p: p[0])
        a = f.alpha if f.alpha is not None else 1
        out.append((5, f'<div style="opacity:{a}">' + "".join(s for _, s in inner) + "</div>"))

out_dir = pathlib.Path(sys.argv[1])
lua = ns["game"](RECORD)
g = lua.globals()
lua.execute('ns.db.linger=100 SlashCmdList.LOOTBOARD("test") advance(1) press(cards()[1],"greed") advance(15)')
parts = []
w = lua.eval("LootBoardFrame"); out = []
lua.execute("""local b=LootBoardFrame.bar local most=LootBoardFrame.items.h-LootBoardFrame.view.h
b.thumb.points={{"TOPLEFT",0,-(LootBoardFrame.h-28-7-b.thumb.h)*b.value/most}} b.thumb.bgcolor={1,1,1,.35}""")
w.points = lua.table_from([lua.table_from(["TOPLEFT", 0, 0])])
draw(w, (20, 44, 250, 60), out); parts.append(out[0][1]); y = 50 + w.h
lua.execute('press(cards()[2],"need") press(cards()[3],"greed") advance(20) SlashCmdList.LOOTBOARD("") local l for _,x in ipairs(lines()) do if x.name.text:find("Lionheart") then l=x end end l.scripts.OnClick(l)')
h = lua.eval("LootBoardHistory"); out = []
h.points = lua.table_from([lua.table_from(["TOPLEFT", 0, 0])])
draw(h, (300, 44, 290, 60), out); parts.append(out[0][1])
lua.execute('ns.db.linger=10 ns.db.animate=true SlashCmdList.LOOTBOARD("options")')
def options(page):
    lua.execute(f'for _,f in ipairs(frames) do if f.label and f.parent==LootBoardOptions and f.label.text=="{page}" then f.scripts.OnClick(f) end end')
    lua.execute("""for _,f in ipairs(frames) do if f.kind=="Slider" and f.parent.option then local o=f.parent.option
      f.thumb.points={{"LEFT",(f.value-o.min)/(o.max-o.min)*74,0}} f.thumb.bgcolor={1,1,1,1} end end""")
    o = lua.eval("LootBoardOptions"); o.points = lua.table_from([lua.table_from(["TOPLEFT", 0, 0])])
    res = []; draw(o, (0, 0, 660, 420), res)
    return f'<div style="position:relative;width:660px;height:420px;margin:0 0 14px">{res[0][1]}</div>'
CSS = "@font-face{font-family:H;src:url(font.ttf)}i{position:absolute;display:block}.t{font:normal 12px H;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:1px 1px #000c}"
(out_dir / "options.html").write_text(f'<!doctype html><meta charset=utf-8><style>{CSS}body{{margin:14px;background:linear-gradient(160deg,#2b3a35,#1c2430)}}</style>'
    + "".join(options(p) for p in ("What Shows", "Roll Window", "Sounds and More")), encoding="utf-8")
H = max(y, 44 + h.h) + 14
(out_dir / "preview.html").write_text(f"""<!doctype html><meta charset=utf-8><style>@font-face{{font-family:H;src:url(font.ttf)}}
body{{margin:0;width:610px;height:{H:.0f}px;background:linear-gradient(160deg,#2b3a35,#1c2430);position:relative;overflow:hidden}}
i{{position:absolute;display:block}}.t{{font:normal 12px H;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:1px 1px #000c}}</style><div class=t style="position:absolute;left:20px;top:17px;color:#fff">Roll window: opens when loot drops</div><div class=t style="position:absolute;left:300px;top:17px;color:#fff">List of rolls: type /lootboard</div>{''.join(parts)}""", encoding="utf-8")
print("610 x", round(H))
