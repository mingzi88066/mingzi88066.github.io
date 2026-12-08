# 备份插件（越狱源仓库）

这个工作区就是用户的包源站点，地址 `https://mingzi88066.github.io/`，远端是
`https://github.com/mingzi88066/mingzi88066.github.io.git`（GitHub Pages，源 = GitHub Actions）。

## 布局：两套源，按架构分开

- `pool/` + 根目录 `Packages*`、`Release` → **rootless 源**，地址 `https://mingzi88066.github.io/`，只有 `iphoneos-arm64`。
- `roothide/pool/` + `roothide/Packages*`、`roothide/Release` → **roothide 源**，地址 `https://mingzi88066.github.io/roothide/`，只有 `iphoneos-arm64e`。
- `index.html`：站点首页，写明两个源地址。
- `swiplets/`、`dists/`：历史遗留内容，未参与索引，别去动。

## 加包 / 备份插件

1. 把 `.deb` 按 `dpkg-deb -f <deb> Architecture` 的结果放进去：
   - `iphoneos-arm64e` → `roothide/pool/`
   - `iphoneos-arm64` / `all` → `pool/`
2. 文件名用 `<Package>_<Version>_<Architecture>.deb`，同一 Package+Version+Arch 不要放两份。
3. `git_commit`（all: true）后 `git_push`。

## 自动索引与部署

`.github/workflows/main.yml`（`自动更新越狱源`，push 里改到 `pool/**` 或 `roothide/pool/**` 时触发）：
用 `dpkg-scanpackages -m pool` 生成两套 `Packages`/`.gz`/`.bz2`/`.xz`/`.zst` 与 `Release`，
提交后**自己在同一个 job 里部署 Pages**。

`.github/workflows/static.yml` 只在 push 到 main 时部署。

> 注意：Actions 用 `GITHUB_TOKEN` 推的自动提交**不会**再触发其它工作流，所以索引生成后必须
> 由 `main.yml` 自己部署；早先只靠 static.yml 的 push 触发，会出现「索引已提交但站点还是旧内容」。
> 两个工作流都用了并发组 `pages`，避免部署互相打断。

## 推送与凭据

- 设备上登录的是 `mingzi88066` 账号，只有这个仓库能推。
- `mingzi88066roothide/mingzi88066roothide.github.io`（旧仓库）属于另一个账号，推不上，403。
- Apelin 的 `git_fetch`/`git_pull` 对这两个大仓库会报 broken pipe / http parser 错误，
  需要拉取时用 shell 里的 `git fetch --depth 1 <url> main` 再 `git reset --hard FETCH_HEAD`。
  ⚠️ `reset --hard` 之前确认 `apelin-project.json` 已被 `.gitignore` 忽略（本仓库已加），否则会被删。

## 已备份范围

按设备 `dpkg-query` 已装列表比对，roothide 侧 104 个包装箱，rootless 侧 69 个。
少数包取不到原 deb（源站 400/403 或只在设备上安装过），需要等用户提供原始包：

- apt.cydiakk.apppad-rootless、apt.cydiakk.better.bili-rootless、apt.cydiakk.bigshotsnapper3plugin-rootless、apt.cydiakk.ghallownetwork-rootless
- byg.iosios.net.chinaunicom.rootless、byg.iosios.net.jdnoad
- com.mz.wb.test 0.0.9、com.shortcutdock.plus 1.4.4
