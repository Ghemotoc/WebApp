# খুকুমণির ছড়া as a whole book: scan pages 23-256 in page order (the rhyme pages leave out 13 scan pages, among them
# the closing rhyme ফুরুলো), split at each rhyme's title. Uses build.py's cleaning.
import json, re
src = open('build.py').read().split('order = sorted')[0]; exec(src)
TITLE = re.compile(r"\{\{\s*(?:C|c|কেন্দ্র|center)\s*\|\s*\{\{\s*(?:x-larger|larger|xx-larger|xxx-larger)\s*\|\s*(?:''')?\s*([^{}|]+?)\s*(?:''')?\s*\}\}\s*\}\}")
raw = '\n'.join(re.sub(r'<section[^>]*/>', '', body(n)) for n in range(23, 257) if body(n) is not None)
raw = raw.replace('{{C|{{xxxx-larger|খুকুমণির ছড়া}}}}', '')
raw = TITLE.sub(lambda m: '\n§§' + m.group(1).replace("'''", '').strip() + '\n', raw)
txt = clean(raw)
parts = re.split(r'(?m)^§§(.+)$', txt)
lead = parts[0].strip(); rh = []
for i in range(1, len(parts), 2):
    t, b = parts[i].strip(), parts[i+1].strip()
    if re.fullmatch(r'[⁕*\s]+', t):  # a star separator, not a title: what follows belongs to the rhyme before it
        if b: rh[-1] = (rh[-1][0], (rh[-1][1] + '\n\n' + b).strip())
        continue
    rh.append((t, b))
print('before first title:', repr(lead[:200])); print(len(rh), 'rhymes,', sum(len(b) for _, b in rh), 'characters')
empty = [t for t, b in rh if not b]; print('empty', empty[:10])
left = [t for t, b in rh if re.search(r'\{\{|\}\}|\[\[|<|§', b)]; print('markup left in', left[:10])
json.dump(rh, open('book.json', 'w'), ensure_ascii=False, indent=1)
for t, b in rh[:3] + rh[-3:]: print(t, '|', repr(b[:120]))
