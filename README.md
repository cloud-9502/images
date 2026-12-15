# images

团队公共容器镜像，发布到 GitHub Container Registry（公开，任何人可匿名拉取）。

镜像地址形如：

```
ghcr.io/cloud-9502/<镜像名>:<tag>
```

## 拉取

公共包匿名即可拉取，**不需要登录**，也不需要 `docker login`：

```bash
docker pull ghcr.io/cloud-9502/hello:latest
docker run --rm ghcr.io/cloud-9502/hello:latest
```

tag 含义：

| tag | 含义 |
|---|---|
| `1.2.3`（语义化版本） | push `v1.2.3` 标签时构建 |
| `latest` | 最近一次正式版本标签的构建（仅正式 semver 标签会产生，预发布如 `v1.2.3-beta.1` 不会更新 latest） |
| `main` | 最近一次 push 到 `main` 的构建 |
| `sha-<短commit>` | 每次构建对应的具体 commit（main 与标签构建都会产生） |

生产环境建议锁定 digest（不受 tag 被覆盖影响）：

```bash
docker pull ghcr.io/cloud-9502/hello@sha256:<digest>
```

## 推送

日常不需要任何人手动推镜像。对 `images` 仓库有写权限的成员把改动推到 `main` 或 push `v*` 标签，workflow 自动用 `GITHUB_TOKEN` 构建并推送。**成员不需要个人 Packages token，也不需要在本机 `docker login`。**

只有绕过 CI 从本机手动推送时才需要：

1. 自己是 `cloud-9502` 组织成员，且对 `images` 仓库有 Write 权限
2. 生成 classic PAT，勾选 `write:packages`
3. 登录并推送：

   ```bash
   echo <你的PAT> | docker login ghcr.io -u <你的GitHub用户名> --password-stdin
   docker tag myapp:local ghcr.io/cloud-9502/myapp:v1.0.0
   docker push ghcr.io/cloud-9502/myapp:v1.0.0
   ```

镜像名全小写，必须与仓库/组织对应。

## 当前镜像

| 镜像 | 目录 | 说明 |
|---|---|---|
| `hello` | `images/hello` | 流水线自检用 |
| `deepseek-v4.1-flash-lora-sft-csa2-ascend-fused` | 手动发布（26GB，内部基础镜像） | CSA2 0.1.5；tag `0.1.5-ubuntu22.04-x86_64-ms-swift10501-megatron-core0.19.0-ascend-a2-20261106`；含 8 算子优化、Indexer Top-K、32/64 卡脚本和 run 包；因体积和内部基础镜像不经过 CI 构建 |


## 新增一个镜像

1. 新建目录 `images/<镜像名>/`，放入 `Dockerfile` 及所需文件（构建上下文就是这个目录）
2. 修改 `.github/workflows/image.yml` 里的 matrix，加一行：

   ```yaml
   image: [hello, <镜像名>]
   ```

3. 提交到 `main`
4. 首次推送后确认包是 Public（见下文“可见性”）

## 触发与打 tag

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

注意：tag 是仓库级的，matrix 里**所有镜像会同时得到同一个版本号**。改 matrix 或新增/删除镜像也请按同样的版本号发布。需要单个镜像独立发版时再调整 workflow。

## 首次发布要做一次可见性设置

GitHub 新建的容器包默认是 **private**，即使是 public 仓库也一样。

- 组织已在 `Settings → Packages → Package creation` 放开 **Public**；若同时把默认可见性设为 Public，新镜像会自动是公共的
- 否则在首次推送后手动改一次：

  `https://github.com/orgs/cloud-9502/packages/container/<镜像名>/settings`
  → 页面底部 **Danger Zone** → Change visibility → Public

改成 Public 后任何人（包括 CI、外部机器，无需登录）都能 `docker pull`，且不能再改回 private。

## 注意事项

- 镜像名必须全小写，与目录名保持一致
- CI 推送用 `GITHUB_TOKEN`，不需要个人 token；只有本机手动 `docker push` 才需要自己的 PAT（`write:packages`）
- 公开镜像的所有层任何人都能下载，不要往镜像里放密钥、证书、内网地址
- 例外说明：`deepseek-v4.1-flash-lora-sft-csa2-ascend-fused` 当前为 26GB 且依赖内部基础镜像，按 README 的手动推送路径发布，不加入 CI matrix。
