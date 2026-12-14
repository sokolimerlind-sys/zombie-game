import json,sys
data=json.load(open(sys.argv[1])); bg=sys.argv[2]; out=sys.argv[3]
def c(v,a=1): return "rgba(%d,%d,%d,%.3f)"%(v[0]*255,v[1]*255,v[2]*255,a)
h=['<html><head><link href="https://fonts.googleapis.com/css2?family=Oswald:wght@400;700&display=block" rel="stylesheet"><style>body{margin:0;width:1280px;height:720px;position:relative;overflow:hidden;background:#000 url(%s) center/cover}div{position:absolute;box-sizing:border-box;white-space:nowrap;display:flex;align-items:center;overflow:visible}</style></head><body>'%bg]
for e in data:
    if e["w"]>=1279 and e["h"]>=719 and "text" not in e: continue
    st="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;"%(e["x"],e["y"],e["w"],e["h"])
    if e.get("clip"):
        x,y,w,hh=e["clip"]; st+="clip-path:inset(%.1fpx %.1fpx %.1fpx %.1fpx);"%(y-e["y"],(e["x"]+e["w"])-(x+w),(e["y"]+e["h"])-(y+hh),x-e["x"])
    if "bg" in e: st+="background:%s;"%c(e["bg"],e["bg"][3])
    if e.get("text"):
        fam="Oswald" if e.get("font","").find("Oswald")>=0 else "Arial"
        st+="color:%s;font:%s %.1fpx %s;justify-content:%s;"%(c(e["color"]),"700" if fam=="Oswald" else "700",e["size"],fam,{"Left":"flex-start","Right":"flex-end","Center":"center"}[e["align"]])
        if e.get("stroke",1)<1: st+="text-shadow:0 1px 3px rgba(0,0,0,.8);"
        h.append('<div style="%s">%s</div>'%(st,e["text"].replace("<","&lt;")))
    else: h.append('<div style="%s"></div>'%st)
h.append("</body></html>")
open(out,"w").write("".join(h))
