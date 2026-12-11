**不需要重新打镜像，通常也不用改 `compose.yaml`。** 你需要在 Harness 中配置“内网 API 地址 + API Key + 实际模型名称”。目前的 Docker 配置已经把这些设置持久化到 `harness-state` 卷。

建议按下面步骤操作。

**1. 先向内网服务管理员确认三项信息**

| 信息 | 示例，仅用于说明 |
|---|---|
| API Base URL | `http://10.10.10.20:8000/v1` |
| API 协议 | OpenAI Chat Completions 兼容协议 |
| 模型 ID | `deepseek-v3`，以服务实际提供的名称为准 |

还需要你已有的 API Key。**不要把真实 Key 发到聊天里。**

注意：内网部署的 DeepSeek 不一定使用 `deepseek-chat` 这个模型名，也不一定支持所有 DeepSeek 官方接口。

**2. 在容器中检查内网地址是否可达**

在 Ubuntu 虚拟机的 `Ubuntu22-Docker` 目录执行，替换成你的真实地址：

```bash
sudo docker compose exec harness \
  curl -sS --connect-timeout 5 --max-time 10 \
  -o /dev/null -w 'HTTP %{http_code}\n' \
  http://10.10.10.20:8000/v1/models
```

判断结果：

- **200**：地址可达，模型列表接口允许无认证访问。
- **401/403**：已连接到 HTTP 服务，但需要认证或权限。
- **404**：服务可达，路径不正确或未提供模型列表接口。
- **超时 / Connection refused**：先检查地址、端口、路由、防火墙或服务监听配置。

这里不带 Key，只检查基本连通性。**容器中的 `127.0.0.1` 指向容器自己**，不要用它填写另一台内网模型服务器的地址。

**3. 在 Harness 页面添加自定义模型服务**

打开：

```text
http://虚拟机IP:8080/?token=启动日志中的令牌
```

进入：

```text
Settings → Models → Add model provider → Custom model API
```

填写：

| 配置项 | 填写方式 |
|---|---|
| Provider ID | 自定义小写标识，例如 `deepseek-internal` |
| Display name | 例如“内网 DeepSeek” |
| Base URL | 管理员提供的 API 根地址 |
| API protocol | 如果服务兼容 Chat Completions，选择 **OpenAI Chat Completions** |
| API Key | 你的内网服务 Key |
| Model ID | 服务端实际部署的模型 ID |

例如实际请求接口是：

```text
http://10.10.10.20:8000/v1/chat/completions
```

那么 Base URL 通常填写：

```text
http://10.10.10.20:8000/v1
```

**不要把 `/chat/completions` 填进 Base URL。** 如果服务使用其他路径或协议，以管理员提供的接口规范为准。

可以点击 **Fetch available models** 获取模型列表；如果服务没有列表接口，手动输入模型 ID 即可。官方文档明确支持通过 Custom model API 接入自建服务和公司网关。[模型配置说明](https://github.com/deepseek-ai/deepseek-harness/blob/master/docs/user/guide/providers.md)

**4. 保存并新建会话测试**

保存配置，在新会话的模型选择器中选择“内网 DeepSeek”和对应模型，先发送：

```text
请只回复“连接成功”，不要运行命令或修改文件。
```

成功后，再选择 `/workspace/demo` 测试只读代码分析。

模型配置变更通常在下一次请求生效，无需重启容器。建议使用新会话，避免旧会话继续沿用原模型配置。

**5. 当前 Docker 已经支持配置持久化**

你的 Compose 中已有：

```yaml
environment:
  DSH_HOME: /home/dev/harness-state

volumes:
  - harness-state:/home/dev/harness-state
```

因此通过 UI 保存的凭据和配置会保留在命名卷中。正常执行：

```bash
sudo docker compose restart harness
```

或：

```bash
sudo docker compose down
sudo docker compose up -d
```

不会删除这个卷。**不要执行 `docker compose down -v`。**

不建议直接把 Key 写进 `compose.yaml`，也不要只添加一个未经确认的 `DEEPSEEK_API_KEY` 环境变量就认为完成配置：内网地址、协议和模型 ID 同样必须正确。

如果内网地址使用自签名 HTTPS 证书、特殊认证头，或模型请求返回参数不兼容错误，还需要针对服务补充配置。可以提供**脱敏后的 Base URL 格式、协议、模型 ID 和错误信息**，无需提供真实 Key。