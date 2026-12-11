import json, pathlib, urllib.request, concurrent.futures
ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs' / 'upstream'
OUT.mkdir(parents=True, exist_ok=True)
repos = ['neovim/neovim','LazyVim/LazyVim','LazyVim/starter','folke/lazy.nvim','mfussenegger/nvim-dap','rcarriga/nvim-dap-ui','tmux/tmux','jesseduffield/lazygit','lewis6991/gitsigns.nvim','deepseek-ai/deepseek-harness']
def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent':'offline-dev-env-builder'}),timeout=45) as r: return r.read()
def fetch(repo):
    result={'repository':repo,'url':'https://github.com/'+repo,'queried_date':'2026-11-14'}
    for suffix, key in [('', 'repo'),('/releases/latest','release'),('/commits?per_page=1','commit')]:
        try:
            raw=get('https://api.github.com/repos/'+repo+suffix)
            (OUT/(repo.replace('/','__')+'-'+key+'.json')).write_bytes(raw)
            data=json.loads(raw)
            if key=='repo': result.update({k:data.get(k) for k in ['stargazers_count','forks_count','pushed_at','open_issues_count','archived','default_branch']})
            if key=='release': result['release']=data.get('tag_name');result['published_at']=data.get('published_at')
            if key=='commit': result['commit']=data[0]['sha']
        except Exception as e: result[key+'_error']=str(e)
    return result
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool: results=list(pool.map(fetch,repos))
(ROOT/'docs'/'sources.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
for r in results: print(json.dumps(r))
for name,url in {'npm-dsh':'https://registry.npmjs.org/@deepseek-ai%2fdsh/latest','node-index':'https://nodejs.org/dist/index.json','ubuntu-SHA256SUMS':'https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/SHA256SUMS'}.items():
    try: (OUT/(name+'.json' if name!='ubuntu-SHA256SUMS' else name)).write_bytes(get(url))
    except Exception as e: print(name,str(e))
