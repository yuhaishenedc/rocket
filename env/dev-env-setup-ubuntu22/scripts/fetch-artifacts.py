import json, pathlib, urllib.request, concurrent.futures, hashlib
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'payload'/'downloads';out.mkdir(parents=True,exist_ok=True)
meta=root/'docs'/'upstream'
jobs=[]
for repo,match in [('neovim__neovim',lambda n:n=='nvim-linux-x86_64.tar.gz'),('jesseduffield__lazygit',lambda n:'linux_x86_64.tar.gz' in n.lower() or 'checksums' in n.lower())]:
    data=json.loads((meta/(repo+'-release.json')).read_text())
    for a in data['assets']:
        if match(a['name']): jobs.append((a['name'],a['browser_download_url']))
nodes=json.loads((meta/'node-index.json').read_text())
node=next(n for n in nodes if n['lts'] and n['version'].startswith('v24.'))
for n in ['node-'+node['version']+'-linux-x64.tar.xz','SHASUMS256.txt']:
    jobs.append((n,'https://nodejs.org/dist/'+node['version']+'/'+n))
sources=json.loads((root/'docs'/'sources.json').read_text())
for repo in ['LazyVim/starter','deepseek-ai/deepseek-harness']:
    sha=next(r['commit'] for r in sources if r['repository']==repo)
    jobs.append((repo.replace('/','__')+'.tar.gz','https://codeload.github.com/'+repo+'/tar.gz/'+sha))
def fetch(job):
    name,url=job;dest=out/name
    if not dest.exists():
        with urllib.request.urlopen(url,timeout=120) as r, (out/(name+'.partial')).open('wb') as f:
            while chunk:=r.read(1024*1024):f.write(chunk)
        (out/(name+'.partial')).rename(dest)
    return {'file':name,'url':url,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'bytes':dest.stat().st_size}
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    results=list(pool.map(fetch,jobs))
(root/'docs'/'artifact-sources.json').write_text(json.dumps(results,indent=2))
print(json.dumps(results,indent=2))
