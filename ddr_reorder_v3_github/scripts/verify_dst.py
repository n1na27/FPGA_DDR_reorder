# verify_dst.py — DDR Reorder DST 区域独立软件校验
# 用法: python verify_dst.py dst_sdtr.bin
#
# DST 线性字索引 i (32-bit 小端):
#   burst M = i // 1024, beat B = (i % 1024) // 16, lane L = i % 16
#   S-D-T-R 映射 (与 ddr_reorder_test_top.v 验证器公式一致):
#   src_burst = B[2:0]*8192 + M[15:6]*8 + M[5:3]
#   src_beat  = M[2:0]*8   + B[5:3]
#   expected  = (src_burst*64 + src_beat)*16 + L
import numpy as np
import sys

path = sys.argv[1] if len(sys.argv) > 1 else 'dst_sdtr.bin'
bad_total, first_bad, off = 0, None, 0
CH = 1 << 20  # 每次 1M 字 (~4MB)

with open(path, 'rb') as f:
    while True:
        buf = f.read(CH * 4)
        if not buf:
            break
        d = np.frombuffer(buf, dtype='<u4')
        i = off + np.arange(d.size, dtype=np.uint64)
        M = i // 1024
        B = (i % 1024) // 16
        L = i % 16
        src_burst = (B % 8) * 8192 + (M // 64) * 8 + ((M // 8) % 8)
        src_beat = (M % 8) * 8 + B // 8
        exp = (src_burst * 64 + src_beat) * 16 + L
        bad = np.nonzero(d != exp)[0]
        if bad.size:
            bad_total += bad.size
            if first_bad is None:
                k = int(bad[0])
                first_bad = (off + k, int(d[k]), int(exp[k]))
        off += d.size
        print(f"\rchecked {off:,} words...", end='', flush=True)

print(f"\ntotal={off}, mismatches={bad_total}")
if first_bad:
    print(f"first @ word {first_bad[0]}: got {first_bad[1]:#010x}, want {first_bad[2]:#010x}")
else:
    print("PASS: all words match S-D-T-R expectation.")
