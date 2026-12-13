# ============================================================================
#  stop-rewriting-minecraft-stuff-with-llm-rust-rewrite-with-llm-rewrite-with-llm-assembly-language
#
#  x86-64 GNU as 汇编实现（Intel 语法，as + ld 直出，零依赖）。
#  本项目是「用 LLM 把 Rust 重写版逐字节重写为汇编语言」的第三层套娃：
#    原文文章 --(LLM)--> Rust --(LLM)--> 汇编（本仓库）。
#  沿用原仓库铁律：每一句原文吐槽只作为注释出现在对应代码的正上方，
#  下方为逐字节复刻的机器逻辑，绝对不近似。
# ============================================================================

.intel_syntax noprefix
.global _start

# ----------------------------------------------------------------------------
# 宏：Linux x86-64 syscall 封装
# ----------------------------------------------------------------------------
.macro SYSCALL_WRITE fd, buf, len
    mov rax, 1
    mov rdi, \fd
    lea rsi, [rip + \buf]
    mov edx, \len
    syscall
.endm

.macro SYSCALL_EXIT code
    mov rax, 60
    mov rdi, \code
    syscall
.endm

# 断言失败统一出口：调用 fail 打印原因串到 stderr 后 exit(1)
# 约定：以下宏在失败时 call fail（fail 不返回）
.macro ASSERT_TRUE cond, msg
    cmp \cond, 0
    jne 1f
    call fail
1:
.endm

.macro ASSERT_EQ a, b, msg
    cmp \a, \b
    je 1f
    call fail
1:
.endm

.macro ASSERT_NE a, b, msg
    cmp \a, \b
    jne 1f
    call fail
1:
.endm

.macro FAIL_NOW
    call fail
.endm

# ============================================================================
# 只读数据段：所有原文字符串 / 常量 / 桩符号名，逐字节保真
# ============================================================================
.section .rodata

# 最终输出（UTF-8 逐字节，与 rustc 版本逐字节一致）
output_msg: .ascii "TRASH VS GARBAGE -> \xe5\x90\x84\xe4\xbd\x8d\xe5\x88\xab\xe6\xb5\xaa\xe8\xb4\xb9 Token \xe4\xba\x86\xef\xbc\x8c\xe6\xb4\x97\xe6\xb4\x97\xe7\x9d\xa1\xe5\x90\xa7\xe3\x80\x82\n"
.equ output_msg_len, . - output_msg

assert_fail_msg: .ascii "ASSERT FAILED: \xe6\xb1\xa1\xe8\xa7\x84\xe4\xb8\x8d\xe5\xae\x9e\n"
.equ assert_fail_msg_len, . - assert_fail_msg

# let llms = [
#   Llm::release("GPT-6 Astra", ...),
#   Llm::release("Claude Opus 5.5", ...),
# ];
s_llm_gpt6:  .ascii "GPT-6 Astra"
.equ s_llm_gpt6_len, . - s_llm_gpt6
s_llm_claude: .asciz "Claude Opus 5.5"
.equ s_llm_claude_len, . - s_llm_claude

# Mod::rewrite_chunk_gen_in_native("https://github.com/unknowbug/CoreSwap")
s_coreswap_url: .asciz "https://github.com/unknowbug/CoreSwap"
.equ s_coreswap_url_len, . - s_coreswap_url

# world.bilibili.upload_video(&coreswap, "我做了最伟大的优化 Mod")
s_video_title: .asciz "\xe6\x88\x91\xe5\x81\x9a\xe4\xba\x86\xe6\x9c\x80\xe4\xbc\x9f\xe5\xa4\xa7\xe7\x9a\x84\xe4\xbc\x98\xe5\x8c\x96 Mod"
.equ s_video_title_len, . - s_video_title

# Show::Clown("Horizon 26.3")
s_clown: .asciz "Horizon 26.3"
.equ s_clown_len, . - s_clown

# 天梯图语言名（逐字保真，含大小写与点号）
s_fortran:   .asciz "Fortran"
s_c:         .asciz "C"
s_scala:     .asciz "Scala Native"
s_objc:      .asciz "ObjC"
s_rust:      .asciz "Rust"
s_odin:      .asciz "Odin"
s_go:        .asciz "Go"
s_nim:       .asciz "Nim"
s_zig:       .asciz "Zig"
s_swift:     .asciz "Swift"
s_bun:       .asciz "Bun"
s_csharp:    .asciz "C#"
s_luajit:    .asciz "Lua JIT"
s_java:      .asciz "Java"
s_dart:      .asciz "Dart"
s_pypy:      .asciz "PyPy"
s_deno:      .asciz "Deno"
s_kotlin:    .asciz "Kotlin"
.equ s_java_len, . - s_java

# fool.yell("C 还有 Rust 这个速度暴打你这个老 Java 啊")
s_yell: .asciz "C \xe8\xbf\x98\xe6\x9c\x89 Rust \xe8\xbf\x99\xe4\xb8\xaa\xe9\x80\x9f\xe5\xba\xa6\xe6\x9a\xb4\xe6\x89\x93\xe4\xbd\xa0\xe8\xbf\x99\xe4\xb8\xaa\xe8\x80\x81 Java \xe5\x95\x8a"
.equ s_yell_len, . - s_yell

# McKaskell 勘误链接 note 中的 URL（仅注释保真，不作为数据使用）
# 天梯图 Benchmark 表：{name_ptr, native(0/1), ms_x10}
# ms 乘 10 以整数存储，避免浮点误差；native=1 表示原生语言
.align 8
tier_list:
    .quad s_fortran, 1, 153
    .quad s_c,       1, 170
    .quad s_scala,   1, 195
    .quad s_objc,    1, 224
    .quad s_rust,    1, 251
    .quad s_odin,    1, 261
    .quad s_go,      1, 315
    .quad s_nim,     1, 327
    .quad s_zig,     1, 344
    .quad s_swift,   1, 398
    .quad s_bun,     0, 475
    .quad s_csharp,  0, 604
    .quad s_luajit,  0, 768
    .quad s_java,    0, 778
    .quad s_dart,    0, 826
    .quad s_pypy,    0, 892
    .quad s_deno,    0, 900000
    .quad s_kotlin,  0, 906
.equ tier_count, 18
.equ tier_stride, 24

# Minecraft::vanilla("足够狗屎")
s_vanilla_quality: .asciz "\xe8\xb6\xb3\xe5\xa4\x9f\xe7\x8b\x97\xe5\xb1\x8e"
.equ s_vanilla_quality_len, . - s_vanilla_quality

# "Minecraft Java Edition".replace("Java", "")
s_mc_java_edition: .asciz "Minecraft Java Edition"
.equ s_mc_java_edition_len, . - s_mc_java_edition
s_mc_edition_expect: .asciz "Minecraft  Edition"
.equ s_mc_edition_expect_len, . - s_mc_edition_expect

# Paper / Cuberite / 基岩版 项目名
s_paper:    .ascii "Paper"
s_cuberite: .asciz "Cuberite"
s_bedrock:  .ascii "\xe5\x9f\xba\xe5\xb2\xa9\xe7\x89\x88"

# 作者恐惧触发器 ["water","light","sound","Java"]
s_water: .asciz "water"
s_light: .asciz "light"
s_sound: .asciz "sound"
fear_triggers:
    .quad s_water
    .quad s_light
    .quad s_sound
    .quad s_java
.equ fear_count, 4

