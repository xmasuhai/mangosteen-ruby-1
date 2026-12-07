# README

## 开发配置

### Ruby 版本

- 本地开发（`.ruby-version`、根目录 `Dockerfile`）：`3.2.11`
- 宿主镜像（`config/host.Dockerfile`）：`3.2.11`

### 系统依赖

- 本地 Ruby `3.2.11`：RubyGems `3.6.9`，Bundler `2.6.9`（随 RubyGems 升级安装）
- 宿主镜像：显式安装 Bundler `2.4.19`；`config/host.Dockerfile` 未显式固定 RubyGems 版本

### Gem 依赖版本

以下版本来自 `Gemfile.lock`；Gemfile 版本约束列为 `Gemfile` 中的声明，未指定表示由 Bundler 解析并锁定。

| Gem | Gemfile 版本约束 | 锁定版本 |
| --- | --- | --- |
| `bootsnap` | 未指定 | `1.26.0` |
| `brakeman` | 未指定 | `7.1.1` |
| `debug` | 未指定 | `1.4.0` |
| `docscribe` | 未指定 | `1.7.0` |
| `jwt` | 未指定 | `3.3.1` |
| `kaminari` | 未指定 | `1.2.2` |
| `nokogiri` | `>= 1.19.7` | `1.19.7` |
| `pg` | `~> 1.1` | `1.6.3` |
| `puma` | `>= 5.0` | `8.0.2` |
| `rails` | `~> 7.2.3, >= 7.2.3.2` | `7.2.3.2` |
| `rbs` | 未指定 | `3.10.4` |
| `rspec-core` | 未指定 | `3.13.6` |
| `rspec-rails` | `~> 8.0.0` | `8.0.4` |
| `rspec_api_documentation` | 本地路径依赖 | `6.1.0` |
| `rubocop` | 未指定 | `1.90.0` |
| `rubocop-rails-omakase` | 未指定 | `1.1.0` |
| `rufo` | 未指定 | `0.18.2` |
| `typeprof` | 未指定 | `0.21.11` |
| `tzinfo-data` | 未指定（仅特定平台） | `Gemfile.lock` 未锁定 |

此表列出 `Gemfile` 中的直接依赖；宿主镜像在 `config/host.Dockerfile` 中排除了 `development` 和 `test` 组。`tzinfo-data` 虽列在依赖清单中，但未出现在 `Gemfile.lock` 的 `specs` 中。

`Gemfile.lock` 的 `BUNDLED WITH` 版本为 `2.4.19`，与本地 RubyGems 升级后安装的 Bundler `2.6.9` 不同；宿主镜像则显式安装 Bundler `2.4.19`。

#### 本地 Ruby 3.1.2 的 RubyGems 升级注意事项

> 旧版 RubyGems `3.3.7` 运行 `gem -v` 时会出现 `WARN: Unresolved or ambiguous specs during Gem::Specification.reset: tsort (>= 0)` 警告

- 原因：Ruby `3.1.2` 自带默认 gem `tsort 0.1.0`，而 Rails 依赖 `tsort >= 0.2`，项目又安装了 `tsort 0.2.0`，旧版 RubyGems 在两个版本间无法确定
- 该警告不影响功能，升级 RubyGems 即可消除

```zsh
gem update --system 3.6.9 --no-document
```

- 只能升级到 `3.6.9`：RubyGems `3.7` 及以上要求 Ruby `3.2+`，无法安装到 Ruby `3.1.2`
- 不要按警告提示执行 `gem cleanup tsort`，Rails 需要 `tsort 0.2.0`
- `Gemfile.lock` 中是 `BUNDLED WITH 2.4.19`，执行 `bundle install` 等命令后这一行可能被改写，提交前留意
- 升级仅适用于本地 Ruby `3.1.2` 环境；宿主镜像使用 Ruby `3.2.11`，其 RubyGems 版本未在 `config/host.Dockerfile` 中固定

---

### 配置

### 数据库创建

> 在容器外部宿主机系统运行命令

```zsh
docker run -d --name db-for-mangosteen -e POSTGRES_USER=mangosteen -e POSTGRES_PASSWORD=123456 -e POSTGRES_DB=mangosteen_dev -e PGDATA=/var/lib/postgresql/data/pgdata -v mangosteen-data:/var/lib/postgresql/data -p 5432:5432 --network=network1 postgres:14
```

### Database initialization

> 在容器外部系统运行命令

```zsh
docker start db-for-mangosteen
```

---

## 启动本地服务

```zsh
bin/rails s
```

- 默认端口 `3000` 转发 `http://127.0.0.1:3000`

> 本地启动控制台运行命令

```zsh
bin/rails c
```

---

## 启动测试，并且生成api文档

```zsh
bin/rake docs:generate
```

- Ruby 3.2 移除了 `File.exists?`（该方法自 Ruby 2.1 起已弃用），应改用 `File.exist?`。
- 本项目通过 `Gemfile` 的本地路径依赖加载 `vendor/rspec_api_documentation` 6.1.0；
- 因此只更新 `Gemfile.lock` 或执行 `bundle update` 不会更新这份 vendored 代码。
- RubyGems 目前列出的该 gem 版本仍为 6.1.0，没有可直接升级的较新版本；
- 当前修复是在 vendored 代码中改用 `File.exist?`。
- 若改用其他发行版或维护中的 fork，应先确认其调用已改为 `File.exist?` 且支持 Ruby 3.2+，再移除 `Gemfile` 中的 `path:` 选项、指定该版本并执行 `bundle update rspec_api_documentation`。
- 没有项目配置可以让 Ruby 3.2 恢复 `File.exists?`。

---

## 查看生成api文档网页

```zsh
pnpx http-server doc/api/.
# 或者
cd ./doc/api/
npx http-server .
```

---

## 密钥操作

- 编辑密钥（新版） `VISUAL="code --wait" rails credentials:edit`
- 编辑密钥（旧版） `EDITOR="code --wait" rails credentials:edit`
- 编辑临时文件 `/tmp/YYYYMMDD-xxxxxx-vde7sg-credentials.yml`
- 完成后保存退出，自动更新 `config/credentials.yml.enc`

---

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...

---
