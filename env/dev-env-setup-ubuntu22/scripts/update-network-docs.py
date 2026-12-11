from pathlib import Path
r=Path(__file__).resolve().parents[1]
p=r/'README.md';s=p.read_text();start=s.index('Windows 另一终端建立隧道');end=s.index('本包默认 `read-only`',start)
s=s[:start]+'''默认监听虚拟机第一块网卡的 IP，端口 **8080**。Windows 浏览器直接访问启动时打印的完整链接，例如 `http://192.168.1.50:8080/?token=...`；首次认证需要 token，不要分享该链接。
多网卡时显式选择可从 Windows 到达的 IP：

```bash
DSH_HOST=192.168.1.50 DSH_PORT=8080 bash ~/.local/share/cpp-dev/scripts/start-harness.sh ~/cpp-demo
```

官方 CLI 要求具体网卡 IP，不接受 `0.0.0.0` 通配地址。VM 应使用可达的桥接/Host-only 网络；NAT 模式需在虚拟化软件配置 TCP 8080 到虚拟机 8080 的端口转发。
若 UFW 已启用，可由管理员限定客户端 IP 放行：`sudo ufw allow from <Windows-IP> to any port 8080 proto tcp`。安装器不会自动修改防火墙。
HTTP 直连适用于可信局域网；跨不可信网络应使用 TLS（官方 `--tls-cert/--tls-key`）或 SSH 隧道。恢复 loopback 可设置 `DSH_HOST=127.0.0.1`。
已有旧版本的用户无需重装工具：备份已安装的 `scripts/start-harness.sh`，再将新包同名脚本复制过去。旧安装器的同包判断仅针对 payload，因此仅重跑 install.sh 不会更新此脚本。

''' + s[end:];p.write_text(s)
for name in ['docs/architecture.md','docs/security.md']:
 p=r/name;s=p.read_text();s=s.replace('loopback + SSH tunnel','VM interface IP:8080 + token authentication').replace('Web 只绑定 127.0.0.1。SSH 转发后用终端打印的含一次认证参数的链接','Web 默认绑定网卡 IP:8080。可信局域网内用终端打印的含认证参数的链接');p.write_text(s)
p=r/'docs/verification-report.md';s=p.read_text();s+='\n## 8080 直连调整\n\n按用户后续要求，启动脚本默认选择第一块网卡 IP，端口 8080；支持 DSH_HOST 显式选择，保留 token 认证。前述 loopback 记录为原版本验收。直连测试记录另见 logs/harness-direct-test.txt；目标 VM 的网络模式和防火墙需部署时配置。\n';p.write_text(s)
# Reuse the real authentication test against the builder interface, recording separately.
p=r/'scripts/test-web.py';s=p.read_text();s=s.replace("log=home/'startup.log'", "host=os.environ.get('TEST_HOST','127.0.0.1'); port=os.environ.get('TEST_PORT','3088')\nbase=f'http://{host}:{port}/'\nlog=home/'startup.log'")
s=s.replace("'--host','127.0.0.1','--port','3088'", "'--host',host,'--port',port").replace("r'http://127\\.0\\.0\\.1:3088/\\?token=[^\\s]+'", "re.escape(base)+r'\\?token=[^\\s]+'").replace("else 'http://127.0.0.1:3088/'", "else base").replace("'/bundle/docs/logs/harness-web.log'", "'/bundle/docs/logs/harness-direct-web.log'").replace('loopback, no model credentials','configured interface, no model credentials');p.write_text(s)
