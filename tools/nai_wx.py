"""python nai2.py <pid> <n> [--start k] [--cap 2500]  V5 + precise refs, n single-sample candidates -> cand/<pid>_<k>.png
Logs balance before/after to logs/anlas.log. Stops if cumulative spend vs START would exceed cap."""
import asyncio, base64, io, json, sys, time
from nai_login import make_client  # 저장소에 없는 각자의 파일: 로그인된 NovelAI 클라이언트를 돌려준다
from novelai_image_mcp.nai.models import GenerationRequest, CharacterPrompt, PreciseReference
from novelai_image_mcp.nai.constants import Model, Action
a=sys.argv[1:]
def opt(n,d): return a[a.index(n)+1] if n in a else d
pid,n=a[0],int(a[1]); start=int(opt("--start","0")); cap=int(opt("--cap","200"))
J=json.load(open("wx_jobs.json",encoding="utf-8")); job=J["jobs"][pid]
W,H={"P":(832,1216),"L":(1216,832),"S":(1024,1024),"W":(1472,704),"H":(1344,768)}[job["size"]]
def b64(p): return base64.b64encode(open(p,"rb").read()).decode()
async def bal(c):
    d=await c.get_subscription(); t=d.get("trainingStepsLeft") or {}
    return t.get("fixedTrainingStepsLeft",0)+t.get("purchasedTrainingSteps",0)
async def main():
    c=make_client()
    try:
        b0=await bal(c); START=b0
        refs=tuple(PreciseReference(image=b64(f"../source_art/{r['n']}.png"),kind=r.get("k","character&style"),strength=float(r.get("s",0.8))) for r in job.get("refs",[]))
        chars=tuple(CharacterPrompt(prompt=ch["p"],negative_prompt=ch.get("n",""),x=ch["x"],y=ch["y"]) for ch in job.get("chars",[]))
        for i in range(start,start+n):
            b=await bal(c)
            if START-b+5*len(refs)+25>cap: print("CAP STOP",START-b); break
            kw=dict(prompt=job["prompt"]+", "+J["style"],negative_prompt=J["neg"]+", "+job.get("neg",""),model=Model.V5,width=W,height=H,
                    steps=28,scale=float(job.get("scale",5.0)),seed=job.get("seed",100)*10+i,character_prompts=chars,use_coords=bool(chars),precise_references=refs)
            if job.get("src"):
                kw.update(action=Action.IMG2IMG,image=b64(job["src"]),strength=float(job.get("strength",0.6)),noise=0.0)
            req=GenerationRequest(**kw)
            for t in range(3):
                try:
                    imgs=await c.generate(req); break
                except Exception as e:
                    print("retry",type(e).__name__,str(e)[:120]); time.sleep(5)
            else: continue
            open(f"cand/{pid}_{i}.png","wb").write(imgs[0].data)
            print(f"{pid}_{i} est={req.estimate_anlas_cost(opus=True)}",flush=True)
        b1=await bal(c)
        line=f"{time.strftime('%H:%M:%S')} {pid} n={n} refs={len(refs)} before={b0} after={b1} spent={b0-b1} cum={START-b1}"
        print(line); open("logs/anlas.log","a").write(line+"\n")
    finally: await c.aclose()
asyncio.run(main())
