# 离线部署 · 数据生成工作台

适用目标为 Ubuntu 22.04、Linux x86-64（amd64）和已运行的 Docker Engine。浏览器使用系统字体，所有页面资源来自同一容器。以下命令在离线包所在目录执行。

```sh
sha256sum -c binary-data-editor-1.0-linux-amd64.tar.sha256
docker load -i binary-data-editor-1.0-linux-amd64.tar
mkdir -p "$PWD/data"
docker run -d --name binary-data-editor --restart unless-stopped \
  -p 8080:8080 -v "$PWD/data:/app/data" binary-data-editor:1.0
```

团队成员在内网浏览器打开 `http://服务器IP:8080`。若宿主机端口已占用，将映射左侧的 8080 改成空闲端口。服务供可信内网使用，能访问端口的用户均可编辑。姓名由保存者填写。

## 编辑与交付

选择页面，添加标量或数组。字段可填写含义、单位和注释，用上下按钮调整写入顺序。数组的各列分别填写列名、单位、注释和类型。在“粘贴表格”中粘贴纯数值数据，选择分隔符后核对预览，再追加或替换。行数由数据自动计算。

保存时填写更改人。不同页面可独立保存，同一页面的过期版本会提示冲突。未保存的修改保存在当前浏览器标签页中。项目设置控制全局字节序和五个页面的拼接顺序。

“导出项目”从服务器读取同一个已保存版本，显示各字段的字节偏移及长度，提供二进制和项目文本下载。所有字段紧密排列，数组先写四字节无符号行数，再按配置顺序写各列类型对应的值。列数、列类型、页面边界和字节序由项目文本描述。

## GitLab 版本管理与恢复

每次保存后，宿主机的 `data/project.yaml` 都会同步更新。该文件使用 JSON 格式书写，属于 YAML 1.2 的子集。包含页面、字段、列定义、数值、排列顺序、注释和编辑记录。将该文件提交到 GitLab 即可。恢复历史版本时，先用 `docker stop binary-data-editor` 停止服务，备份并替换 `data/project.yaml`，然后执行 `docker start binary-data-editor`。恢复文件请保持原有 JSON 语法。

## 重新制作镜像

在有 Linux amd64 Docker 引擎和基础镜像的构建机，在源码目录执行：

```sh
docker build --platform linux/amd64 -t binary-data-editor:1.0 .
docker save -o binary-data-editor-1.0-linux-amd64.tar binary-data-editor:1.0
sha256sum binary-data-editor-1.0-linux-amd64.tar > binary-data-editor-1.0-linux-amd64.tar.sha256
```

