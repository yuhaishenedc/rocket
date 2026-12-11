#!/usr/bin/env python3
"""Real GDB DAP protocol acceptance; no canned results or model calls."""
import json, pathlib, queue, subprocess, sys, threading, time
binary=pathlib.Path(sys.argv[1]).resolve()
p=subprocess.Popen(['gdb','--interpreter=dap'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
messages=queue.Queue(); backlog=[]; sequence=0
def reader():
    try:
        while True:
            headers={}
            while True:
                line=p.stdout.readline()
                if not line: return
                if line in (b'\r\n',b'\n'): break
                key,val=line.decode().split(':',1); headers[key.lower()]=val.strip()
            messages.put(json.loads(p.stdout.read(int(headers['content-length']))))
    except Exception as e: messages.put({'reader_error':str(e)})
threading.Thread(target=reader,daemon=True).start()
threading.Thread(target=lambda: [print('GDB stderr:',x.decode().rstrip()) for x in iter(p.stderr.readline,b'')],daemon=True).start()
def send(command,arguments=None):
    global sequence
    sequence+=1
    body=json.dumps({'seq':sequence,'type':'request','command':command,'arguments':arguments or {}}).encode()
    p.stdin.write(b'Content-Length: '+str(len(body)).encode()+b'\r\n\r\n'+body);p.stdin.flush()
    return sequence
def receive(predicate):
    deadline=time.monotonic()+25
    while time.monotonic()<deadline:
        for i,m in enumerate(backlog):
            if predicate(m):return backlog.pop(i)
        try:m=messages.get(timeout=max(.01,deadline-time.monotonic()))
        except queue.Empty:break
        print(json.dumps(m,ensure_ascii=False),flush=True)
        backlog.append(m)
    raise TimeoutError('DAP response/event timeout')
def response(seq):
    r=receive(lambda m:m.get('type')=='response' and m.get('request_seq')==seq)
    assert r['success'],r
    return r.get('body',{})
def request(cmd,args=None):return response(send(cmd,args))
def event(name):return receive(lambda m:m.get('event')==name).get('body',{})
try:
    request('initialize',{'adapterID':'gdb','clientID':'offline-acceptance','linesStartAt1':True,'columnsStartAt1':True,'pathFormat':'path'})
    launch=send('launch',{'program':str(binary),'cwd':str(binary.parent),'args':[],'stopAtBeginningOfMainSubprogram':True})
    event('initialized')
    response(launch)
    initial=event('stopped')
    bps=request('setFunctionBreakpoints',{'breakpoints':[{'name':'checked_add','condition':'a == 20'}]})
    assert bps['breakpoints'][0]['verified'],bps
    request('configurationDone')
    request('continue',{'threadId':initial['threadId']})
    stopped=event('stopped');tid=stopped['threadId']
    threads=request('threads')['threads'];assert len(threads)>=2,threads
    stack=request('stackTrace',{'threadId':tid})['stackFrames'];assert len(stack)>=2
    scopes=request('scopes',{'frameId':stack[0]['id']})['scopes']
    variables=[]
    for scope in scopes:variables+=request('variables',{'variablesReference':scope['variablesReference']})['variables']
    assert {'a','b'} <= {v['name'] for v in variables},variables
    result=request('evaluate',{'expression':'a + b','frameId':stack[0]['id'],'context':'watch'})
    assert result['result']=='42',result
    request('scopes',{'frameId':stack[1]['id']})
    for cmd in ['next','stepIn','stepOut']:
        request(cmd,{'threadId':tid});event('stopped')
    request('continue',{'threadId':tid});event('terminated')
    print('PASS: GDB DAP launch, conditional breakpoint, threads, locals, watch, stack frames, next/stepIn/stepOut, continue')
finally:
    if p.poll() is None:
        try:request('disconnect',{'terminateDebuggee':True})
        except Exception:pass
        try:p.wait(timeout=5)
        except subprocess.TimeoutExpired:p.kill();p.wait()
