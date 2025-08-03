#!/bin/bash

# API 测试脚本 - 支持快速和详细模式

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置
API_BASE_URL="http://localhost:8080"
API_KEY="sk-test"
FULL_MODE=false

# 打印函数
print_test() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

print_info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# 测试计数器
TOTAL_TESTS=0
PASSED_TESTS=0

# 执行测试
run_test() {
    local test_name="$1"
    local test_command="$2"
    local show_output="$3"

    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    print_test "$test_name"

    if [ "$show_output" = "true" ] || [ "$FULL_MODE" = "true" ]; then
        # 详细模式：显示输出
        local output
        if output=$(eval "$test_command" 2>&1); then
            print_success "$test_name"
            if [ "$FULL_MODE" = "true" ] && [ -n "$output" ]; then
                echo "   输出预览: ${output:0:100}..."
            fi
            PASSED_TESTS=$((PASSED_TESTS + 1))
            return 0
        else
            print_error "$test_name"
            if [ "$FULL_MODE" = "true" ]; then
                echo "   错误信息: ${output:0:200}..."
            fi
            return 1
        fi
    else
        # 快速模式：静默执行
        if eval "$test_command" > /dev/null 2>&1; then
            print_success "$test_name"
            PASSED_TESTS=$((PASSED_TESTS + 1))
            return 0
        else
            print_error "$test_name"
            return 1
        fi
    fi
}

# 等待服务就绪
wait_for_service() {
    print_info "等待服务启动..."
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s "$API_BASE_URL/" > /dev/null 2>&1; then
            print_success "服务已就绪"
            return 0
        fi
        
        echo -n "."
        sleep 2
        ((attempt++))
    done
    
    print_error "服务启动超时"
    return 1
}

# 测试健康检查
test_health() {
    curl -s "$API_BASE_URL/" | grep -q "healthy"
}

# 测试模型列表
test_models() {
    curl -s -H "Authorization: Bearer $API_KEY" \
         "$API_BASE_URL/v1/models" | grep -q "data"
}

# 测试 OpenAI 聊天
test_openai_chat() {
    curl -s -X POST "$API_BASE_URL/v1/chat/completions" \
         -H "Content-Type: application/json" \
         -H "Authorization: Bearer $API_KEY" \
         -d '{
           "model": "claude-sonnet-4-20250514",
           "messages": [{"role": "user", "content": "Hello"}],
           "max_tokens": 10
         }' | grep -q "choices"
}

# 测试 Anthropic 消息
test_anthropic_messages() {
    curl -s -X POST "$API_BASE_URL/v1/messages" \
         -H "Content-Type: application/json" \
         -H "x-api-key: $API_KEY" \
         -d '{
           "model": "claude-sonnet-4-20250514",
           "max_tokens": 10,
           "messages": [{"role": "user", "content": "Hello"}]
         }' | grep -q "content"
}

# 测试流式响应
test_streaming() {
    # 使用 head 来限制输出，避免 timeout 命令的兼容性问题
    curl -s -X POST "$API_BASE_URL/v1/chat/completions" \
         -H "Content-Type: application/json" \
         -H "Authorization: Bearer $API_KEY" \
         -d '{
           "model": "claude-sonnet-4-20250514",
           "messages": [{"role": "user", "content": "Hi"}],
           "max_tokens": 5,
           "stream": true
         }' | head -3 | grep -q "data:"
}

# 测试工具调用
test_tool_calling() {
    curl -s -X POST "$API_BASE_URL/v1/chat/completions" \
         -H "Content-Type: application/json" \
         -H "Authorization: Bearer $API_KEY" \
         -d '{
           "model": "claude-sonnet-4-20250514",
           "messages": [{"role": "user", "content": "现在几点了？请使用工具获取时间"}],
           "tools": [{
             "type": "function",
             "function": {
               "name": "get_current_time",
               "description": "获取当前时间",
               "parameters": {"type": "object", "properties": {}}
             }
           }],
           "max_tokens": 50
         }' | grep -q -E "(tool_calls|content)"
}