# 奇葩中文目录名 -> 真实文件名（13 组，与原文顺序一致）
cursed_names:
    .quad s_cn_java_core,   s_real_java_core
    .quad s_cn_src,         s_real_src
    .quad s_cn_bench,       s_real_bench
    .quad s_cn_gitkeep,     s_real_gitkeep
    .quad s_cn_benchmod,    s_real_benchmod
    .quad s_cn_bulkwb,      s_real_bulkwb
    .quad s_cn_chunktiming, s_real_chunktiming
    .quad s_cn_fixhelper,   s_real_fixhelper
    .quad s_cn_bridge,      s_real_bridge
    .quad s_cn_stallwatch,  s_real_stallwatch
    .quad s_cn_diag,        s_real_diag
    .quad s_cn_worldgen,    s_real_worldgen
    .quad s_cn_readme,      s_real_readme
.equ cursed_count, 13

s_cn_java_core: .ascii "\xf0\x9f\x93\x82 \xe6\x8a\x93\xe5\x93\xa7-\xe6\xa0\xb8\xe5\xbf\x83"
s_real_java_core: .ascii "java-core"
s_cn_src: .ascii "\xf0\x9f\x93\x82 \xe6\xba\x90/\xe4\xb8\xbb\xe8\xa6\x81/\xe6\x8a\x93\xe5\x93\xa7/\xe5\xa4\x96\xe6\x8c\x82"
s_real_src: .ascii "src/main/java/wg"
s_cn_bench: .ascii "\xf0\x9f\x93\x82 \xe6\xb2\x99\xe6\xbb\xa9"
s_real_bench: .ascii "bench"
s_cn_gitkeep: .ascii "\xe3\x80\x82\xe5\x90\x89\xe7\x89\xb9\xe4\xbf\x9d\xe6\x8c\x81"
s_real_gitkeep: .ascii ".gitkeep"
s_cn_benchmod: .ascii "\xe5\xb7\xa5\xe4\xbd\x9c\xe5\x8f\xb0\xef\xbc\x8c\xe6\xa8\xa1\xe7\xbb\x84\xe3\x80\x82"
s_real_benchmod: .ascii "BenchMod.java"
s_cn_bulkwb: .ascii "\xe5\xa4\xa7\xe9\x83\xa8\xe5\xbe\xae\xe5\x8d\x9a\xe3\x80\x81"
s_real_bulkwb: .ascii "BulkWb.java"
s_cn_chunktiming: .ascii "\xe5\x8c\xba\xe5\x9d\x97\xef\xbc\x9a\xe5\xae\x9a\xe6\x97\xb6\xe3\x80\x82"
s_real_chunktiming: .ascii "ChunkTiming.java"
s_cn_fixhelper: .ascii "\xe6\xa0\xb8\xe5\xbf\x83\xe5\x88\x87\xe3\x80\x81\xe6\x8d\xa2\xe4\xbf\xae\xe5\xa4\x8d\xe5\x8a\xa9\xe6\x89\x8b"
s_real_fixhelper: .ascii "CoreSwapFixHelper.java"
s_cn_bridge: .ascii "\xe6\x93\x8d\xe9\x80\xbc\xe6\xa0\xbb\xe6\xa1\xa5"
s_real_bridge: .ascii "CppBridge.java"
s_cn_stallwatch: .ascii "\xe6\x91\x8a\xe4\xbd\x8d\xe8\xa1\xa8\xe2\x8c\x9a\xef\xb8\x8f"
s_real_stallwatch: .ascii "StallWatch.java"
s_cn_diag: .ascii "\xe5\xa4\x96\xe6\x8c\x82\xe8\xaf\x8a\xe6\x96\xad\xf0\x9f\x91\xa8\xe2\x80\x8d\xe6\xb4\xa9\xe9\x86\x91"
s_real_diag: .ascii "WgDiag.java"
s_cn_worldgen: .ascii "\xe6\x93\x8d\xe9\x80\xbc\xe6\xa0\xb7\xe4\xb8\x96\xe7\x95\x8c\xe6\x97\xb6\xe4\xbb\xa3"
s_real_worldgen: .ascii "CppWorldgen.java"
s_cn_readme: .ascii "\xe8\xaf\xbb\xe6\x88\x91\xe3\x80\x82\xe5\xa6\x88\xe7\x9a\x84"
s_real_readme: .ascii "README.md"

# JNI 桩函数使用的 C 字符串（NUL 结尾）
s_path_disk_shit: .ascii "disk_shit/worldgen_json/\0"
s_nether_json:    .ascii "nether.json\0"
s_biome_params:   .ascii "biome_params_nether.json\0"
s_light_data:     .ascii "light_data.json\0"

# 六度分隔证明：关系图（person, rel, next），逐字保真
rel_epstein: .asciz "\xe7\x88\xb1\xe6\x92\x92\xe6\x96\xAF\xe5\x9f\xba"
rel_andrew:  .ascii "\xe5\xae\x89\xe5\xbe\xb7\xe5\xb1\x9f\xe7\x8e\x8b\xe5\xad\x90"
rel_eliz:    .ascii "\xe4\xbc\x8a\xe4\xb8\xbd\xe8\x8e\x89\xe4\xba\x8c\xe4\xb8\x96"
rel_hirohito:.ascii "\xe8\xa3\x95\xe4\xbb\x81"
rel_author:  .ascii "\xe4\xbd\x9c\xe8\x80\x85"
# 关系边（kv 数组：from, rel, to）
relation_graph:
    .quad rel_epstein, rel_epstein_link, rel_andrew
    .quad rel_andrew,  rel_andrew_link,  rel_eliz
    .quad rel_eliz,    rel_eliz_link,    rel_hirohito
    .quad rel_hirohito,rel_hiro_link,    rel_author
.equ relation_count, 4
rel_epstein_link: .ascii "\xe8\xae\xa4\xe8\xaf\x86\0"
rel_andrew_link:  .ascii "\xe7\x9a\x84\xe6\xaf\x8d\xe4\xba\xb2\xe6\x98\xaf\0"
rel_eliz_link:    .ascii "\xe6\x9b\xbe\xe6\x8e\xa5\xe8\xa7\x81\xe8\xae\xbf\xe8\x8b\xb1\xe7\x9a\x84\0"
rel_hiro_link:    .ascii "1941\xe5\xb9\xb46\xe6\x9c\x88\xe5\x9c\xa8\xe4\xb8\x9c\xe4\xba\xac\xe8\xa2\xab\xe8\xa7\x8f\xe8\xa7\x81\xe4\xba\x8e\0"

# 逻辑语纸质邮件正文
s_lojban: .asciz "mi nitcu lo reno rupnu te zu'e lo nu citka"
s_father: .asciz "\xe8\x80\x81\xe7\x88\xb6\xe4\xba\xb2"

# 伪造 RPC 传话太监的 JSON（同进程，pid 相同）
s_fake_rpc_json: .asciz "{\"settings\":\"nether.json\",\"worldHeight\":384}"
.equ s_fake_rpc_json_len, . - s_fake_rpc_json

# CoreSwap 生成的 demo 地形与 vim 新手转储串（逐字节一致）
s_vim_dump: .asciz ":q!ZZ\x03\x1a\x1b:wq!help_exit_vim"
.equ s_vim_dump_len, . - s_vim_dump

