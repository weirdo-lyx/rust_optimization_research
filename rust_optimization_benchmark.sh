#!/bin/bash

# Rust 编译器优化基准测试脚本
# 用于测试不同优化级别对编译时间和二进制大小的影响

# 设置基本变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BENCHMARKS_DIR="$SCRIPT_DIR/benchmarks"
RESULTS_DIR="$SCRIPT_DIR/results"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
RESULTS_FILE="$RESULTS_DIR/benchmark_results_$TIMESTAMP.csv"

# 创建结果目录
mkdir -p "$RESULTS_DIR"

# 初始化CSV文件
echo "Benchmark,Optimization Level,Compile Time (s),Binary Size (bytes)" > "$RESULTS_FILE"

# 优化级别列表
OPT_LEVELS=("0" "1" "2" "3" "s" "z")

# 基准测试列表
BENCHMARKS=("ripgrep-14.1.1" "serde-1.0.219" "tokio-webpush-simple" "stm32f4-0.15.1")

# 特殊目标配置
declare -A TARGET_CONFIGS
TARGET_CONFIGS["stm32f4-0.15.1"]="thumbv7em-none-eabihf"  # ARM Cortex-M4/M7

# 函数：运行基准测试
run_benchmark() {
    local benchmark=$1
    local opt_level=$2
    local benchmark_dir="$BENCHMARKS_DIR/$benchmark"
    
    echo "正在测试 $benchmark，优化级别 $opt_level..."
    
    # 检查基准测试目录是否存在
    if [ ! -d "$benchmark_dir" ]; then
        echo "错误：基准测试目录 $benchmark_dir 不存在"
        return 1
    fi
    
    # 设置目标架构（如果需要）
    local target=""
    if [[ -n "${TARGET_CONFIGS[$benchmark]}" ]]; then
        target="--target=${TARGET_CONFIGS[$benchmark]}"
    fi
    
    # 构建项目并测量编译时间
    local start_time=$(date +%s.%N)
    
    # 清理之前的构建
    cd "$benchmark_dir"
    cargo clean $target
    
    # 构建项目
    echo "开始编译 $benchmark，优化级别 $opt_level..."
    if cargo build --release $target; then
        local end_time=$(date +%s.%N)
        local compile_time=$(echo "$end_time - $start_time" | bc -l)
        
        # 查找二进制文件
        local binary_path=""
        local binary_name=""
        
        # 根据基准测试类型确定二进制文件路径
        if [ "$benchmark" = "ripgrep-14.1.1" ]; then
            binary_name="rg"
        elif [ "$benchmark" = "tokio-webpush-simple" ]; then
            binary_name="webpush-server"
        elif [ "$benchmark" = "serde-1.0.219" ] || [ "$benchmark" = "stm32f4-0.15.1" ]; then
            # 这些是库项目，没有二进制输出
            echo "$benchmark,$opt_level,$compile_time,0" >> "$RESULTS_FILE"
            echo "完成 $benchmark，优化级别 $opt_level (库项目，无二进制输出)"
            return 0
        fi
        
        # 确定二进制文件路径
        if [ -n "$target" ]; then
            binary_path="target/${TARGET_CONFIGS[$benchmark]}/release/$binary_name"
        else
            binary_path="target/release/$binary_name"
        fi
        
        # 检查二进制文件是否存在
        if [ -f "$binary_path" ]; then
            local binary_size=$(stat -c%s "$binary_path")
            echo "$benchmark,$opt_level,$compile_time,$binary_size" >> "$RESULTS_FILE"
            echo "完成 $benchmark，优化级别 $opt_level (编译时间: ${compile_time}s, 二进制大小: ${binary_size}字节)"
        else
            echo "$benchmark,$opt_level,$compile_time,0" >> "$RESULTS_FILE"
            echo "完成 $benchmark，优化级别 $opt_level (编译时间: ${compile_time}s, 未找到二进制文件)"
        fi
    else
        echo "错误：构建 $benchmark 失败"
        echo "$benchmark,$opt_level,0,0" >> "$RESULTS_FILE"
    fi
    
    # 清理构建产物
    cargo clean $target
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -h, --help          显示此帮助信息"
    echo "  -b, --benchmark     指定要运行的基准测试 (默认: 所有)"
    echo "  -o, --opt-level     指定优化级别 (默认: 所有)"
    echo "  -i, --iterations    指定每个测试的迭代次数 (默认: 1)"
    echo ""
    echo "可用的基准测试:"
    for benchmark in "${BENCHMARKS[@]}"; do
        echo "  - $benchmark"
    done
    echo ""
    echo "可用的优化级别:"
    for opt in "${OPT_LEVELS[@]}"; do
        echo "  - $opt"
    done
    echo ""
    echo "示例:"
    echo "  $0                           # 运行所有基准测试和优化级别"
    echo "  $0 -b ripgrep-14.1.1         # 只运行 ripgrep 基准测试"
    echo "  $0 -o 2                      # 只测试优化级别 2"
    echo "  $0 -b ripgrep-14.1.1 -o 3    # 测试 ripgrep 的优化级别 3"
    echo "  $0 -i 3                      # 每个测试运行 3 次"
}

