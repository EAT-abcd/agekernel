# REDMI K90 Pro (SM8850, 主板代号 canoe) —— 由原厂 abl/xbl_config 实测内存图推导
#
# 内存图关键项（xbl_config_a.img 的 /soc/memorymap）：
#   Kernel        0xC7800000 + 0x10000000  -> 0xD7800000
#   DBI_Dump      0xAA980000 + 0x57700000
#   XBL_Ramdump   0xD7800000 + 0x1C0000
#   Global_SYNC   0xD7A00000 + 0x200000
#
# 与 plr110 的差别：内核装载基址是 0xC7800000（不是 0xA8000000），
# 所以 AGE 窗口必须整体后移 0x1F800000，否则会压到 DBI_Dump 保留区。

# 注意：AGE_LOAD_ADDR 不是自由参数。scripts/make_arrogance_firmware.py 把整个固件
# （kernel 在前、bundle 在 MAX_KERNEL_SIZE 处）作为一个文件交给引导器加载到
# KERNEL_BASE_ADDR，启动时不重定位，所以 bundle 必然落在
#   KERNEL_BASE_ADDR + MAX_KERNEL_SIZE = 0xC7800000 + 0x04000000 = 0xCB800000
# 派生地址也随之固定：IPC = AGE_LOAD_ADDR + 0x3000000 = 0xCE800000
#                     trace = IPC 末尾 - 0x1000 = 0xCF3FF000
#                     DTB   = AGE_LOAD_ADDR + 0x3C00000 = 0xCF400000
#
# 与 android 控制端（dev.age.controller）的关系：它的 age_bridge/age_ring_map
# 用固定物理地址 0xAF000000 读取 IPC magic，而该地址在本机属于 DBI_Dump 区
# （0xAA980000+0x5770000）且被 Linux 当普通 RAM 使用，因此本平台的 IPC 必须另
# 选地址，控制端需要按平台选择窗口才能连上。

KERNEL_IMAGE ?= kernel
KERNEL_BASE_ADDR := 0xC7800000
KERNEL_REGION_SIZE := 0x10000000
MAX_KERNEL_SIZE := 0x04000000

# AGE bundle 放在内核窗口 +64 MiB 处（固件里同样把 bundle 写在文件偏移 0x4000000）
AGE_LOAD_ADDR := 0xCB800000
AGE_STAGE_SIZE := 0x03E00000
AGE_RESIDENT_LIMIT := 0xCCF80000
AGE_INNER_LIMIT := 0xCE780000

# 派生区间（assistant 计算，供核对）：
#   DTB       0xCF400000 (2 MiB)
#   IPC       0xCE800000..0xCF400000 (12 MiB)
#   boot trace 0xCF3FF000
AGE_DTB_CAPACITY := 0x00200000
AGE_IPC_SIZE := 0x00C00000
AGE_PERSIST_SIZE := 0x00080000
AGE_XOX_POOL_SIZE := 0x01800000
AGE_MODULE_MEMORY_LIMIT := 0x02000000

# 模块堆：低 4 GiB 全被 ABL/DBI_Dump 等保留区占住，挪到 4 GiB 之上的高 bank 首端。
# 起始地址 1 GiB 对齐，独占一个 L1 槽位，且不与 AGE 窗口同槽。
AGE_MODULE_HEAP_ADDR := 0x100000000
AGE_MODULE_HEAP_SIZE := 0x1C000000
AGE_MODULE_HEAP_MIN_ADDR := 0x100000000
AGE_MODULE_HEAP_MAX_ADDR := 0x200000000

PLATFORM_LAYOUT_ARGS := \
	--abl images/abl_a.img \
	--xbl-config images/xbl_config_a.img