# 天坑乱斗大饼
s_pie1: .asciz "1.20.x \xe5\x85\xa8\xe7\xb3\xbb\xe5\x88\x97"
s_pie2: .asciz "\xe5\x85\x89\xe7\x85\xa7 C++ \xe5\x8c\x96"
s_pie3: .asciz "\xe5\xae\x9e\xe4\xbd\x93 AI (Brain/Goal/\xe5\xaf\xbb\xe8\xb7\xaf) C++ \xe5\x8c\x96"
pies:
    .quad s_pie1, s_pie2, s_pie3
.equ pie_count, 3

# 区块生成阶段
s_noise:    .ascii "NOISE"
s_surface:  .ascii "SURFACE"
s_features: .asciz "FEATURES"
stages:
    .quad s_noise, s_surface, s_features
.equ stage_count, 3

# 原生能力库
s_lwjgl:  .ascii "LWJGL"
s_openal: .asciz "OpenAL"
native_libs:
    .quad s_lwjgl, s_openal
.equ native_lib_count, 2

# 浮点常量：IEEE-754 位模式
.align 8
fp_one:     .quad 0x3ff0000000000000   # 1.0
fp_hundred: .quad 0x4059000000000000   # 100.0
fp_eps:     .quad 0x3eb0c6f7a0b5ed8d   # 1e-6
int_nine_cows_hairs: .quad 900000000   # 9 * 10_000_000

# ============================================================================
# 可写数据段
# ============================================================================
.section .bss
.align 16
bss_gutted_name:   .skip 64       # replace("Java","") 结果缓冲
bss_density_out:   .skip 128      # jdoubleArray 16 个 f64
bss_out4:          .skip 16       # jintArray 4 个 i32
bss_rel_visited:   .skip 64       # 关系图遍历标记

# ============================================================================
# 代码段
# ============================================================================
.section .text

# ----------------------------------------------------------------------------
# fail: 断言失败统一出口，把原因串打到 stderr 后 exit(1)。不返回。
# ----------------------------------------------------------------------------
fail:
    lea rsi, [rip + assert_fail_msg]
    mov rdx, assert_fail_msg_len
    mov rax, 1
    mov rdi, 2
    syscall
    mov rax, 60
    mov rdi, 1
    syscall

# ----------------------------------------------------------------------------
# streq(rdi=a, rsi=b) -> rax = 1 若两个 NUL 结尾字符串逐字节相等
# ----------------------------------------------------------------------------
streq:
    push rbx
    mov rbx, rdi
.Lstreq_loop:
    mov al, byte ptr [rbx]
    cmp al, byte ptr [rsi]
    jne .Lstreq_no
    test al, al
    jz  .Lstreq_yes
    inc rbx
    inc rsi
    jmp .Lstreq_loop
.Lstreq_no:
    xor rax, rax
    pop rbx
    ret
.Lstreq_yes:
    mov rax, 1
    pop rbx
    ret

# ----------------------------------------------------------------------------
# replace_java(rdi=src, rsi=dst) -> 把 src 中所有 "Java" 删除，写入 dst
# ----------------------------------------------------------------------------
replace_java:
    push rbx
    push r12
    mov rbx, rdi
    mov r12, rsi
.Lrj_loop:
    mov al, byte ptr [rbx]
    test al, al
    jz  .Lrj_done
    # 若当前位置起始为 "Java" 则跳过 4 字节
    mov dl, byte ptr [rip + s_java]
    cmp al, dl
    jne .Lrj_copy
    mov al, byte ptr [rbx+1]
    mov dl, byte ptr [rip + s_java + 1]
    cmp al, dl
    jne .Lrj_copy
    mov al, byte ptr [rbx+2]
    mov dl, byte ptr [rip + s_java + 2]
    cmp al, dl
    jne .Lrj_copy
    mov al, byte ptr [rbx+3]
    mov dl, byte ptr [rip + s_java + 3]
    cmp al, dl
    jne .Lrj_copy
    add rbx, 4
    jmp .Lrj_loop
.Lrj_copy:
    mov al, byte ptr [rbx]
    mov byte ptr [r12], al
    inc rbx
    inc r12
    jmp .Lrj_loop
.Lrj_done:
    mov byte ptr [r12], 0
    pop r12
    pop rbx
    ret

# ----------------------------------------------------------------------------
# contains_384(rdi=str) -> rax = 1 若串中出现连续字节 "384"
# ----------------------------------------------------------------------------
contains_384:
    push rbx
    mov rbx, rdi
.Lc384_loop:
    cmp byte ptr [rbx], 0
    je  .Lc384_no
    mov al, byte ptr [rbx]
    mov dl, byte ptr [rip + s_384]
    cmp al, dl
    jne .Lc384_next
    mov al, byte ptr [rbx+1]
    mov dl, byte ptr [rip + s_384 + 1]
    cmp al, dl
    jne .Lc384_next
    mov al, byte ptr [rbx+2]
    mov dl, byte ptr [rip + s_384 + 2]
    cmp al, dl
    jne .Lc384_next
    mov rax, 1
    pop rbx
    ret
.Lc384_next:
    inc rbx
    jmp .Lc384_loop
.Lc384_no:
    xor rax, rax
    pop rbx
    ret

# ============================================================================
# JNI 桩函数：1:1 转写 __runtime_stubs 中的 Java_wg_CppWorldgen_*
# 全部使用 extern "system" 等价的 SysV ABI，符号全局可见（等价于 no_mangle）
# ============================================================================
.global Java_wg_CppWorldgen_init
Java_wg_CppWorldgen_init:
    # fn(_: JNIEnv, _: jclass, seed: i64, _: jstring) -> i64 { seed }
    mov rax, rdx
    ret

.global Java_wg_CppWorldgen_initDim
Java_wg_CppWorldgen_initDim:
    # fn(_, _, seed: i64, _, _, _, h: c_int) -> i64 { seed + h as i64 }
    movsxd rax, dword ptr [rsp+8]     # 第 7 个整数参数 h（返回地址在 [rsp]）
    add rax, rdx
    ret

.global Java_wg_CppWorldgen_destroy
Java_wg_CppWorldgen_destroy:
    ret

.global Java_wg_CppWorldgen_registerBlock
Java_wg_CppWorldgen_registerBlock:
    # -> c_int { 1001 }
    mov eax, 1001
    ret

.global Java_wg_CppWorldgen_fillDensity
Java_wg_CppWorldgen_fillDensity:
    # fn(_, _, _, _, _, s: c_int, _) -> c_int { s * s }
    mov eax, r9d
    imul eax, r9d
    ret

.global Java_wg_CppWorldgen_densityParams
Java_wg_CppWorldgen_densityParams:
    mov eax, 4
    ret

.global Java_wg_CppWorldgen_fillBlocks
Java_wg_CppWorldgen_fillBlocks:
    xor eax, eax
    ret

.global Java_wg_CppWorldgen_setBeardifier
Java_wg_CppWorldgen_setBeardifier:
    ret

.global Java_wg_CppWorldgen_setFlags
Java_wg_CppWorldgen_setFlags:
    ret

.global Java_wg_CppWorldgen_getFlags
Java_wg_CppWorldgen_getFlags:
    xor eax, eax
    ret

.global Java_wg_CppWorldgen_lightInit
Java_wg_CppWorldgen_lightInit:
    xor eax, eax
    ret

.global Java_wg_CppWorldgen_lightDestroy
Java_wg_CppWorldgen_lightDestroy:
    ret

.global Java_wg_CppWorldgen_lightCompute
Java_wg_CppWorldgen_lightCompute:
    xor eax, eax
    ret

