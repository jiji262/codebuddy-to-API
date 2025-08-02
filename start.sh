#!/bin/bash

# CodeBuddy API 服务启动脚本

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查 Docker 是否安装
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker 未安装，请先安装 Docker"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose 未安装，请先安装 Docker Compose"
        exit 1
    fi
    
    print_success "Docker 环境检查通过"
}

# 检查配置文件
check_config() {
    print_info "检查配置文件..."

    local missing_files=()
    local need_copy=()

    # 检查必需的配置文件
    if [ ! -f "codebuddy.json" ]; then
        missing_files+=("codebuddy.json")
        if [ -f "codebuddy.json.sample" ]; then
            need_copy+=("codebuddy.json")
        fi
    fi

    if [ ! -f "client.json" ]; then
        missing_files+=("client.json")
        if [ -f "client.json.sample" ]; then
            need_copy+=("client.json")
        fi
    fi

    if [ ! -f "models.json" ]; then
        missing_files+=("models.json")
    fi

    if [ ${#missing_files[@]} -gt 0 ]; then
        print_error "缺少配置文件: ${missing_files[*]}"
        print_info "请按以下步骤创建配置文件："

        if [ ${#need_copy[@]} -gt 0 ]; then
            echo ""
            print_info "1. 复制示例文件："
            for file in "${need_copy[@]}"; do
                echo "   cp ${file}.sample ${file}"
            done
        fi

        echo ""
        print_info "2. 编辑配置文件："
        echo "   - codebuddy.json: 添加 CodeBuddy JWT 认证令牌"
        echo "   - client.json: 配置客户端 API 密钥（可选）"
        echo "   - models.json: 模型映射配置（通常已存在）"
        echo ""
        print_info "3. 获取 JWT 令牌请参考: TOKEN_GUIDE.md"
        exit 1
    fi

    print_success "配置文件检查通过"
}

# 验证配置文件格式
validate_config() {
    print_info "验证配置文件格式..."
    
    # 验证 JSON 格式
    for file in codebuddy.json models.json client.json; do
        if ! python3 -m json.tool "$file" > /dev/null 2>&1; then
            print_error "$file 不是有效的 JSON 格式"
            exit 1
        fi
    done
    
    print_success "配置文件格式验证通过"
}

# 启动服务
start_services() {
    print_info "启动 CodeBuddy API 服务..."
    
    # 停止现有服务
    docker-compose down 2>/dev/null || true
    
    # 构建并启动服务
    docker-compose up -d --build
    
    if [ $? -eq 0 ]; then
        print_success "服务启动成功"
    else
        print_error "服务启动失败"
        exit 1
    fi
}

# 等待服务就绪
wait_for_services() {
    print_info "等待服务就绪..."
    
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s http://localhost:8080/ > /dev/null 2>&1; then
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

# 显示服务状态
show_status() {
    print_info "服务状态:"
    docker-compose ps
    
    echo ""
    print_info "服务端点:"
    echo "  - 健康检查: http://localhost:8080/"
    echo "  - OpenAI API: http://localhost:8080/v1/chat/completions"
    echo "  - Anthropic API: http://localhost:8080/v1/messages"
    echo "  - 模型列表: http://localhost:8080/v1/models"
    echo "  - API 文档: http://localhost:8080/docs"
}

# 运行测试
run_tests() {
    print_info "运行 API 测试..."

    if [ -f "quick_test.sh" ]; then
        # 运行快速测试
        ./quick_test.sh
    else
        print_warning "测试脚本不存在，跳过自动测试"
        print_info "您可以手动测试 API："
        echo "  curl http://localhost:8080/"
    fi
}

# 显示使用说明
show_usage() {
    echo "CodeBuddy API 服务管理脚本"
    echo ""
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  start     启动服务"
    echo "  stop      停止服务"
    echo "  restart   重启服务"
    echo "  status    显示服务状态"
    echo "  logs      显示服务日志"
    echo "  test      运行 API 测试"
    echo "  help      显示此帮助信息"
    echo ""
}

# 主函数
main() {
    case "${1:-start}" in
        "start")
            check_docker
            check_config
            validate_config
            start_services
            wait_for_services
            show_status
            echo ""
            print_success "CodeBuddy API 服务已成功启动！"
            print_info "运行 './start.sh test' 来测试 API 功能"
            ;;
        "stop")
            print_info "停止服务..."
            docker-compose down
            print_success "服务已停止"
            ;;
        "restart")
            print_info "重启服务..."
            docker-compose down
            docker-compose up -d --build
            wait_for_services
            show_status
            print_success "服务已重启"
            ;;
        "status")
            show_status
            ;;
        "logs")
            docker-compose logs -f
            ;;
        "test")
            run_tests
            ;;
        "help"|"-h"|"--help")
            show_usage
            ;;
        *)
            print_error "未知选项: $1"
            show_usage
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"
