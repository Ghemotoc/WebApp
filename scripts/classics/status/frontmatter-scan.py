# -*- coding: utf-8 -*-
# Front-matter left-overs: books with _cut_words > 0 whose first chapter opens (first 150 words) with
# a signature line in capitals, an editor's or publisher's name, a date line, or the title printed twice.
import gzip,json,glob,os,re,unicodedata,csv,sys
B=os.path.expanduser('~/Ghemotoc/classics-bulk-dec/content/classics/bulk-2026-11/')
files=sorted(glob.glob(B+'works-*.jsonl.gz'),key=os.path.getmtime)
latest={}
for f in files:
    pk=os.path.basename(f)[6:-9]
    try:
        for l in gzip.open(f,'rt',encoding='utf-8'):
            try: w=json.loads(l)
            except Exception: continue
            if 'id' not in w or not w.get('chapters'): continue
            if (w.get('_cut_words') or 0)<=0: continue
            latest[w['id']]=(pk,w)
    except Exception as e: print('skip',f,e,file=sys.stderr)
def n(s):
    s=unicodedata.normalize('NFKC',s or '').casefold()
    return re.sub(r"[’‘`´]","'",s)
ED=re.compile(r"\b(editor|edited by|éditeur|editeur|herausgeber|hrsg|publisher|published by|imprimerie|printed by|libraire|verlag|tipografia|tipografía|editora|editorial|uitgever|förlag|transcriber|produced by)\b",re.I)
SIG=re.compile(r"(?:^|[.!?»”\"*)\]]\s+|\n)\s*((?:[A-ZÀ-Ý][a-zà-ÿ]+\.?\s+){1,3}[A-ZÀ-Ý]{3,}[A-ZÀ-Ý-]*\.)(?=\s|$)")
DATE=re.compile(r"^\W*([A-ZÀ-Ý][\w' .-]{0,30},\s*)?(le\s+)?(\d{1,2}(er)?\s+)?([a-zA-Zéû]+\.?\s+)?(1[5-9]\d\d|20[0-2]\d)\W*$")
out=csv.writer(open(sys.argv[1],'w',encoding='utf-8',newline=''),delimiter='\t',lineterminator='\n')
out.writerow(['pack','id','title','language','cut_words','flags','first 150 words'])
hits=0
for i,(pk,w) in latest.items():
    b=w['chapters'][0].get('body') or ''
    words=b.split(); head=' '.join(words[:150]); hb=' '.join(b.split(' ')[:400])
    lines=[x.strip(' *_#') for x in b.split('\n') if x.strip(' *_#')][:6]
    flags=[]
    t=n(w.get('title','')).strip(' .'); tw=re.split(r'[:(]',t)[0].strip(' .')
    if len(tw)>2 and len(lines)>=2 and n(lines[0]).strip(' .').startswith(tw) and n(lines[1]).strip(' .').startswith(tw): flags.append('title printed twice')
    m=SIG.search(' '.join(b.split('\n')[:40])[:1500])
    if m and len(head.split(m.group(1).split()[-1])[0].split())<150: flags.append('signature: '+m.group(1))
    for ln in lines[:5]:
        if len(ln)<=50 and DATE.match(ln) and not re.fullmatch(r"\W*\d{4}\W*",ln) or re.fullmatch(r"\W*(1[5-9]\d\d|20[0-2]\d)\.?\W*",ln): flags.append('date line: '+ln[:50])
    e=ED.search(head)
    if e: flags.append('editor/publisher word: '+e.group(0))
    if flags:
        hits+=1; out.writerow([pk,i,w.get('title',''),w.get('language',''),w.get('_cut_words'),' | '.join(dict.fromkeys(flags)),head.replace('\t',' ').replace('\n',' / ')])
print('books with cut front matter',len(latest),'flagged',hits)