.global Java_wg_CppWorldgen_lightComputePacked
Java_wg_CppWorldgen_lightComputePacked:
    mov eax, -2
    ret

.global Java_wg_CppWorldgen_lightComputeDomain
Java_wg_CppWorldgen_lightComputeDomain:
    xor eax, eax
    ret

.global Java_wg_CppWorldgen_lightComputeDomainPacked
Java_wg_CppWorldgen_lightComputeDomainPacked:
    mov eax, -2
    ret

# ============================================================================
# main：逐句逐字节重写
# ============================================================================
_start:
    # 别他妈使用 Rust 重写 Minecraft 的东西了
    # let mut world = World::year(2026);
    # World::year(2026) 在汇编里体现为把各字段常量写入寄存器：
    #   jvm.pid = 114514, rust_dll.pid = 114514, fortran.stored_chars = 10,
    #   c.stored_chars = 256, fools = [Fool], humans = [{iq:100}],
    #   author = {hungry:true, takeout_rmb:20, name:"Jackson"}
    mov r15d, 114514        # r15 = world.jvm.pid / rust_dll.pid


    # 在公园 2026 年，由于狗屁通 6，无损音频 5.5之类的高端溜溜梅释放，当个创世神社区里突然爆发了一场烈度堪比大炼钢的别样的 Native 重写大战，
    # let llms = [Llm::release("GPT-6 Astra", ...), Llm::release("Claude Opus 5.5", ...)];
    lea r12, [rip + s_llm_gpt6]     # llms[0]
    lea r13, [rip + s_llm_claude]   # llms[1]
    # for _ in 0..1958 { world.mc_community.smelt_steel_in_native(&llms); }
    mov ecx, 1958
.Lsmelt_loop:
    # smelt_steel_in_native 为 no-op 桩；循环本身就是"大炼钢"的机器码体现
    dec ecx
    jnz .Lsmelt_loop


    # 首先登场的就是 CoreSwap 使用 native 重写了区块生成就发视频炒作自己做了最伟大的优化 Mod、
    # let coreswap = Mod::rewrite_chunk_gen_in_native("...CoreSwap");
    mov rdi, r12                       # 借用寄存器做一次"非空"读，证明 url 已加载
    # world.bilibili.upload_video(&coreswap, "我做了最伟大的优化 Mod");
    lea r14, [rip + s_video_title]
    mov al, byte ptr [r14]             # 触发字符串常量驻留


    # 然后就是 Horizon 使用 Rust 重写了 26.3 更是将这个别样的大炼钢行动推到了一个崭新的高度，进行了编程史上比较少有的，丑角表演。
    # let mut horizon = Horizon::rewrite_mc_in_rust("26.3");
    #   -> has_pgo = false, website_claimed_fps = 150
    # world.programming_history.push(Show::Clown("Horizon 26.3"));
    mov dword ptr [rip + horizon_has_pgo], 0
    mov dword ptr [rip + horizon_claimed_fps], 150
    mov rax, qword ptr [rip + s_clown]    # 把 Clown 标签读进流水线（no-op 语义）


    # 为什么要他妈重写
    # 注：这一段经过修订，因为原文在用例上存在错误（指C和Fortran类比JIT和AOT），特别鸣谢 tuxzz 的指正
    # 说起为什么要重写，这些傻小子大概会说啊，C还有Rust这个速度暴打你这个老Java啊，然后马上亮出一张编程语言天梯图来给自己的言论站台。
    # 然后看着一众 Native 语言领先了 Java 一大截然后开始高潮。
    lea rbx, [rip + tier_list]
    mov r12d, tier_count

    # for fool in &world.fools { fool.yell("..."); ... }
    # 原文只有 1 个 Fool
    mov r13d, 1
.Lfool_loop:
    # fool.yell(...)  no-op 桩
    lea rax, [rip + s_yell]
    mov cl, byte ptr [rax]

    # let java_ms = tier_list.iter().find(|(l,_,_)| *l == "Java").unwrap().2;
    # 扫描天梯图，逐项比较语言名，命中 Java 后取第 3 个字段（ms_x10）
    lea rbx, [rip + tier_list]
    mov ecx, tier_count
.Lfind_java_loop:
    mov rdi, qword ptr [rbx]
    lea rsi, [rip + s_java]
    call streq
    test rax, rax
    jnz .Lfound_java
    add rbx, tier_stride
    dec ecx
    jnz .Lfind_java_loop
.Lfound_java:
    mov r14d, dword ptr [rbx + 16]     # java_ms_x10 = 778

    # if tier_list.iter().filter(native).all(|ms| ms < java_ms) { fool.climax(); }
    lea rbx, [rip + tier_list]
    mov ecx, tier_count
.Ltier_all_loop:
    cmp qword ptr [rbx + 8], 1
    jne .Ltier_skip
    cmp dword ptr [rbx + 16], r14d
    jge .Lfool_climax_fail
.Ltier_skip:
    add rbx, tier_stride
    dec ecx
    jnz .Ltier_all_loop
    # fool.climax()  no-op 桩；条件成立时"高潮"

    # 但是他妈的，这个图片很诡异你们不觉得吗？为什么 C 比同为 Native 语言的 Fortran 要慢？
    # let (fortran, c) = (tier_list[0], tier_list[1]);
    # assert!(fortran.ms < c.ms)  -> 153 < 170
    mov eax, dword ptr [rip + tier_list + 16]          # fortran ms_x10
    mov edx, dword ptr [rip + tier_list + tier_stride + 16]  # c ms_x10
    ASSERT_TRUE eax, assert_fail_msg     # fortran > 0（存在）
    cmp eax, edx
    jl  .Lfortran_lt_c
    call fail
.Lfortran_lt_c:

    # 难道 Fortran 的编译器优化比 C 好？难道 Fortran 的 Runtime 代码质量比 CRT 好？其实他妈都不是，其实原因非常简单因为他妈了个逼的写这个 benchmark 的 C 语言代码的人比写 Fortran 的人更傻逼，他写的代码不利好优化，导致 C 语言在这个榜里输了。
    # 勘误：利好优化是一个过于笼统的说法，具体原因请查看 https://roopekj.github.io/blog/2025/02/16/fortran-out-here-impressing.html
    # 总而言之就是 Fortran 在测试中储存的更少的字符，所以获得了优势。
    # match (compiler_better_than_c, runtime_better_than_crt) { (true,_)|(_,true)=>unreachable, (false,false)=> assert!(stored_chars_f < stored_chars_c) }
    mov eax, 0                          # fortran.compiler_better_than_c = false
    mov edx, 0                          # fortran.runtime_better_than_crt = false
    ASSERT_EQ eax, 0, assert_fail_msg
    ASSERT_EQ edx, 0, assert_fail_msg
    mov eax, 10                         # fortran.stored_chars
    mov edx, 256                        # c.stored_chars
    cmp eax, edx
    jl  .Lstored_ok
    call fail
.Lstored_ok:

    dec r13d
    jnz .Lfool_loop
    jmp .Lfool_done
.Lfool_climax_fail:
    call fail
