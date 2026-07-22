#!/bin/sh
# read_regs.sh — 从 /dev/xdma0_user 读取 DDR reorder 错误寄存器
# 用法: ./read_regs.sh [次数] [间隔秒]  (默认: 1次)
# 输出: MATLAB 可直接解析的 CSV 格式, 每行一条记录

DEV=/dev/xdma0_user
COUNT=${1:-1}
INTERVAL=${2:-1}
OUTFILE=${3:-/tmp/ddr_err_log.csv}

echo "# timestamp, phase, err_cnt, first_valid, first_burst, first_beat, first_lane, expected, actual" > "$OUTFILE"

for i in $(seq 1 $COUNT); do
    # 读取 8 个 32-bit 寄存器 (32 bytes total)
    HEX=$(dd if=$DEV bs=4 count=8 2>/dev/null | hexdump -v -e '8/4 "%08x "')

    if [ -z "$HEX" ]; then
        echo "$(date +%s), 0, 0, 0, 0, 0, 0, 0, 0" >> "$OUTFILE"
        continue
    fi

    # 解析各寄存器 (小端序, hexdump 已处理)
    R0=$(echo $HEX | awk '{print $1}')  # {err_cnt[15:0], 12'd0, phase[3:0]}
    R1=$(echo $HEX | awk '{print $2}')  # {5'd0, burst[15:0], beat[5:0], lane[3:0], valid}
    R2=$(echo $HEX | awk '{print $3}')  # first_err_expected[31:0]
    R3=$(echo $HEX | awk '{print $4}')  # first_err_actual[31:0]
    R4=$(echo $HEX | awk '{print $5}')  # {31'd0, valid} (alt valid check)

    PHASE=$((0x${R0: -1}))
    ERR_CNT=$((16#${R0:0:4}))
    VALID=$((0x$R1 & 1))
    BEAT=$(((0x$R1 >> 5) & 0x3F))
    LANE=$(((0x$R1 >> 1) & 0xF))
    BURST=$(((0x$R1 >> 11) & 0xFFFF))
    EXPECTED=$((0x$R2))
    ACTUAL=$((0x$R3))
    TS=$(date +%s)

    echo "$TS, $PHASE, $ERR_CNT, $VALID, $BURST, $BEAT, $LANE, $EXPECTED, $ACTUAL" >> "$OUTFILE"
    echo "# $i/$COUNT: phase=$PHASE err=$ERR_CNT valid=$VALID beat=$BEAT"

    if [ $i -lt $COUNT ]; then
        sleep $INTERVAL
    fi
done

echo "# Done. Output: $OUTFILE"
echo "# Import in MATLAB: readtable('$(basename $OUTFILE)', 'CommentStyle', '#')"
