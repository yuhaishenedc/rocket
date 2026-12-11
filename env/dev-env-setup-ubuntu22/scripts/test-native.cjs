const pty = require('/opt/cpp-dev/harness/node_modules/node-pty');
const p = pty.spawn('/bin/bash', ['-lc', 'printf native-pty-ok'], { cwd: '/tmp', env: {PATH:'/usr/bin:/bin', TERM:'xterm-256color'} });
let result = '';
p.onData(data => result += data);
p.onExit(e => { if (e.exitCode !== 0 || !result.includes('native-pty-ok')) process.exit(1); console.log('PASS: native PTY spawns shell'); });
setTimeout(() => { p.kill(); process.exit(1); }, 10000).unref();