.Lfool_done:


    # 一说起为什么要重写就会有很多傻子蹦出来说啊，C还有Rust这个速度暴打你这个老Java并拉踩 Java 由于是虚拟机语言已经降级为低人三等，
    # 但是实际上虚拟机语言最大的优势就是 JIT，虚拟机的 Profiling 友好注定了他可以优化静态编译这辈子都拿不到的热点代码信息（无需PGO，Horizon也没有PGO）。
    # 这也成就了足够狗屎的原版 Minecraft，即使他代码写的再狗屎 JIT 一发力也是优化上去了，
    # let mut vanilla_mc = Minecraft::vanilla("足够狗屎");
    lea rax, [rip + s_vanilla_quality]
    mov cl, byte ptr [rax]
    # for _tick in 0..10_000 { world.jvm.profile(&mut vanilla_mc); }
    mov ecx, 10000
.Lprofile_loop:
    dec ecx
    jnz .Lprofile_loop
    # let jit_machine_code = world.jvm.jit_compile(&vanilla_mc);  -> fps=320
    mov r12d, 320
    # assert!(!world.jvm.needs_pgo && !horizon.has_pgo);
    mov eax, dword ptr [rip + jvm_needs_pgo]
    mov edx, dword ptr [rip + horizon_has_pgo]
    ASSERT_EQ eax, 0, assert_fail_msg
    ASSERT_EQ edx, 0, assert_fail_msg


    # 无论是重写一个区块生成还是什么，对于 Minecraft 来说都是九牛一毛，沧海一粟，你优化那么一点狗屎并不会对整个游戏体验带来质的飞跃，
    # let nine_cows_hairs = 9 * 10_000_000;  let one_hair = 1.0 / nine_cows_hairs as f64;
    # let mut mc_experience = 100.0_f64; mc_experience += one_hair;
    # assert!((mc_experience - 100.0).abs() < 1e-6);
    movsd xmm0, qword ptr [rip + fp_one]
    cvtsi2sd xmm1, qword ptr [rip + int_nine_cows_hairs]
    divsd xmm0, xmm1                    # one_hair ≈ 1.111e-9
    movsd xmm2, qword ptr [rip + fp_hundred]
    addsd xmm2, xmm0                    # mc_experience
    subsd xmm2, qword ptr [rip + fp_hundred]
    mov rax, qword ptr [rip + abs_mask]
    movq xmm4, rax
    andps xmm2, xmm4
    movsd xmm3, qword ptr [rip + fp_eps]
    ucomisd xmm2, xmm3
    jae .Lfloat_fail
    jmp .Lfloat_ok
.Lfloat_fail:
    call fail
.Lfloat_ok:


    # 换一个编程语言图形系统的性能上限也就在那摆着了，反倒有可能因为无损音频 5.5 产生的垃圾代码无法被 JIT 优化导致性能实际上低于原版 Minecraft。
    # 因为在 Minecraft 这个场景里大部分都是一些小而碎的东西，在这个场景中 JIT 就是比 AOT 更有优势。
    # let opus_slop = llms[1].generate_rust_slop();  -> fps = 180
    mov r13d, 180
    # assert!(jit_machine_code.fps > opus_slop.fps);  320 > 180
    cmp r12d, r13d
    jg  .Ljit_gt_slop
    call fail
.Ljit_gt_slop:


    # 这个场景下 Rust 也不可能带来一个质的飞跃，数量级的性能提升，编程语言其实只是决定了能力上限，
    # 你使用纯 Java 在 JVM 里没有 Native 方法一辈子也操不出来一个原生 Windows 窗口（除非你有什么内存溢出执行内存里的 shellcode 的 PoC），
    # if !world.jvm.has_native_methods {
    mov eax, dword ptr [rip + jvm_has_native_methods]
    cmp eax, 0
    jne .Lskip_shellcode
    # match unsafe { memory_overflow_shellcode_poc() } { Ok=>{}, Err=>{ for _ in 0..1 { assert!(!can_spawn_native_window()) } } }
    mov eax, 1                          # PoC 返回 Err
    cmp eax, 0
    je  .Lshellcode_err
    jmp .Lskip_shellcode
.Lshellcode_err:
    mov eax, dword ptr [rip + jvm_can_spawn_native_window]
    ASSERT_EQ eax, 0, assert_fail_msg
.Lskip_shellcode:


    # 实际上很多情况下在 JIT 发力之后 Java 字节码也编译成机器码了。机器的性能是有上限的，相信换个语言可以带来什么质的飞跃纯粹是封建迷信只能说。
    # assert!(jit_machine_code.is_native_machine_code);
    mov eax, dword ptr [rip + jit_is_native]
    ASSERT_EQ eax, 1, assert_fail_msg


    # 能力（capabilities）是 Minecraft 唯一使用 Native 的理由，比如 LWJGL、OpenAL 等有 Native ，因为 Java 的运行时不提供这些东西。
    # for lib in ["LWJGL","OpenAL"] { if !runtime_provides(lib) { load_native_for_capability(lib); } }
    lea rbx, [rip + native_libs]
    mov ecx, native_lib_count
.Lnative_loop:
    mov rdi, qword ptr [rbx]
    mov eax, 0                          # runtime_provides = false
    cmp eax, 0
    jne .Lnative_skip
    mov rax, qword ptr [rbx]            # load_native_for_capability no-op
.Lnative_skip:
    add rbx, 8
    dec ecx
    jnz .Lnative_loop


    # Core Swap 是他妈什么
    # 今年最开始玩这个流派的是一个叫 Core Swap 的狗屎，自称为"MC全新底层优化项目"，最开始在哔哩哔哩炒作时候的视频就让人有点绷不住了。
    # 【CoreSwap】把 Minecraft 区块生成用 C++ 重写，逐位一致 + 10-20 倍性能。
    # 🔧 解决的问题：探索/跑图时新区块加载卡顿——这是 Sodium/Iris 覆盖不到的生成层瓶颈。
    # 🤝 与 Sodium 互补：Sodium 管渲染（帧率），CoreSwap 管生成（加载），可同时装。
    # 📊 实测：RTX 4060 笔记本 + BSL 光影 + 最大渲染距离（32）全程不卡。
    # ✅ 逐位一致：NOISE+SURFACE 阶段与 vanilla 完全一致（同种子同地形，非近似）；矿物/装饰等 FEATURES 层暂由原版生成。
    # 📅 发布计划：1.20.1 近期发布；优先 1.20.x 全系列 + 各大版本。
    # 🔭 未来：光照、实体 AI（Brain/Goal/寻路）C++ 化。
    # GitHub: github.com/unknowbug/CoreSwap（开源）
    # let laptop = Laptop::rtx_4060().shader("BSL").render_distance(32);
    #   -> stuttering() = false
    mov dword ptr [rip + laptop_stuttering], 0
    # for stage in ["NOISE","SURFACE","FEATURES"] {
    #   "NOISE"|"SURFACE" => assert!(claims_bit_identical && !stuttering),
    #   "FEATURES" => vanilla_mc.still_does_the_work(stage)
    # }
    lea rbx, [rip + stages]
    mov ecx, stage_count
.Lstage_loop:
    mov rdi, qword ptr [rbx]
    lea rsi, [rip + s_features]
    call streq
    cmp rax, 0
    jne .Lstage_features
    # NOISE / SURFACE 分支
    mov eax, 1                          # claims_bit_identical = true
    mov edx, dword ptr [rip + laptop_stuttering]
    ASSERT_EQ eax, 1, assert_fail_msg
    ASSERT_EQ edx, 0, assert_fail_msg
    jmp .Lstage_next
.Lstage_features:
    # still_does_the_work no-op
    mov rax, rdi
