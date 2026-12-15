# images

团队公共容器镜像，发布到 GitHub Container Registry（公开，任何人可匿名拉取）。

镜像地址形如：

```
ghcr.io/cloud-9502/<镜像名>:<tag>
```

## 约定（适用于大镜像，20GB+）

团队镜像普遍很大（压缩后 ~11GB，解压后 26GB 级），**默认不走 CI 构建**：

- GitHub 托管 runner 只有约 14GB 空闲磁盘、最长 6 小时、上传带宽有限，构建/推送 20GB+ 镜像不现实
- 部分镜像依赖内部基础镜像/内部源，公共 runner 也拉不到
- workflow 的 matrix **只放小镜像**（< 1GB，现有 `hello` 用于自检）
- 大镜像在**本机或构建机上手动构建 + 手动推送**
- 手动推送时镜像里必须带 OCI 标签 `org.opencontainers.image.source`，否则 GitHub 不会把包关联到本仓库

## 拉取

公共包匿名即可拉取，**不需要登录**，也不需要 `docker login`：

```bash
docker pull ghcr.io/cloud-9502/hello:latest
docker run --rm ghcr.io/cloud-9502/hello:latest
```

大镜像示例：

```bash
docker pull ghcr.io/cloud-9502/deepseek-v4.1-flash-lora-sft-csa2-ascend-fused:0.1.5-ubuntu22.04-x86_64-ms-swift10501-megatron-core0.19.0-ascend-a2-20261106
```

### 拉大镜像前

1. **先看磁盘**：镜像压缩约 11GB，解压后 26GB，Docker 数据目录至少留 40–60GB（`df -h /var/lib/docker`）
2. **网络**：国内直连 ghcr.io 慢且容易断，建议二选一
   - 给 Docker daemon 配代理：`/etc/systemd/system/docker.service.d/proxy.conf` 中设置 `HTTP_PROXY`/`HTTPS_PROXY`，重启 Docker
   - 或内网起 pull-through cache，团队共用一份：

     ```bash
     docker run -d --name ghcr-cache -p 5000:5000 \
       -v /data/ghcr-cache:/var/lib/registry \
       -e REGISTRY_PROXY_REMOTEURL=https://ghcr.io \
       registry:2
     # 拉取时改走缓存：
     docker pull <cache-host>:5000/cloud-9502/<镜像>:<tag>
     ```

3. **断了就重跑**：Docker 会复用已下载完成的层；再跑一次 `docker pull` 从剩余层继续，不要删掉本地缓存
4. **一次只拉一个**：大镜像并发拉取会互相抢带宽，容易全部超时
5. 生产环境锁 digest：

   ```bash
   docker pull ghcr.io/cloud-9502/<镜像>@sha256:<digest>
   ```

## 推送

### 1. 大镜像（默认方式，本机/构建机手动推）

前提：自己是 `cloud-9502` 组织成员，且对 `images` 仓库有 Write 权限。

**Dockerfile 必须带 source 标签**（否则包不会关联到本仓库）：

```dockerfile
LABEL org.opencontainers.image.source="https://github.com/cloud-9502/images"
LABEL org.opencontainers.image.description="<说明>"
LABEL org.opencontainers.image.version="<版本>"
```

**认证**：生成 classic PAT 勾选 `write:packages`（不需要 `repo`，公共仓库够用）：

```bash
echo <你的PAT> | docker login ghcr.io -u <你的GitHub用户名> --password-stdin
```

**构建并推送**：

```bash
TAG=0.1.5-ubuntu22.04-x86_64-ascend-a2-20261215
IMG=ghcr.io/cloud-9502/<镜像名>

# 方式 A：buildx 一步到位（推荐）
docker buildx build --platform linux/amd64 -t "$IMG:$TAG" --push .

# 方式 B：分两步
docker build -t "$IMG:$TAG" .
docker push "$IMG:$TAG"
```

**推送大镜像的实操建议**

- 20GB 在 10MB/s 上传速度下要约 35 分钟，2MB/s 要近 3 小时；找个上行带宽好的机器推，不要经多级代理
- 断了直接**重跑同一条 `docker push`**：已传完的层会跳过
- 网络质量差时在 `/etc/docker/daemon.json` 限制并发上传，减少单连接超时：

  ```json
  {
    "max-concurrent-uploads": 2,
    "max-download-attempts": 5
  }
  ```

  改完 `systemctl restart docker`
