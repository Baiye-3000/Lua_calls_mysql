# Lua MySQL CRUD

使用 Lua 与 [LuaSQL](https://github.com/lunarmodules/luasql) 连接 MySQL，通过命令行外置调用完成 `users` 表的增删改查（CRUD）。CLI 参数采用手写解析（无第三方依赖）。

## 环境要求

- Lua 5.x + `luasql.mysql`
- MySQL 8.x

## 项目结构

```
Lua_calls_mysql/
├── README.md                 # 项目说明
├── crud.sh                   # 外置调用入口（Shell 包装）
│
├── config/                   # 配置模块
│   ├── config.lua            # 连接配置（环境变量 > credentials）
│   ├── config.lua.example
│   ├── credentials.lua       # 本地凭据（gitignore）
│   └── credentials.lua.example
│
├── lib/                      # 核心业务模块
│   ├── bootstrap.lua         # 模块路径引导
│   ├── db_connection.lua     # 数据库连接层
│   └── db_crud.lua           # CRUD 操作层
│
├── cli/                      # 命令行入口
│   └── main.lua              # 子命令 + 手写参数解析
│
├── sql/                      # 数据库脚本
│   └── create.sql            # 建库建表 + 种子数据
│
├── scripts/                  # Shell 工具脚本
│   ├── setup_db.sh           # 初始化数据库
│   └── test_crud.sh          # 完整 CRUD 验收
│
└── tests/                    # Lua 测试脚本
    ├── test_connection.lua   # 第 3 步：连接测试
    ├── test_select.lua       # 第 4 步：SELECT 测试
    └── test_crud.lua         # 完整 CRUD 模块测试
```

## 模块职责

| 目录 | 职责 |
|------|------|
| `config/` | 数据库连接信息，与业务逻辑分离 |
| `lib/` | 可复用的 Lua 模块（连接、CRUD） |
| `cli/` | 命令行解析与调度，不含 SQL 细节 |
| `sql/` | 纯 SQL 脚本，供 `setup_db.sh` 执行 |
| `scripts/` | Bash 自动化脚本 |
| `tests/` | 按开发步骤拆分的独立测试 |

## 快速开始

### 1. 配置凭据

```bash
cp config/credentials.lua.example config/credentials.lua
# 编辑 config/credentials.lua，填写 password
```

### 2. 初始化数据库

```bash
chmod +x scripts/setup_db.sh crud.sh
./scripts/setup_db.sh
```

### 3. 分步测试

```bash
# 第 3 步：连接
lua tests/test_connection.lua

# 第 4 步：SELECT
lua tests/test_select.lua

# 完整 CRUD（模块层）
lua tests/test_crud.lua
```

### 4. 外置调用

两种入口**参数完全一致**，任选其一即可：

| 方式 | 入口 | 说明 |
|------|------|------|
| Lua 子命令 | `lua cli/main.lua` | 开发调试 |
| Shell 包装 | `./crud.sh` | 推荐交付/演示 |

#### 4.1 查询（SELECT）

```bash
# 查询全部用户
./crud.sh select
lua cli/main.lua select

# 按 id 查询
./crud.sh select --id 1
lua cli/main.lua select --id 1
```

#### 4.2 插入（INSERT）

```bash
./crud.sh insert --name "王五" --email "wang@example.com"
lua cli/main.lua insert --name "王五" --email "wang@example.com"
```

成功输出示例：

```
插入成功, id=18
```

#### 4.3 更新（UPDATE）

```bash
# 只改 name
./crud.sh update --id 1 --name "张三改名"

# 只改 email
./crud.sh update --id 1 --email "new@example.com"

# 同时改 name 和 email
./crud.sh update --id 1 --name "李四" --email "li_new@example.com"
```

`lua cli/main.lua update ...` 用法相同，将 `./crud.sh` 替换即可。

成功输出示例：

```
更新成功, 影响行数=1
```

#### 4.4 删除（DELETE）

```bash
./crud.sh delete --id 1
lua cli/main.lua delete --id 1
```

成功输出示例：

```
删除成功, 影响行数=1
```

#### 4.5 查看帮助

```bash
./crud.sh --help
lua cli/main.lua --help
```

#### 4.6 完整 CRUD 演示流程

```bash
chmod +x crud.sh

./crud.sh insert --name "test" --email "t@x.com"
# 记下输出中的 id，下面用 <ID> 替换

./crud.sh select --id <ID>
./crud.sh update --id <ID> --name "test_updated"
./crud.sh select --id <ID>
./crud.sh delete --id <ID>
./crud.sh select --id <ID>    # 应输出 (无记录)
```

#### 4.7 检查退出码

```bash
./crud.sh select --id 1
echo $?    # 0 表示成功

./crud.sh selec --id 1       # 子命令拼错
echo $?    # 1 参数错误
```

### 5. 完整 CRUD 验收

```bash
# 测试 lua cli 与 crud.sh（默认）
./scripts/test_crud.sh

# 只测 Shell 包装
./scripts/test_crud.sh crud

# 只测 Lua 子命令
./scripts/test_crud.sh cli
```

脚本会按顺序执行并断言：

```
INSERT → SELECT → UPDATE → SELECT → DELETE → SELECT（应无记录）
```

也可直接跑 Lua 模块层测试：

```bash
lua tests/test_crud.lua
```

## 退出码约定

| 退出码 | 含义 |
|--------|------|
| 0 | 成功 |
| 1 | 参数错误 |
| 2 | 连接失败 |
| 3 | SQL 执行失败 |

`crud.sh` 与 `lua cli/main.lua` 退出码一致。

## 开发顺序对照

| 步骤 | 涉及目录/文件 |
|------|--------------|
| 第 2 步 建表 | `sql/create.sql`、`scripts/setup_db.sh` |
| 第 3 步 连接 | `config/`、`lib/db_connection.lua`、`tests/test_connection.lua` |
| 第 4 步 SELECT | `lib/db_crud.lua`、`tests/test_select.lua` |
| 第 5–6 步 增删改 | `lib/db_crud.lua` |
| 第 7 步 CLI | `cli/main.lua` |
| 第 8 步 Shell | `crud.sh` |
| 第 9–10 步 文档/验收 | `README.md`、`scripts/test_crud.sh` |