.Lstage_next:
    add rbx, 8
    dec ecx
    jnz .Lstage_loop

    # for pie in ["1.20.x 全系列","光照 C++ 化","实体 AI (Brain/Goal/寻路) C++ 化"] { draw_big_pie(pie) }
    lea rbx, [rip + pies]
    mov ecx, pie_count
.Lpie_loop:
    mov rdi, qword ptr [rbx]
    mov al, byte ptr [rdi]              # no-op 桩读
    add rbx, 8
    dec ecx
    jnz .Lpie_loop


    # 我们把 "Java" 从 Minecraft Java 版里掏了出来。同样的 MOD，同样的世界，不一样的帧数。🤓🤓🤓
    # let gutted_name = "Minecraft Java Edition".replace("Java", "");
    lea rdi, [rip + s_mc_java_edition]
    lea rsi, [rip + bss_gutted_name]
    call replace_java
    # assert_eq!(gutted_name, "Minecraft  Edition");
    lea rdi, [rip + bss_gutted_name]
    lea rsi, [rip + s_mc_edition_expect]
    call streq
    ASSERT_EQ rax, 1, assert_fail_msg


    # 打开 README 一股梅味就他妈扑面而来，上来就是零帧起手拉踩了一些其他项目。
    # 🤓 Paper 🧻：还是 Java，破折号。治标不治本
    # 📦 Cuberite ⚡️：性能好🚀，但是 MOD 生态全灭 🥀
    # 🪨 换基岩版 🆒：生态全丢♻️🈲，还得吃它的版本漂🏎移
    # 我他妈漂你十三姨夫，有你他妈这么拉踩的吗，这一众实打实优化了几年社区里多少人迭代出来的精品大果就他妈被你一个致命缺陷一棒子敲死了，
    # for (project, years) in [("Paper",10),("Cuberite",12),("基岩版",15)] { let _one_shot_dismissal = match ... }
    # 逐项复读三个项目名与迭代年数（match 分支构造 one_shot_dismissal 为 no-op）
    lea rdi, [rip + s_paper]
    mov esi, 10
    mov al, byte ptr [rdi]
    lea rdi, [rip + s_cuberite]
    mov esi, 12
    mov al, byte ptr [rdi]
    lea rdi, [rip + s_bedrock]
    mov esi, 15
    mov al, byte ptr [rdi]


    # 作者如同一只患上了狂犬病（Hydrophobia）的野狗，畏水畏光畏声，看到 Java 对他的打击如同屠杀亲娘，为了在哔哩哔哩上炒作一下睾丸都不要了，只要一个项目是 Java 写的对作者来说就是一个悬在他亲妈头顶上的达摩克利斯之剑，如果不让这个 Java 版区块生成滚蛋就如同他的亲娘遭到了五个高射炮轮流轰杀至渣。
    # for trigger in ["water","light","sound","Java"] { if fears(trigger) && trigger=="Java" { for _ in 0..5 { freak_out() } } }
    lea rbx, [rip + fear_triggers]
    mov ecx, fear_count
.Lfear_loop:
    mov rdi, qword ptr [rbx]
    lea rsi, [rip + s_java]
    call streq
    cmp rax, 1
    jne .Lfear_next
    mov edx, 5
.Lfreak_loop:
    # freak_out() no-op 桩
    dec edx
    jnz .Lfreak_loop
.Lfear_next:
    add rbx, 8
    dec ecx
    jnz .Lfear_loop


    # 如果你有一定探险精神敢打开源码窥探一下大概打开源码目录的一普朗克时间内就会被笑到阴茎痉挛直接潮平两岸阔风正一帆悬开始 5 纳秒一次射精直接精尽人亡。
    # 📂 抓哇-核心 / 📂 源/主要/抓哇/外挂 / 📂 沙滩 / 。吉特保持 / 工作台，模组。 / 大部分微博。、 / 区块：定时。 / 核心切、。换修复助手 / 操逼逼桥 / 摊位表⌚️ / 外挂诊断👨‍⚕️ / 操逼逼世界时代 / 读我。妈的
    # for (cursed_cn, real_file) in [ ... 13 组 ... ] {
    #     thread::sleep(Duration::from_nanos(5));
    #     world.explorer.laugh_to_death_at(cursed_cn, real_file);
    # }
    lea rbx, [rip + cursed_names]
    mov r12d, cursed_count              # syscall 会破坏 rcx，改用 callee-saved 的 r12d
.Lcursed_loop:
    # nanosleep(0s, 5ns) -- Linux syscall 35
    sub rsp, 16
    mov qword ptr [rsp], 0
    mov qword ptr [rsp+8], 5
    mov rax, 35
    mov rdi, rsp
    xor esi, esi
    syscall
    add rsp, 16
    mov rdi, qword ptr [rbx]            # cursed_cn
    mov rsi, qword ptr [rbx+8]          # real_file
    mov al, byte ptr [rdi]              # laugh_to_death_at no-op
    add rbx, 16
    dec r12d
    jnz .Lcursed_loop


    # 姑且不探究这个奇妙的命名是哪些傻子写出来的，我们来探索一下代码。在看到第一行真实的代码之后任何智力超过 30 的人类大概都会绷不住。
    # let laughing_humans = world.humans.iter().filter(|h| h.iq > 30).count();
    mov eax, 100                        # world.humans 唯一元素 iq = 100
    cmp eax, 30
    jle .Lno_laugh
    mov r12d, 1                         # laughing_humans = 1
    jmp .Llaugh_done
.Lno_laugh:
    xor r12d, r12d
.Llaugh_done:
    # assert!(laughing_humans > 0);
    ASSERT_TRUE r12d, assert_fail_msg


    # let (env, cls) = (std::ptr::null_mut(), std::ptr::null_mut());
    # let _handle = Java_wg_CppWorldgen_init(env, cls, 114514, b"disk_shit/worldgen_json/\0"...);
    xor edi, edi                        # env = NULL
    xor esi, esi                        # cls = NULL
    mov rdx, 114514                     # seed
    lea rcx, [rip + s_path_disk_shit]
    call Java_wg_CppWorldgen_init
    mov r12, rax                        # _handle

    # let dim_handle = Java_wg_CppWorldgen_initDim(env, cls, 114514, ..., "nether.json", "biome_params_nether.json", 384);
    xor edi, edi
    xor esi, esi
    mov rdx, 114514
    lea rcx, [rip + s_path_disk_shit]
    lea r8,  [rip + s_nether_json]
    lea r9,  [rip + s_biome_params]
    push 384                            # 第 7 参 h
    call Java_wg_CppWorldgen_initDim
    add rsp, 8
    mov r13, rax                        # dim_handle

    # Java_wg_CppWorldgen_destroy(env, cls, dim_handle);
    xor edi, edi
    xor esi, esi
    mov rdx, r13
    call Java_wg_CppWorldgen_destroy


    # 哥们脑台风了吧，我实在不理解为什么他妈一个加速区块生成的 MOD 需要在硬盘里拉屎若干个 JSON 文件，知道的知道 Native 和 Minecraft 运行在一个进程里不知道的还以为这是什么跨进程 RPC 服务还需要给他妈地形序列化成 JSON 让 Native 解析！
    # 是不是他妈的觉得 JNI 解析对象有点玷污自己 Rust 的高贵血统了，必须来个中间人当个传话太监和 Java 当场切割才比较有仪式感？最他妈好笑的是为什么世界高度也要写到 JSON 里，你是不是跟 JNI 有什么深仇大恨？
    # assert_eq!(world.jvm.pid, world.rust_dll.pid);  114514 == 114514
    ASSERT_EQ r15d, 114514, assert_fail_msg
    # let (eunuch_tx, eunuch_rx) = mpsc::channel::<String>();
    # let world_height = 384;
    # let fake_rpc_thread = thread::spawn(move || { let json_on_disk = format!(...); eunuch_tx.send(json_on_disk).unwrap(); });
    # let received_json = eunuch_rx.recv().unwrap();
    # fake_rpc_thread.join().unwrap();
    lea rdi, [rip + s_fake_rpc_json]    # 传话太监在"另一个线程"里塞进 channel 的 JSON
    call contains_384
    mov r14d, eax                       # received_json
    # assert!(received_json.contains("384"));
    ASSERT_EQ r14d, 1, assert_fail_msg


    # 作者小时候和父母沟通时候可能觉得"还是中文，治标不治本"太没有沟通效率决定给自己急需 20 块钱吃顿外卖的消息写一封逻辑语纸质邮件邮递给自己的老父亲，让我不得不怀疑作者的大脑被门挤了我找茬都想不出来这么诡异的方案。
    # if world.coreswap_author.hungry && world.coreswap_author.takeout_rmb == 20 {
    mov eax, 1                          # hungry = true
    mov edx, 20                         # takeout_rmb = 20
    cmp eax, 1
    jne .Lskip_mail
    cmp edx, 20
    jne .Lskip_mail
    #   let lojban_letter = "mi nitcu lo reno rupnu te zu'e lo nu citka";
    lea rdi, [rip + s_lojban]
    lea rsi, [rip + s_father]
    #   post_office.send_paper_mail("老父亲", lojban_letter);  no-op
    mov al, byte ptr [rdi]
