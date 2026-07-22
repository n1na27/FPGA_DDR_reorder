# export_csv.py — 从 dst_sdtr.bin 导出 MATLAB 可读的采样 CSV
# 用法: python export_csv.py dst_sdtr.bin
# 产出 3 个 CSV:
#   dst_head.csv       前 8192 字（burst 0..7 = 第一组 T 扫描完整覆盖）
#   dst_boundaries.csv 关键 burst 边界采样（S/dg/T 维度跳变点 + 帧尾）
#   dst_decimated.csv  全范围每 65536 字抽 1 个（1024 点，看整体趋势）
import numpy as np
import sys

path = sys.argv[1] if len(sys.argv) > 1 else 'dst_sdtr.bin'
data = np.fromfile(path, dtype='<u4')
print(f"loaded {data.size:,} words from {path}")


def decode(i):
    """字索引 -> (M, B, L, src_burst, src_beat, expected)"""
    M = i // 1024
    B = (i % 1024) // 16
    L = i % 16
    src_burst = (B % 8) * 8192 + (M // 64) * 8 + ((M // 8) % 8)
    src_beat = (M % 8) * 8 + B // 8
    exp = (src_burst * 64 + src_beat) * 16 + L
    return M, B, L, src_burst, src_beat, exp


def write_csv(name, idx):
    idx = np.asarray(idx, dtype=np.uint64)
    M, B, L, sb, sbt, exp = decode(idx)
    act = data[idx]
    with open(name, 'w') as f:
        f.write("word_index,burst_M,beat_B,lane_L,src_burst,src_beat,"
                "expected_dec,actual_dec,expected_hex,actual_hex,match\n")
        for k in range(idx.size):
            f.write(f"{idx[k]},{M[k]},{B[k]},{L[k]},{sb[k]},{sbt[k]},"
                    f"{exp[k]},{act[k]},0x{exp[k]:08x},0x{act[k]:08x},"
                    f"{int(exp[k] == act[k])}\n")
    print(f"wrote {name}: {idx.size} rows, "
          f"mismatches={int(np.count_nonzero(exp != act))}")


# 1) 头部：burst 0..7 全量（8*1024 字）
write_csv('dst_head.csv', np.arange(8192, dtype=np.uint64))

# 2) 边界：每个关键 burst 的前 2 拍（32 字）
key_bursts = [0, 1, 7, 8,          # dg 跳变 / T 子突发边界
              63, 64,              # S 跳变
              511, 512,            # S 中段
              8191, 8192,          # T=1 起点（历史上首错位置对应的 SRC）
              57343, 57344,        # T=7 起点
              65534, 65535]        # 帧尾
idx = []
for m in key_bursts:
    idx.extend(range(m * 1024, m * 1024 + 32))
write_csv('dst_boundaries.csv', idx)

# 3) 全范围抽稀：每 65536 字 1 点（1024 点）
write_csv('dst_decimated.csv', np.arange(0, data.size, 65536, dtype=np.uint64))