# 运行 Python 详细测试
run_python_tests() {
    if [ ! -f "test_api.py" ]; then
        print_warning "test_api.py 文件不存在，跳过详细测试"
        return 1
    fi

    if ! command -v python3 &> /dev/null; then
        print_warning "Python3 未安装，跳过详细测试"
        return 1
    fi

    print_info "运行 Python 详细测试套件..."

    # 检查并安装依赖
    if ! python3 -c "import httpx" 2>/dev/null; then
        print_info "安装 httpx 依赖..."
        pip3 install httpx > /dev/null 2>&1 || {
            print_warning "无法安装 httpx，跳过详细测试"
            return 1
        }
    fi

    # 运行 Python 测试
    python3 test_api.py --url "$API_BASE_URL" --key "$API_KEY"
}

# 主测试函数
main() {
    local mode_name="快速测试"
    if [ "$FULL_MODE" = "true" ]; then
        mode_name="详细测试"
    fi

    echo "🚀 CodeBuddy API $mode_name"
    echo "=========================="

    # 等待服务
    if ! wait_for_service; then
        print_error "服务未启动，请先运行 './start.sh'"
        exit 1
    fi

    echo ""
    print_info "开始 API 测试..."
    echo ""

    # 基础测试
    run_test "健康检查" "test_health"
    run_test "模型列表" "test_models"
    run_test "OpenAI 聊天" "test_openai_chat"
    run_test "Anthropic 消息" "test_anthropic_messages"
    run_test "流式响应" "test_streaming"

    # 详细模式额外测试
    if [ "$FULL_MODE" = "true" ]; then
        run_test "工具调用" "test_tool_calling"
        echo ""
        print_info "运行 Python 详细测试..."
        if run_python_tests; then
            print_success "Python 详细测试完成"
        else
            print_warning "Python 详细测试跳过或失败"
        fi
    fi

    # 输出结果
    echo ""
    echo "=========================="
    echo "测试结果: $PASSED_TESTS/$TOTAL_TESTS 通过"

    if [ $PASSED_TESTS -eq $TOTAL_TESTS ]; then
        print_success "所有测试通过！🎉"
        echo ""
        print_info "API 服务运行正常，您可以开始使用了"
        echo ""
        echo "可用端点:"
        echo "  - 健康检查: $API_BASE_URL/"
        echo "  - OpenAI API: $API_BASE_URL/v1/chat/completions"
        echo "  - Anthropic API: $API_BASE_URL/v1/messages"
        echo "  - 模型列表: $API_BASE_URL/v1/models"
        echo "  - API 文档: $API_BASE_URL/docs"

        if [ "$FULL_MODE" != "true" ]; then
            echo ""
            print_info "运行 '$0 --full' 进行详细测试"
        fi
        exit 0
    else
        print_error "部分测试失败，请检查服务配置"
        echo ""
        print_info "故障排除建议:"
        echo "  1. 检查服务是否正常启动: ./start.sh status"
        echo "  2. 查看服务日志: ./start.sh logs"
        echo "  3. 验证配置文件: codebuddy.json, client.json, models.json"
        echo "  4. 重启服务: ./start.sh restart"
        echo "  5. 运行详细测试: $0 --full"
        exit 1
    fi
}

# 显示帮助信息
show_help() {
    echo "CodeBuddy API 测试脚本"
    echo ""
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  --url URL     指定 API 基础 URL (默认: http://localhost:8080)"
    echo "  --key KEY     指定 API 密钥 (默认: sk-test)"
    echo "  --full        运行详细测试模式（包含 Python 测试套件）"
    echo "  --help, -h    显示此帮助信息"
    echo ""
    echo "模式说明:"
    echo "  快速模式: 基础连通性测试，5-10秒完成"
    echo "  详细模式: 完整功能测试，包含响应验证和 Python 测试套件"
    echo ""
    echo "示例:"
    echo "  $0                    # 快速测试"
    echo "  $0 --full             # 详细测试"
    echo "  $0 --url http://api.example.com --key sk-custom"
    echo ""
}

# 检查参数
if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    show_help
    exit 0
fi

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        --url)
            API_BASE_URL="$2"
            shift 2
            ;;
        --key)
            API_KEY="$2"
            shift 2
            ;;
        --full)
            FULL_MODE=true
            shift
            ;;
        --help|-h)
            show_help
            exit 0
            ;;
        *)
            print_error "未知参数: $1"
            echo "使用 --help 查看帮助信息"
            exit 1
            ;;
    esac
done

# 执行主函数
main