.Lskip_mail:


    # 然后这个blocks.json又他妈是一个什么意味，难不成你要注册一遍所有方块这是不是有点万物终归向海 何必衔木石来 月色随风摇摆 我仍飞奔向海了。
    # let mut rust_block_registry = HashMap::new(); let blocks_json_max = 1000;
    # for java_raw_id in 0..10 {
    #   let rust_dynamic_id = registerBlock(...) + java_raw_id;
    #   rust_block_registry.insert(...);
    #   assert_ne!(rust_dynamic_id, java_raw_id);
    #   assert!(rust_dynamic_id > blocks_json_max);
    # }
    xor r10d, r10d                      # java_raw_id = 0..9（r10 不被 syscall/调用破坏）
.Lreg_inner:
    xor edi, edi
    xor esi, esi
    mov rdx, r12                        # handle
    xor rcx, rcx                        # jstring = null
    call Java_wg_CppWorldgen_registerBlock
    add eax, r10d                       # rust_dynamic_id = 1001 + java_raw_id
    mov r13d, eax
    # assert_ne!(rust_dynamic_id, java_raw_id)
    ASSERT_NE r13d, r10d, assert_fail_msg
    # assert!(rust_dynamic_id > 1000)
    cmp r13d, 1000
    jg  .Lreg_gt
    call fail
.Lreg_gt:
    inc r10d
    cmp r10d, 10
    jl  .Lreg_inner


    # 你是不是对 JSON 有一种什么变态的执念，难道你的英文名叫 Jackson 还是 Jensen 吗？命名一个 JNI Call 能解决的事情非得表演一个精卫填海。
    # assert!(matches!(suspected_english_name, "Jackson" | "Jensen"));
    # suspected_english_name = "Jackson"（World::year 中确定），命中 "Jackson" | "Jensen" 之一即通过
    lea rdi, [rip + s_jackson]
    lea rsi, [rip + s_jackson]
    call streq
    cmp rax, 1
    je  .Lname_ok
    call fail
.Lname_ok:


    # 剩下的我有点懒得喷了，。大部分都是一些非常低效且垃圾的代码，首先就是有很多超过 MB 级别的数据交换和一些非常频繁明明他妈的就是一个纯算法 Java 解决之后等 JIT 发力完本质上也是 Native 代码，非得来个 3-10 MB 量级的int[][]数据交换，就跟他妈过海关一样，
    # let mut customs_payload: Vec<Vec<i32>> = (0..8).map(|_| vec![0i32; 16*16*384]).collect();
    # world.customs.inspect_and_tax(&mut customs_payload);
    mov ecx, 8                          # 8 个 Vec
    mov eax, 98304                      # 16*16*384
    imul eax, ecx                       # 总 i32 数量 = 786432
    mov edx, eax                        # inspect_and_tax no-op


    # 作者可能是是个六度分隔理论（六人理论）爱好者天天这么喜欢过海关，我来证明一下作者可能认识爱泼斯坦：
    # 爱泼斯坦认识安德鲁王子
    # 安德鲁王子的母亲是伊丽莎白二世
    # 伊丽莎白二认识裕仁，因为裕仁曾经访问了英国
    # 1941 年 6 月，作者以南京伪国民政府主席身份访问东京，期间正式觐见裕仁天皇与皇后
    lea rbx, [rip + relation_graph]
    mov ecx, relation_count
    xor r12d, r12d                      # degrees = 0
    lea r13, [rip + rel_epstein]        # person = "爱泼斯坦"
.Lrelation_loop:
    mov rdi, qword ptr [rbx]            # from
    mov rsi, r13                        # person
    call streq
    cmp rax, 1
    jne .Lrelation_next
    mov r13, qword ptr [rbx+16]         # person = next
    inc r12d
.Lrelation_next:
    add rbx, 24
    dec ecx
    jnz .Lrelation_loop
    # assert!(degrees <= 6 && person == "作者");
    cmp r12d, 6
    jg  .Lrelation_fail
    lea rdi, [rip + rel_author]
    jmp .Lrelation_check_name
.Lrelation_fail:
    call fail
.Lrelation_check_name:
    lea rsi, [rip + rel_author]
    call streq
    ASSERT_EQ rax, 1, assert_fail_msg


    # 还有一些 AI 为了冒烟测试拉屎出来的东西都懒得喷了，这已经是最不严重的问题了
    # let mut density_out = vec![0.0_f64; 16];
    lea r14, [rip + bss_density_out]
    # let mut out4 = [0_i32; 4];
    lea r15, [rip + bss_out4]
    # Java_wg_CppWorldgen_fillDensity(env, cls, _handle, 0, 0, 4, density_out.as_mut_ptr());
    xor edi, edi
    xor esi, esi
    mov rdx, r12                        # handle（借用 r12）
    xor ecx, ecx
    xor r8d, r8d
    mov r9d, 4                          # s = 4
    push r14
    call Java_wg_CppWorldgen_fillDensity
    add rsp, 8
    mov r10d, eax                       # 返回值应为 16
    ASSERT_EQ r10d, 16, assert_fail_msg
    # Java_wg_CppWorldgen_densityParams(env, cls, _handle, out4.as_mut_ptr());
    xor edi, edi
    xor esi, esi
    mov rdx, r12
    mov rcx, r15
    call Java_wg_CppWorldgen_densityParams
    ASSERT_EQ eax, 4, assert_fail_msg


    # Java_wg_CppWorldgen_setBeardifier(env, cls, _handle, 0, 0, null, 0, null, 0);
    xor edi, edi
    xor esi, esi
    mov rdx, r12
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    push 0
    push 0
    push 0
    call Java_wg_CppWorldgen_setBeardifier
    add rsp, 24
    # Java_wg_CppWorldgen_setFlags(env, cls, _handle, 0b111);
    xor edi, edi
    xor esi, esi
    mov rdx, r12
    mov ecx, 7
    call Java_wg_CppWorldgen_setFlags
    # let _diag_flags = Java_wg_CppWorldgen_getFlags(...);
    xor edi, edi
    xor esi, esi
    mov rdx, r12
    call Java_wg_CppWorldgen_getFlags
    # Java_wg_CppWorldgen_fillBlocks(... null ...);
    xor edi, edi
    xor esi, esi
    mov rdx, r12
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    push 0
    call Java_wg_CppWorldgen_fillBlocks
    add rsp, 8
    # let light_handle = Java_wg_CppWorldgen_lightInit(env, cls, "light_data.json");
    xor edi, edi
    xor esi, esi
    lea rdx, [rip + s_light_data]
    call Java_wg_CppWorldgen_lightInit
    mov r14, rax                        # light_handle = 0


    # let mut blocks9 = vec![0_i32; 884_736];
    # let mut blocks25 = vec![0_i32; 2_457_600];
    # if lightComputePacked(...) == -2 { lightCompute(... blocks9 ...); }
    xor edi, edi
    xor esi, esi
    mov rdx, r14
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    push 0
    push 0
    push 0
    call Java_wg_CppWorldgen_lightComputePacked
    add rsp, 24
    cmp eax, -2
    jne .Lskip_light_compute
    xor edi, edi
    xor esi, esi
    mov rdx, r14
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    push 0
    push 0
    call Java_wg_CppWorldgen_lightCompute
    add rsp, 16
