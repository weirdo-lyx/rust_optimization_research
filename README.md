# Rust 编译器优化研究

本研究项目旨在测试不同优化级别对 Rust 编译时间和二进制大小的影响，特别关注嵌入式系统和通用应用程序的性能差异。

## 项目结构

```
rust_optimization_research/
├── benchmarks/                # 基准测试程序
│   ├── ripgrep-14.1.1/       # ripgrep 文本搜索工具
│   ├── serde-1.0.219/        # Rust 序列化/反序列化库
│   ├── tokio-webpush-simple/ # Tokio 异步运行时示例
│   └── stm32f4-0.15.1/       # STM32F4 微控制器 HAL 库
├── results/                   # 测试结果
├── rust_optimization_benchmark.sh  # 基准测试脚本
└── README.md                  # 本文件
```

## 基准测试说明

### 1. ripgrep-14.1.1
- **类型**: 命令行工具
- **描述**: 高性能文本搜索工具，使用正则表达式
- **特点**: 复杂的依赖关系，包含多种优化技术

### 2. serde-1.0.219
- **类型**: Rust 库
- **描述**: 流行的序列化和反序列化框架
- **特点**: 大量泛型代码，编译时开销大

### 3. tokio-webpush-simple
- **类型**: 异步网络应用
- **描述**: 使用 Tokio 异步运行时的 Web 推送服务示例
- **特点**: 异步编程，复杂的状态机

### 4. stm32f4-0.15.1
- **类型**: 嵌入式库 (no_std)
- **描述**: STM32F4 微控制器的硬件抽象层
- **特点**: 
  - 针对资源受限环境设计
  - 使用 `#![no_std]` 属性
  - 目标架构: ARM Cortex-M (thumbv7em-none-eabihf)
  - 包含硬件寄存器访问和中断处理

## 使用方法

### 运行所有基准测试
```bash
./rust_optimization_benchmark.sh
```

### 运行特定基准测试
```bash
./rust_optimization_benchmark.sh -b ripgrep-14.1.1
```

### 测试特定优化级别
```bash
./rust_optimization_benchmark.sh -o 2
```

### 多次迭代测试
```bash
./rust_optimization_benchmark.sh -i 3
```

## 优化级别说明

- **0**: 无优化，最快编译速度
- **1**: 基本优化
- **2**: 默认优化级别，平衡编译时间和性能
- **3**: 最高性能优化，最长编译时间
- **s**: 优化二进制大小
- **z**: 最大程度优化二进制大小

## 研究目标

1. 比较不同优化级别对编译时间的影响
2. 分析优化级别对二进制大小的影响
3. 研究嵌入式系统与通用应用程序在优化方面的差异
4. 为 Rust 编译器优化提供实证数据

## 结果分析

测试结果将以 CSV 格式保存在 `results/` 目录中，包含以下字段：
- Benchmark: 基准测试名称
- Optimization Level: 优化级别
- Compile Time (s): 编译时间（秒）
- Binary Size (bytes): 二进制大小（字节）

可以使用电子表格软件或数据分析工具进一步处理这些结果。

## 注意事项

1. 确保已安装 Rust 工具链和必要的目标架构（对于嵌入式测试）
2. 对于 STM32F4 测试，需要安装 ARM Cortex-M 目标：
   ```bash
   rustup target add thumbv7em-none-eabihf
   ```
3. 测试可能需要较长时间，特别是高优化级别的测试
4. 建议在专用机器上运行测试，避免其他进程干扰结果