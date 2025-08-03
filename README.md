# CodeBuddy API 代理服务

基于 FastAPI 的 API 代理服务，将 CodeBuddy AI 服务包装成 OpenAI/Anthropic 兼容的 API 接口。

![claude code](./images/cc.png)

## ✨ 功能特性

- 🔄 OpenAI ↔ Anthropic 格式转换
- 🚀 流式和非流式响应
- 🎯 多模型支持和映射
- 🔐 API 密钥验证和负载均衡
- 🛠️ 工具调用支持
- 🐳 Docker 一键部署

## ⚡ 快速开始

### 1. 配置认证

#### 获取 CodeBuddy 认证令牌

1. 在 CodeBuddy 中发送一条消息
2. 在网络请求中找到 `/v2/chat/completions` 请求
3. 查看请求头中的 `Authorization` 字段，复制 `Bearer ` 后面的 JWT 令牌

#### 配置文件
```bash
# 复制示例文件并编辑
cp codebuddy.json.sample codebuddy.json

# 编辑 CodeBuddy 认证令牌
nano codebuddy.json
# 将 "your_codebuddy_jwt_token_here" 替换为实际的 JWT 令牌

# 编辑客户端 API 密钥（可选）
nano client.json
# 可以使用默认的 "sk-test" 或添加自定义密钥
```

### 2. 启动服务
```bash
./start.sh
```

### 3. 测试 API
```bash
# 快速测试
./quick_test.sh

# 详细测试
./quick_test.sh --full
```

## 📋 配置文件

| 文件 | 说明 | 示例文件 |
|------|------|----------|
| `codebuddy.json` | CodeBuddy JWT 认证令牌 | `codebuddy.json.sample` |
| `models.json` | 模型名称映射 | 已配置默认映射 |
| `client.json` | 客户端 API 密钥 | `client.json.sample` |

## 🐳 部署方式

### Docker Compose（推荐）
```bash
docker-compose up -d
```

### 手动启动脚本
```bash
# 启动服务
./start.sh start

# 查看状态
./start.sh status

# 查看日志
./start.sh logs

# 停止服务
./start.sh stop
```

## 🧪 API 测试

### 自动测试
```bash
# 快速测试（5-10秒）
./quick_test.sh

# 详细测试（包含完整功能验证）
./quick_test.sh --full
```

### 手动测试
```bash
# 健康检查
curl http://localhost:8080/

# OpenAI 格式
curl -X POST http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer sk-test" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "messages": [{"role": "user", "content": "Hello"}],
    "max_tokens": 100
  }'

# Anthropic 格式
curl -X POST http://localhost:8080/v1/messages \
  -H "Content-Type: application/json" \
  -H "x-api-key: sk-test" \
  -d '{
    "model": "claude-sonnet-4-20250514",
    "max_tokens": 100,
    "messages": [{"role": "user", "content": "Hello"}]
  }'
```

## 🔧 Claude Code 配置

### 环境变量配置
```bash
export ANTHROPIC_BASE_URL=http://localhost:8080
export ANTHROPIC_AUTH_TOKEN=sk-test
export OPENAI_MODEL="claude-sonnet-4-20250514"
```

## 📊 可用端点

| 端点 | 格式 | 说明 |
|------|------|------|
| `GET /` | - | 健康检查 |
| `GET /v1/models` | OpenAI | 模型列表 |
| `POST /v1/chat/completions` | OpenAI | 聊天完成 |
| `POST /v1/messages` | Anthropic | 消息处理 |
| `GET /docs` | - | API 文档 |

## 🛠️ 故障排除

| 问题 | 解决方案 |
|------|----------|
| 认证失败 | 检查 `codebuddy.json` 和 `client.json` 配置 |
| 模型不可用 | 检查 `models.json` 模型映射 |
| 连接超时 | 检查网络连接和服务状态 |
| 容器启动失败 | 查看日志 `./start.sh logs` |

### 调试命令
```bash
# 查看日志
./start.sh logs

# 重启服务
./start.sh restart

# 查看状态
docker stats
```

## 📁 项目结构

```
codebuddy/
├── main.py                 # CodeBuddy API 主服务
├── format_proxy.py         # 格式转换代理服务
├── docker-compose.yml      # Docker 编排配置
├── start.sh               # 一键启动脚本
├── quick_test.sh          # 测试脚本（快速/详细模式）
├── codebuddy.json.sample  # CodeBuddy 认证配置示例
├── client.json.sample     # 客户端 API 密钥示例
├── models.json            # 模型映射配置
├── codebuddy.json         # CodeBuddy 认证配置（需创建）
└── client.json            # 客户端 API 密钥（需创建）
```

## 🆘 常见问题

**Q: 如何获取 CodeBuddy 认证令牌？**
A: 小黄鸟抓包，自行获取

**Q: 支持哪些模型？**
A: 支持所有 CodeBuddy 平台的 Claude 模型，可在 `models.json` 中配置映射

**Q: 如何更新服务？**
A: 运行 `./start.sh restart`

**Q: 生产环境部署建议？**
A: 使用 Nginx 反向代理 + HTTPS，保护认证令牌安全