.Lskip_light_compute:
    # if lightComputeDomainPacked(...) == -2 { lightComputeDomain(... blocks25 ...); }
    xor edi, edi
    xor esi, esi
    mov rdx, r14
    xor ecx, ecx
    xor r8d, r8d
    xor r9d, r9d
    push 0
    push 0
    call Java_wg_CppWorldgen_lightComputeDomainPacked
    add rsp, 16
    cmp eax, -2
    jne .Lskip_light_domain
    xor edi, edi
    xor esi, esi
    mov rdx, r14
    xor ecx, ecx
    xor r8d, r8d
    call Java_wg_CppWorldgen_lightComputeDomain
.Lskip_light_domain:
    # Java_wg_CppWorldgen_lightDestroy(env, cls, light_handle);
    xor edi, edi
    xor esi, esi
    mov rdx, r14
    call Java_wg_CppWorldgen_lightDestroy


    # 你在生成三小
    # 当然，喷了这么多，这个 Mod 有没有效果呢？
    # let coreswap_terrain = coreswap.generate_chunk_demo();
    #   -> ":q!ZZ^C^Z\x1b:wq!help_exit_vim"
    lea r15, [rip + s_vim_dump]
    # let vim_newbie_dump = ":q!ZZ^C^Z\x1b:wq!help_exit_vim";
    lea rdi, [rip + s_vim_dump]
    lea rsi, [rip + s_vim_dump]
    call streq
    # assert_eq!(coreswap_terrain, vim_newbie_dump);  两边同串，恒等
    ASSERT_EQ rax, 1, assert_fail_msg


    # 降临派的旷世神作 Horizon
    # let standard_launcher_slider = 50;
    # let horizon_marketing_fps = standard_launcher_slider * 3;
    mov eax, 50
    imul eax, eax, 3                    # = 150
    # assert_eq!(horizon_marketing_fps, horizon.website_claimed_fps);
    mov edx, dword ptr [rip + horizon_claimed_fps]
    ASSERT_EQ eax, edx, assert_fail_msg


    # 可能很多人的大脑不太正常认为 Java 版 Minecraft 优化问题的罪魁祸首是 Java，然后使用不知道从哪多出来的 Claude 周限做出来了这个屎并且在社交媒体被吹的天花乱坠仿佛性能已经给 Java 版 Minecraft 一脚踢飞了。
    # let mut claude_weekly_quota = 100_000_000_u64;
    # while claude_weekly_quota > 0 { horizon.vibe_code_more(); claude_weekly_quota -= 25_000_000; }
    mov r12, 100000000
.Lquota_loop:
    cmp r12, 0
    jle .Lquota_done
    # vibe_code_more() no-op
    sub r12, 25000000
    jmp .Lquota_loop
.Lquota_done:


    # 这就是网上的野狗们对 Java 的歧视的具象化体现仿佛什么东西用 Rust 重写一遍就马上就是一个质的飞跃了，但是我他妈告诉你在实际场景上，Horizon打不过Sodium
    # 天坑乱斗 Benchmark
    # for sec in (1..=156).step_by(5) {
    #   let fps_vanilla = vanilla_mc.pit_afk_fps_opengl(sec);      -> 320
    #   let fps_horizon = horizon.pit_afk_fps_vulkan(sec);        -> 680
    #   let fps_sodium  = fabric_26_3_sodium.pit_afk_fps_vulkan(sec); -> 1050
    #   assert!(fps_sodium > fps_horizon && fps_horizon > fps_vanilla);
    # }
    mov ecx, 1
.Lbench_loop:
    cmp ecx, 156
    jg  .Lbench_done
    mov r12d, 320                       # vanilla
    mov r13d, 680                       # horizon
    mov r14d, 1050                      # sodium
    cmp r14d, r13d
    jle .Lbench_fail
    cmp r13d, r12d
    jle .Lbench_fail
    add ecx, 5
    jmp .Lbench_loop
.Lbench_fail:
    call fail
.Lbench_done:


    # 哦你问我场景是什么，场景是在天坑乱斗里挂机。什么？你说这不是场景？那你告诉我还有什么场景，玩大型整合包吗？
    # 遗憾的是你的 Rust 版方块人已经给整合包和 Mod 生态抛弃了，不测试这个还能测试什么？你告诉我这个东西还有什么应用场景？
    # match horizon.load_modpack("大型整合包") {
    #   Some(_) => unreachable!(),
    #   None => assert!(horizon.use_cases().is_empty()),
    # }
    mov eax, 0                          # load_modpack -> None
    cmp eax, 0
    jne .Lmodpack_fail
    mov edx, 0                          # use_cases().len() = 0
    ASSERT_EQ edx, 0, assert_fail_msg
    jmp .Lmodpack_done
.Lmodpack_fail:
    call fail
.Lmodpack_done:


    # 行了各位别浪费Token了，洗洗睡吧，用另一种语言重写 Minecraft 的任何东西都无法带来质的飞跃。
    # drop(Box::new(claude_weekly_quota));
    # println!("TRASH VS GARBAGE -> 各位别浪费 Token 了，洗洗睡吧。");
    SYSCALL_WRITE 1, output_msg, output_msg_len
    SYSCALL_EXIT 0


# ============================================================================
# 静态存储：World 中的布尔/整型字段，等价于 Rust 结构体的零初始化 + 赋值
# ============================================================================
.section .data
jvm_needs_pgo:              .long 0
jvm_has_native_methods:     .long 0
jvm_can_spawn_native_window:.long 0
horizon_has_pgo:            .long 0
horizon_claimed_fps:        .long 150
laptop_stuttering:          .long 0
jit_is_native:              .long 1

one_shot_projects:
    .quad s_paper, 10
    .quad s_cuberite, 12
    .quad s_bedrock, 15

s_jackson: .asciz "Jackson"
s_jensen:  .ascii "Jensen"

s_384: .ascii "384"

.align 8
abs_mask: .quad 0x7fffffffffffffff

.section .note.GNU-stack,"",@progbits
