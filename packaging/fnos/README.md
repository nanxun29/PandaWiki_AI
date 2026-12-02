# PandaWiki 的 FNOS 包

GitHub Actions 的 **Publish Docker images and FNOS packages** 在推送到
`main`、推送 `fnos-vMAJOR.MINOR.PATCH` 标签或手动运行时发布。
标签提供包版本，其他运行使用 `0.0.<运行编号>`。

在 GitHub 仓库的 **Settings → Secrets and variables → Actions** 中配置
`CCC_USERNAME`、`CCC_PASSWORD`、`OPENLIST_USERNAME`、`OPENLIST_PASSWORD`。
CCR 账号需要该仓库的推送权限。OpenList 账号的可见根目录需要包含
`/yidongpan`，并允许读取目录、创建目录和上传。

- API、消费者、管理后台和 Wiki 前台统一推送到
  `ccr.ccs.tencentyun.com/nanxun111/wiki`，分别使用
  `api-sha-<提交>`、`consumer-sha-<提交>`、`admin-sha-<提交>` 和
  `app-sha-<提交>` 多架构标签。
- FPK 上传到 `/yidongpan/构建产物/PandaWiki_AI/panda-wiki/<架构>/panda-wiki-<版本>-<架构>.fpk`，
  同时保存在 Actions 运行的产物中。

FPK 由 fnpack 生成，适用于允许手动安装未签名应用的 FNOS 环境。
FNOS 主机需要 Docker Compose、OpenSSL，并能从腾讯云 CCR 和长亭镜像仓库拉取镜像。
如果 CCR 仓库是私有的，
先用应用运行所用的 root Docker 账号登录 CCR，使用仅有拉取权限的凭据。

应用默认通过 HTTPS 端口 `2443` 提供管理后台。首次启动生成本地管理员密码，
保存在 FNOS 应用数据路径（`TRIM_PKGVAR`）下的 `compose.env` 中，
登录用户名为 `admin`。该文件也保存数据库和中间件凭据。
应用的数据目录会在停用和升级期间保留。

[PandaWiki 上游 Compose 配置](https://release.baizhi.cloud/panda-wiki/docker-compose.yml)
