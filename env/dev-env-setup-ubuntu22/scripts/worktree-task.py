#!/usr/bin/env python3
"""Local isolation and gates; deliberately not an invented Harness API."""
import argparse, hashlib, json, pathlib, subprocess, time
p=argparse.ArgumentParser();p.add_argument('action',choices=['prepare','gate']);p.add_argument('repository');p.add_argument('--run',required=True);p.add_argument('--task',choices=['implementer','tester'],default='implementer');p.add_argument('--timeout',type=int,default=300)
a=p.parse_args();repo=pathlib.Path(a.repository).resolve()
if not a.run.replace('-','').replace('_','').isalnum():p.error('run must be alphanumeric with dash/underscore')
def git(*args):return subprocess.check_output(['git','-C',str(repo),*args],text=True).strip()
assert pathlib.Path(git('rev-parse','--show-toplevel')).resolve()==repo,'Use the repository root'
base=git('rev-parse','HEAD');area=repo.parent/(repo.name+'-agent-runs')/a.run;area.mkdir(parents=True,exist_ok=True)
if a.action=='prepare':
    assert not git('status','--porcelain'),'Start from a clean repository'
    for task in ['implementer','tester']:
        dest=area/task; branch='agent/'+a.run+'/'+task
        if dest.exists():raise SystemExit('Existing task path retained: '+str(dest))
        subprocess.run(['git','-C',str(repo),'worktree','add','-b',branch,str(dest),base],check=True)
    (area/'run.json').write_text(json.dumps({'base':base,'repository':str(repo),'created':time.time(),'max_parallel':2,'timeout_seconds':a.timeout,'retries':0,'model_budget_usd':0,'status':'prepared; model execution not authorized by this script'},indent=2))
else:
    work=area/a.task;meta=json.loads((area/'run.json').read_text());log=area/(a.task+'-gate.log')
    def snapshot():
        result=subprocess.check_output(['git','-C',str(work),'diff','--binary',meta['base']],stderr=subprocess.STDOUT)
        untracked=subprocess.check_output(['git','-C',str(work),'ls-files','--others','--exclude-standard'],text=True)
        assert not untracked,'Untracked files must be reviewed and git add-ed before gating: '+untracked
        return result
    before=snapshot()
    with log.open('w') as f:
        for command in [['cmake','-S',str(work),'-B',str(work/'build'),'-G','Ninja','-DCMAKE_BUILD_TYPE=Debug'],['cmake','--build',str(work/'build')],['ctest','--test-dir',str(work/'build'),'--output-on-failure']]:
            f.write(json.dumps(command)+'\n');f.flush()
            subprocess.run(command,stdout=f,stderr=subprocess.STDOUT,check=True,timeout=a.timeout)
    after=snapshot();assert before==after,'Sources changed while tests ran; rerun gate'
    (area/(a.task+'.diff')).write_bytes(after)
    (area/(a.task+'-gate.json')).write_text(json.dumps({'passed':True,'base':meta['base'],'diff_sha256':hashlib.sha256(after).hexdigest(),'worktree':str(work),'human_approval':'PENDING','merge_performed':False},indent=2))
    print('Build/test passed. Review diff and approve manually. No merge, push or deletion performed.')
print(area)
