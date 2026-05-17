# Usage:
#   vsim -do sim_test1.do
# or batch:
#   vsim -c -do "do sim_test1.do; quit -f"

quietly set TEST_NAME "test1.asm"
quietly set ASM_FILE "test1.asm"
quietly set TB "processor_tb_test1"
quietly set TB_FILE "processor_tb_test1.vhd"
quietly set IN_VALUES {FFFFFFFF}
quietly set RUN_CYCLES 160
quietly set INTR_CYCLES {}

do sim_autoin_common.do
