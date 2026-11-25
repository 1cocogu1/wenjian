#!/bin/sh
# SSD1306/SH1106 类 I2C OLED 点亮自检
# 用法: sh test_oled.sh [bus] [addr] [on|off]
# 默认: bus=7 addr=0x3c 动作=on(全屏白)

BUS="${1:-7}"
ADDR="${2:-0x3c}"
ACT="${3:-on}"

# 发送一笔 I2C 写:第 1 个字节为控制字节(0x00=命令, 0x40=数据),其余为载荷
w() {
    i2ctransfer -f -y "$BUS" "w$#@${ADDR}" "$@" >/dev/null 2>&1 || return 1
}

c() { w 0x00 "$1"; }                 # 单字节命令
cm() { w 0x00 "$1" "$2"; }           # 带参数的命令

if [ "$ACT" = "off" ]; then
    c 0xAE
    echo "display OFF"
    exit 0
fi

# 检测器件是否 ACK
if ! c 0xAF; then
    echo "FAIL: ${ADDR} 在 i2c-${BUS} 上无应答"
    exit 1
fi

# 128x64 SSD1306 初始化序列(页寻址模式)
c 0xAE                      # display off
cm 0xD5 0x80                # clock divide
cm 0xA8 0x3F                # multiplex ratio = 64
cm 0xD3 0x00                # display offset = 0
c 0x40                      # start line = 0
cm 0x8D 0x14                # enable charge pump
cm 0x20 0x02                # page addressing mode
c 0xA1                      # segment remap (列反向)
c 0xC8                      # COM scan dec
cm 0xDA 0x12                # COM pins
cm 0x81 0xFF                # contrast = 255
cm 0xD9 0xF1                # pre-charge
cm 0xDB 0x40                # VCOMH
c 0xA4                      # resume RAM content
c 0xA6                      # normal (非反色)
c 0xAF                      # display ON

# 全屏填充 0xFF -> 所有像素点亮
BLK=""
i=0
while [ $i -lt 32 ]; do BLK="$BLK 0xff"; i=$((i + 1)); done

page=0
while [ $page -lt 8 ]; do
    c $((0xB0 + page))      # B0~B7 选择页
    c 0x00                  # 列地址低 4 位
    c 0x10                  # 列地址高 4 位
    w 0x40 $BLK $BLK $BLK $BLK
    page=$((page + 1))
done

echo "OK: OLED @ ${ADDR} (i2c-${BUS}) 已初始化并全屏点亮,请观察屏幕是否变白"