# 解析命令行参数
BENCHMARKS_TO_RUN=("${BENCHMARKS[@]}")
OPT_LEVELS_TO_RUN=("${OPT_LEVELS[@]}")
ITERATIONS=1

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -b|--benchmark)
            BENCHMARKS_TO_RUN=("$2")
            shift 2
            ;;
        -o|--opt-level)
            OPT_LEVELS_TO_RUN=("$2")
            shift 2
            ;;
        -i|--iterations)
            ITERATIONS="$2"
            shift 2
            ;;
        *)
            echo "未知选项: $1"
            show_help
            exit 1
            ;;
    esac
done

# 检查必要的工具
if ! command -v cargo &> /dev/null; then
    echo "错误: 找不到 cargo，请确保已安装 Rust"
    exit 1
fi

if ! command -v bc &> /dev/null; then
    echo "错误: 找不到 bc，请安装 bc 以进行浮点数计算"
    exit 1
fi

# 显示测试配置
echo "Rust 编译器优化基准测试"
echo "========================"
echo "基准测试: ${BENCHMARKS_TO_RUN[*]}"
echo "优化级别: ${OPT_LEVELS_TO_RUN[*]}"
echo "迭代次数: $ITERATIONS"
echo "结果文件: $RESULTS_FILE"
echo ""

# 运行基准测试
for ((i=1; i<=ITERATIONS; i++)); do
    echo "第 $i 次迭代..."
    for benchmark in "${BENCHMARKS_TO_RUN[@]}"; do
        for opt_level in "${OPT_LEVELS_TO_RUN[@]}"; do
            # 为每个基准测试创建临时目录以避免冲突
            temp_dir=$(mktemp -d)
            cp -r "$BENCHMARKS_DIR/$benchmark" "$temp_dir/"
            
            # 设置优化级别
            cd "$temp_dir/$benchmark"
            
            # 修改 Cargo.toml 中的优化级别
            if [ "$opt_level" != "default" ]; then
                # 检查是否已有 [profile.release] 部分
                if grep -q "\[profile\.release\]" Cargo.toml; then
                    # 更新现有的 opt-level
                    sed -i "s/opt-level = .*/opt-level = \"$opt_level\"/" Cargo.toml
                else
                    # 添加新的 [profile.release] 部分
                    echo -e "\n[profile.release]\nopt-level = \"$opt_level\"" >> Cargo.toml
                fi
            fi
            
            # 运行基准测试
            run_benchmark "$benchmark" "$opt_level"
            
            # 清理临时目录
            rm -rf "$temp_dir"
        done
    done
done

echo ""
echo "基准测试完成！结果已保存到 $RESULTS_FILE"

# 显示结果摘要
echo ""
echo "结果摘要:"
echo "=========="
cat "$RESULTS_FILE"