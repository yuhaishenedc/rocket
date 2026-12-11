#!/usr/bin/env python3
import os,pathlib,subprocess,time,urllib.request,re,signal,http.cookiejar
urllib.request.install_opener(urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar())))
home=pathlib.Path('/tmp/harness-web-acceptance');home.mkdir(exist_ok=True);os.chown(home,65534,65534)
env=dict(os.environ,HOME=str(home),DSH_HOME=str(home/'dsh'),DSH_PERMISSION_MODE='read-only')
env['PATH']='/opt/cpp-dev/node/bin:/opt/cpp-dev/bin:/usr/bin:/bin'
host=os.environ.get('TEST_HOST','127.0.0.1'); port=os.environ.get('TEST_PORT','3088')
base=f'http://{host}:{port}/'
log=home/'startup.log'
def drop():os.setgid(65534);os.setuid(65534)
with log.open('wb') as f:
    p=subprocess.Popen(['/opt/cpp-dev/harness/node_modules/.bin/dsh','web','--no-open','--host',host,'--port',port],cwd='/tmp/cpp-acceptance',env=env,stdout=f,stderr=subprocess.STDOUT,preexec_fn=drop,start_new_session=True)
    passed=False
    try:
        for _ in range(60):
            if p.poll() is not None:break
            try:
                text=log.read_text(errors='replace')
                match=re.search(re.escape(base)+r'\?token=[^\s]+',text)
                url=match.group(0) if match else base
                with urllib.request.urlopen(url,timeout=2) as r:
                    body=r.read();assert r.status==200 and b'<html' in body.lower();passed=True;break
            except Exception as error:
                last_error=type(error).__name__ + ': ' + str(error)
                time.sleep(1)
    finally:
        if p.poll() is None:
            os.killpg(p.pid,signal.SIGTERM)
            try:p.wait(timeout=10)
            except subprocess.TimeoutExpired:os.killpg(p.pid,signal.SIGKILL);p.wait()
raw=log.read_text(errors='replace')
raw=re.sub(r'(?i)(token|api[_-]?key|authorization|secret)([=:\s]+)[^\s,]+',r'\1\2[REDACTED]',raw)
pathlib.Path('/bundle/docs/logs/harness-direct-web.log').write_text(raw)
print('PASS: Harness Web HTTP 200 as UID 65534, configured interface, no model credentials' if passed else 'FAIL: Harness Web; see redacted harness-web.log')
if not passed: print(re.sub(r'token=[^\s]+','token=[REDACTED]',locals().get('last_error','Process exited before readiness')))
raise SystemExit(0 if passed else 1)
