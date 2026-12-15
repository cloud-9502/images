# images

团队公共容器镜像，发布到 GitHub Container Registry（公开，任何人可匿名拉取）。

镜像地址形如：

```
ghcr.io/cloud-9502/<镜像名>:<tag>
```

## 拉取

```bash
docker pull ghcr.io/cloud-9502/hello:latest
docker run --rm ghcr.io/cloud-9502/hello:latest
```

生产环境建议锁定 digest：

```bash
docker pull ghcr.io/cloud-9502/hello@sha256:<digest>
```

## 当前镜像

| 镜像 | 目录 | 说明 |
|---|---|---|
| `hello` | `images/hello` | 流水线自检用 |

## 新增一个镜像

1. 新建目录 `images/<镜像名>/`，放入 `Dockerfile` 及所需文件（构建上下文就是这个目录）
2. 修改 `.github/workflows/image.yml` 里的 matrix，加一行：

   ```yaml
   image: [hello, <镜像名>]
   ```

3. 提交到 `main`

## 触发与打 tag

| 动作 | 产生的 tag |
|---|---|
| push 到 `main` | `main`、`sha-<短commit>` |
| push `v1.2.3` 标签 | `1.2.3` |
| 手动 Run workflow | 同上按分支规则 |

发版：

```bash
git tag v1.2.3 && git push origin v1.2.3
```

## 首次发布要做一次可见性设置

GitHub 新建的容器包默认是 **private**，即使是 public 仓库也一样。

- 组织已在 `Settings → Packages → Package creation` 放开 **Public**；若同时把默认可见性设为 Public，新镜像会自动是公共的
- 否则在首次推送后手动改一次：

  `https://github.com/orgs/cloud-9502/packages/container/<镜像名>/settings`
  → 页面底部 **Danger Zone** → Change visibility → Public

改成 Public 后任何人（包括 CI、外部机器，无需登录）都能 `docker pull`，且不能再改回 private。

## 注意事项

- 镜像名必须全小写，与目录名保持一致
- 所有推送走 CI 的 `GITHUB_TOKEN`，不需要个人 token
- 公开镜像的所有层任何人都能下载，不要往镜像里放密钥、证书、内网地址
