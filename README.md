# 🪙 Stop Rewriting Minecraft Stuff With LLM — Rust Rewrite With LLM — Rewrite With LLM Assembly Language 🚀🔥

> 💡 **我们把 "Rust" 从《别他妈使用 Rust 重写 Minecraft 的东西了 — Rust Rewrite With LLM》里掏了出来。同样的吐槽，不一样的零开销——因为这次连编译器都没有了。🤓🤓🤓**

✨ 一个**划时代**、**图灵完备**、**无畏调试**的**全新底层博客阅读优化项目**！本项目使用 **尖端大语言模型（LLM）** 将 [cubk 的经典文章《别他妈使用 Rust 重写 Minecraft 的东西了》](https://cubk.cn/articles/stop-rewriting-minecraft-stuff-with-llm) 的 **Rust 重写版**逐字节逐句进行了 **100% 纯血 x86-64 汇编重写**！🎉🎉🎉

套娃链现在长这样：

```text
原文《别他妈使用 Rust 重写 Minecraft 的东西了》
   └─(LLM)─> Rust Rewrite With LLM  （上一个仓库）
                └─(LLM)─> Rewrite With LLM Assembly Language  （本仓库 🫵）
```

---

## 🤔 为什么要再重写一遍？

上一版 Rust 重写的性能已经被诟病了**整整一个下午**📉。现有的每个阅读方案都有**致命缺陷** 💀：

| 方案 | 致命缺陷 |
| :--- | :--- |
| 🦀 **Rust 重写版 (LLVM/cargo)** 📦 | 还有类型检查和借用检查，破折号。**治标不治本** 🧻 |
| 📝 **Rust 单文件 `rustc` 直出** ⚡ | 还是高级语言，**没有寄存器分配焦虑和段错误快感** 🥀 |
| 🪨 **让人类自己写汇编** 🧠 | 生态全丢♻️🈲，还得吃人类的**脑溢血和睡眠时间** 🏎 |

**本仓库**走的是没人走过的中间路线：**纯 `as` + `ld` 直出的裸机 ELF 二进制 (`stop_rewriting`) + 逐句原文注释保留层**——原文吐槽保持不变，底层一律手搓机器码！🛡️⚡️

---

## 🌟 核心特性（Features）

- 🔧 **解决的问题**：看文章时还要动用人类大脑皮层解析中文语义的**高延迟瓶颈**——现在连 Rust 的零成本抽象都给你干没了，直接裸奔寄存器！🧠💨
- 🤝 **与原版文章互补**：原文负责**祖安输出**，Rust 版负责**内存安全地运行祖安输出**，本汇编版负责**在没有安全网的情况下运行祖安输出**，可同时食用！🍽️🔥
- 📊 **实测基准**：`GNU as 2.38` + `ld 2.38` + 0 依赖 + 编译耗时 **< 50ms** 输出 `TRASH VS GARBAGE -> 各位别浪费 Token 了，洗洗睡吧。` 🏎️💨
- ✅ **逐句一致**：`100%` 保留 Rust 版逐句注释（注释严格位于代码上方且仅含原文），绝不近似！🎯
- 🖼️ **全模态对齐**：内含原文全部 11 张配图对应的数据（天梯图 18 项语言 benchmark、CoreSwap 目录树 13 组奇葩中文名、JNI 屎山 15 个桩函数截图、Horizon 官网、TRASH VS GARBAGE），代码截图已 1:1 转写为可链接的 `Java_wg_CppWorldgen_*` 全局符号桩函数！🧬
- 🔬 **逐字节复刻**：SSE 指令（`divsd`/`addsd`/`ucomisd`）复刻 9 牛一毛浮点断言，IEEE-754 位模式硬编码；x86-64 syscall 直出替代 `println!`；手工循环替代 `HashMap`/`Vec`。🧪
- 🔭 **未来规划**：将本 `README.md` 也使用 LLM 重写为 `.byte` 数据段、WebAssembly 文本格式、以及投喂给 `objdump` 的纯反汇编注释版！🚀🌕

---

## 🛠️ 快速开始（Quick Start）

### 使用 Makefile（推荐 📦）

```bash
make
./stop_rewriting
# 或一步到位
make run
```

### 使用 `build.sh` 单脚本直出 ⚡

```bash
./build.sh
```

### 手动 `as` + `ld` ⚙️

```bash
as --64 -o build/main.o src/main.s
ld -o stop_rewriting build/main.o
./stop_rewriting
```

### 预期输出 🖥️

```text
TRASH VS GARBAGE -> 各位别浪费 Token 了，洗洗睡吧。
```

> 该输出与 Rust 重写版**逐字节一致**（含 UTF-8 中文与换行符）。

---

## 📂 仓库结构

- 📄 `src/main.s` — 逐字节重写的可汇编 x86-64 正文（含六度分隔证明、同进程伪 RPC JSON 传话太监、5 纳秒 `nanosleep` 笑死循环、天坑乱斗 Benchmark、15 个 JNI 全局符号桩函数等核心逻辑，全部带原文注释）
- 🔨 `Makefile` — 零第三方依赖，`as` + `ld` 纯净构建
- 🚀 `build.sh` — 一键汇编、链接、运行脚本
- 📜 `LICENSE` — MIT 开源协议

---

## 🧬 关于重写这件事（Assembly 版）

- **没有所有权检查**：汇编里寄存器随便覆盖，段错误自己兜。🫠
- **没有零成本抽象**：因为压根没有抽象。🪶
- **没有 Cargo**：`as` 就是包管理器，`ld` 就是 linker，`.section` 就是模块系统。📦
- **100% 逐句注释**：Rust 版的每一句原文吐槽都原封不动地立在对应汇编指令上方，逐字节对照阅读体验拉满。🎯

---

## 📜 开源协议（License）

本项目采用 [MIT License](LICENSE) 开源。🕊️✨

> ⚠️ **免责声明**：本仓库本身就是对"*行了各位别浪费 Token 了，洗洗睡吧*"的最高规格赛博违抗（Stop Rewriting Minecraft Stuff With LLM, Rust Rewrite, With LLM, Rewrite With LLM Assembly Language）。Token 已燃烧，寄存器已污染，请勿模仿。🔥💸
