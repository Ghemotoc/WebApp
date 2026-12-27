# -*- coding: utf-8 -*-
# Large cuts: every book (newest pack row per id) whose cut is over 10% of its source's words or over
# 10,000 words; aligns the pack text along the source (6-word anchors) and lists each cut part.
import sys,os,glob,gzip,json,re,bisect,csv,collections
OUT=os.path.abspath(sys.argv[1]); D=os.path.expanduser('~/Ghemotoc/classics-bulk-dec/scripts/classics/dec-load'); sys.path.insert(0,D); os.chdir(D)
import check
W=os.path.expanduser('~/Ghemotoc/dec-raw')
B=os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/')
latest={}
for f in sorted(glob.glob(B+'works-*.jsonl.gz'),key=os.path.getmtime):
    pk=os.path.basename(f)[6:-9]
    for l in gzip.open(f,'rt',encoding='utf-8'):
        try: w=json.loads(l)
        except Exception: continue
        if 'id' in w and w.get('chapters') and (w.get('_cut_words') or 0)>0: latest[w['id']]=(pk,w)
files={}
for p in glob.glob(W+'/**/*.json',recursive=True):
    b=os.path.basename(p)[:-5]
    if b in latest and ('/works/' in p or '/work/' in p) and '/backup' not in p and '/left-out/' not in p:
        files.setdefault(b,p)
out=csv.writer(open(OUT,'w',encoding='utf-8',newline=''),delimiter='\t',lineterminator='\n')
out.writerow(['pack','id','title','language','cut words (pack)','source words (now)','cut share %','part','part words','part starts at source word','first 40 words','last 40 words','note'])
K=6; n=0; noted=collections.Counter()
for i,(pk,w) in latest.items():
    cut=w['_cut_words']; pw=sum(len((c.get('body') or '').split()) for c in w['chapters']); src_est=pw+cut
    if not (cut>10000 or cut>0.10*src_est): continue
    n+=1; wf=files.get(i)
    if not wf:
        out.writerow([pk,i,w.get('title'),w.get('language'),cut,'','%.1f'%(100*cut/src_est),'','','','','','work file not found: cut parts not listed']); noted['no work file']+=1; continue
    try:
        work=json.load(open(wf,encoding='utf-8')); work=dict(work,chapters=w['chapters'])
        bodies=[re.sub(r"(?m)^### .*$","",c.get('body') or '') for c in w['chapters']]
        scanned=any(s[0] in ('ia','gallica') for s in work.get('_source',[]))
        pkw=(check.scan_words if scanned else check.words)(' '.join(bodies)); src=check.source_words(W,work)
        if work.get('language') in check.UNSPACED: pkw,src=check.by_character(pkw),check.by_character(src)
    except Exception as e:
        out.writerow([pk,i,w.get('title'),w.get('language'),cut,'','%.1f'%(100*cut/src_est),'','','','','','source not readable: '+str(e)[:80]]); noted['source error']+=1; continue
    have=set(tuple(pkw[q:q+K]) for q in range(len(pkw)-K+1))
    cov=[False]*len(src)
    for q in range(len(src)-K+1):
        if tuple(src[q:q+K]) in have:
            for r in range(q,q+K): cov[r]=True
    gaps=[]; q=0
    while q<len(src):
        if cov[q]: q+=1; continue
        r=q
        while r<len(src) and not cov[r]: r+=1
        gaps.append((q,r)); q=r
    parts=[(x,y) for x,y in gaps if y-x>=20]
    share=100*cut/max(1,len(src))
    if not parts: out.writerow([pk,i,w.get('title'),w.get('language'),cut,len(src),'%.1f'%share,'','','','','','no cut part of 20 words or more found']); continue
    for k,(x,y) in enumerate(parts,1):
        out.writerow([pk,i,w.get('title'),w.get('language'),cut,len(src),'%.1f'%share,k,y-x,x,' '.join(src[x:x+40]),' '.join(src[max(x,y-40):y]),''])
print('books over the line',n,dict(noted))