- tag 用**不可变版本号**，不要把 `latest` 当唯一引用；版本号里带上关键版本/平台信息
- 推送完成后更新本仓库 README 的「当前镜像」表格；若有 Dockerfile 配方，提交到 `images/<镜像名>/` 留档（不要加进 matrix）

### 2. 小镜像（CI 自动构建）

`.github/workflows/image.yml` 的 matrix 里注册的小镜像，push 到 `main` 或 push `v*` 标签会自动构建推送，用 `GITHUB_TOKEN`，**不需要个人 token**。

> 20GB+ 的镜像不要加进 matrix。

### 3. 手动推送的包要补关联（只做一次）

手动 `docker push` 不会自动把包挂到仓库，除非首次发布时镜像带 `org.opencontainers.image.source` 标签。

已经推上去的包在包设置里补：

`https://github.com/orgs/cloud-9502/packages/container/<镜像名>/settings`
→ **Connect repository** → 选 `cloud-9502/images`

注意连接后不会自动开启权限继承，需要的话在 **Inherit access** 里勾选。

## 当前镜像

| 镜像 | 大小 | 来源 | 说明 |
|---|---|---|---|
| `hello` | ~3MB | CI（`images/hello`） | 流水线自检用 |
| `deepseek-v4.1-flash-lora-sft-csa2-ascend-fused` | ~11GB 压缩 / 26GB 解压 | 手动发布 | CSA2 0.1.5；tag `0.1.5-ubuntu22.04-x86_64-ms-swift10501-megatron-core0.19.0-ascend-a2-20261106`；含 8 算子优化、Indexer Top-K、32/64 卡脚本和 run 包；依赖内部基础镜像，不经 CI 构建 |

## 新增一个镜像

### 小镜像（走 CI）

1. 新建目录 `images/<镜像名>/`，放入 `Dockerfile` 及所需文件（构建上下文就是这个目录）
2. 修改 `.github/workflows/image.yml` 里的 matrix，加一行：

   ```yaml
   image: [hello, <镜像名>]
   ```

3. 提交到 `main`
4. 首次推送后确认包是 Public（见下文“可见性”）

### 大镜像（手动推）

1. （可选）在 `images/<镜像名>/Dockerfile` 提交构建配方留档（**不要**加进 matrix），Dockerfile 里带 source 标签
2. 在构建机上按上面「手动推送」流程构建并推送
3. 首次推完确认包是 Public，并在包设置里补 **Connect repository**
4. 更新本 README 的「当前镜像」表格

## 触发与打 tag（仅限 matrix 中的小镜像）

| 动作 | 产生的 tag | 是否推送 |
|---|---|---|
| push 到 `main` | `main`、`sha-<短commit>` | 是 |
| push `v1.2.3` 标签 | `1.2.3`、`latest`、`sha-<短commit>` | 是 |
| 手动 Run workflow | 所选分支名（如 `main`）、`sha-<短commit>` | 是 |
| 开 PR 到 `main` | —（仅构建校验） | 否 |

发版：

```bash
git tag v1.2.3 && git push origin v1.2.3
```

注意：tag 是仓库级的，matrix 里所有镜像会同时得到同一个版本号。

## 可见性

GitHub 新建的容器包默认是 **private**。

- 组织已在 `Settings → Packages → Package creation` 放开 **Public**
- 新包首次推送后仍要确认一次：

  `https://github.com/orgs/cloud-9502/packages/container/<镜像名>/settings`
  → 页面底部 **Danger Zone** → Change visibility → Public

改成 Public 后任何人（包括 CI、外部机器，无需登录）都能 `docker pull`，且不能再改回 private。

## 注意事项

- 镜像名必须全小写，与目录名保持一致
- CI 推送用 `GITHUB_TOKEN`；本机手动 `docker push` 用个人 PAT（`write:packages`）
- 公开镜像的所有层任何人都能下载，不要往镜像里放密钥、证书、内网地址
- 大镜像 tag 尽量不可变，不要覆盖已发布版本；发布新版本请用新 tag
- 例外说明：`deepseek-v4.1-flash-lora-sft-csa2-ascend-fused` 当前为 26GB 且依赖内部基础镜像，按本文「大镜像」手动推送路径发布，不加入 CI matrix
