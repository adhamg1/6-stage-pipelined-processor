# Usage:
#   vsim -do sim_oneoperand.do
# or batch:
#   vsim -c -do "do sim_oneoperand.do; quit -f"

quietly set TEST_NAME "OneOperand.txt"
quietly set ASM_FILE "OneOperand.txt"
quietly set TB "processor_tb_oneoperand"
quietly set TB_FILE "processor_tb_oneoperand.vhd"
quietly set IN_VALUES {00000005 00000010}
quietly set RUN_CYCLES 600
quietly set INTR_CYCLES {}

do sim_autoin_common.do
