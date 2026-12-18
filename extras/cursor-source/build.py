import base64, json, os
from draw import *
home = os.path.expanduser("~")
wall = json.load(open(home + "/.config/island/colors.json"))["wallpaper"]
data = {k: {s: [draw(k, s, f, "SIZE") for f in range(FRAMES if s == "busy" else 1)] for s in STATES} for k, *_ in STYLES}
hots = {k: {s: hot(k, s) for s in STATES} for k, *_ in STYLES}
label = dict(link="Link", text="Text", busy="Busy", move="Move", resize="Resize")
bands = "".join(f'''
<section class="band" data-k="{k}" aria-label="{n}">
  <div class="hero" data-s="arrow"><img alt="" data-s="arrow"></div>
  <div class="who"><h2><kbd>{i}</kbd>{n}</h2><p>{d}</p><button type="button" data-s="link">Use on the whole page</button></div>
  <div class="zones">{"".join(f'<div class="zone" data-s="{s}"><img alt="" data-s="{s}"><span>{label[s]}</span></div>' for s in label)}</div>
</section>''' for i, (k, n, d, _) in enumerate(STYLES, 1))
open("index.html", "w").write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Banana cursors</title>
<style>
:root {{ --bg:{C["bg"]}; --line:{C["raised"]}; --fg:{C["fg"]}; --dim:#acb1c3; --accent:{C["accent"]}; --ink:{C["ink"]}; --hover:#252b40 }}
[data-bg=paper] {{ --bg:#f4f2ee; --line:#d9d5cc; --fg:#23262f; --dim:#5b5f6c; --hover:#eae6de }}
[data-bg=wall] {{ --line:#ffffff30; --dim:#e2e4ec; --hover:#1c213360 }}
* {{ box-sizing:border-box }}
html {{ background:var(--bg) }}
body {{ margin:0; color:var(--fg); font:16px/1.5 system-ui,sans-serif; background:var(--bg); min-height:100vh }}
[data-bg=wall] body {{ background:linear-gradient(#1c2133b8,#1c2133b8), url("file://{wall}") center/cover fixed }}
header {{ display:flex; flex-wrap:wrap; gap:16px 32px; align-items:end; justify-content:space-between; padding:36px clamp(20px,5vw,72px) 24px }}
h1 {{ font-size:34px; line-height:1.15; margin:0 0 6px; letter-spacing:-.02em; text-wrap:balance }}
header p {{ margin:0; color:var(--dim); max-width:60ch }}
.sets {{ display:flex; flex-wrap:wrap; gap:12px 24px }}
fieldset {{ border:0; padding:0; margin:0; display:flex; align-items:center; gap:4px }}
legend {{ float:left; color:var(--dim); margin-right:8px; font-size:14px }}
button {{ font:inherit; font-size:14px; color:var(--fg); background:none; border:1px solid var(--line); border-radius:9px; padding:6px 12px; cursor:inherit }}
button:hover {{ border-color:var(--accent) }}
button:focus-visible {{ outline:2px solid var(--accent); outline-offset:2px }}
button[aria-pressed=true] {{ background:var(--accent); border-color:var(--accent); color:var(--ink) }}
.band {{ display:grid; grid-template-columns:150px minmax(220px,1fr) minmax(0,600px); gap:32px; align-items:center; padding:18px clamp(20px,5vw,72px); border-top:1px solid var(--line) }}
.band:hover, .band.on {{ background:var(--hover) }}
.hero img {{ width:132px; height:132px; display:block }}
h2 {{ font-size:24px; line-height:1.2; margin:0; display:flex; align-items:center; gap:10px }}
kbd {{ font:600 13px/1 ui-monospace,monospace; color:var(--dim); border:1px solid var(--line); border-radius:6px; padding:4px 7px }}
.who p {{ margin:6px 0 12px; color:var(--dim); max-width:36ch }}
.zones {{ display:grid; grid-template-columns:repeat(5,1fr); align-self:stretch }}
.zone {{ display:flex; flex-direction:column; align-items:center; justify-content:center; gap:8px; min-height:120px; border-radius:14px; font-size:14px; color:var(--dim); user-select:none }}
.zone:hover {{ box-shadow:inset 0 0 0 1px var(--accent); color:var(--fg) }}
.zone img {{ width:52px; height:52px }}
footer {{ position:sticky; bottom:0; background:var(--accent); color:var(--ink); padding:12px clamp(20px,5vw,72px); font-weight:600 }}
@media (max-width:980px) {{ .band {{ grid-template-columns:110px 1fr; gap:16px 24px }} .hero img {{ width:100px; height:100px }} .zones {{ grid-column:1/-1 }} .zone {{ min-height:92px }} }}
</style></head><body>
<header><div><h1>Go bananas</h1><p>Move your mouse over a row and the real cursor changes. Hover over Link, Text, Busy, Move and Resize to try each one.</p></div>
<div class="sets">
<fieldset id="size"><legend>Size</legend><button data-v="26">Small</button><button data-v="32">Medium</button><button data-v="44">Large</button></fieldset>
<fieldset id="back"><legend>Background</legend><button data-v="night">Dark</button><button data-v="paper">Light</button><button data-v="wall">Wallpaper</button></fieldset>
</div></header>
<main>{bands}</main>
<footer role="status" hidden></footer>
<script>
const D={json.dumps(data)}, H={json.dumps(hots)}, N={json.dumps({k: n for k, n, *_ in STYLES})}, keys=Object.keys(D)
const q=(s,e=document)=>[...e.querySelectorAll(s)]
let size=32, worn=null, at=null, frame=0
const uri=(k,s,f,z)=>"data:image/svg+xml,"+encodeURIComponent(D[k][s][f%D[k][s].length].replaceAll('"SIZE"','"'+z+'"'))
const cur=(k,s,f=0)=>{{const h=H[k][s].map(v=>Math.round(v*size/64));return `url("${{uri(k,s,f,size)}}") ${{h[0]}} ${{h[1]}}, auto`}}
function dress(){{ q(".band").forEach(b=>{{const k=worn||b.dataset.k; b.style.cursor=cur(k,"arrow"); q(".zone,.who button",b).forEach(z=>z.style.cursor=cur(k,z.dataset.s)); b.classList.toggle("on",worn===b.dataset.k)
    const u=b.querySelector("button"); u.textContent=worn===b.dataset.k?"Stop using it everywhere":"Use on the whole page" }})
  document.documentElement.style.cursor=worn?cur(worn,"arrow"):""; q("header button").forEach(b=>b.style.cursor=worn?cur(worn,"link"):"")
  const f=q("footer")[0]; f.hidden=!worn; f.textContent=worn?`Trying ${{N[worn]}}. Like it? Tell Claude “${{N[worn]}}”. Press Esc to go back to all three.`:"" }}
q(".band").forEach(b=>{{ const k=b.dataset.k; q("img",b).forEach(i=>i.src=uri(k,i.dataset.s,0,i.closest(".hero")?132:52))
  b.querySelector("button").onclick=()=>{{worn=worn===k?null:k;dress()}}
  const z=b.querySelector(".zone[data-s=busy]"); z.onmouseenter=()=>at=z; z.onmouseleave=()=>at=null }})
// CSS cursors cannot animate, so the busy one is swapped by hand while the mouse is over it
const busy=q(".zone[data-s=busy] img"), calm=matchMedia("(prefers-reduced-motion: reduce)").matches
const seen=new Set; const io=new IntersectionObserver(es=>es.forEach(e=>e.isIntersecting?seen.add(e.target):seen.delete(e.target))); busy.forEach(i=>io.observe(i))
if(!calm) setInterval(()=>{{frame++; seen.forEach(i=>i.src=uri(i.closest(".band").dataset.k,"busy",frame,52)); if(at) at.style.cursor=cur(worn||at.closest(".band").dataset.k,"busy",frame)}},70)
function pick(id,fn,first){{const bs=q("#"+id+" button"); const set=v=>{{bs.forEach(b=>b.setAttribute("aria-pressed",b.dataset.v===v));fn(v);dress()}}; bs.forEach(b=>b.onclick=()=>set(b.dataset.v)); set(first)}}
pick("size",v=>size=+v,"32"); pick("back",v=>document.documentElement.dataset.bg=v,new URLSearchParams(location.search).get("bg")||"night")
addEventListener("keydown",e=>{{ if(e.ctrlKey||e.altKey||e.metaKey) return; if(e.key==="Escape") worn=null; else if(keys[e.key-1]) worn=worn===keys[e.key-1]?null:keys[e.key-1]; else return; dress() }})
</script></body></html>''')
