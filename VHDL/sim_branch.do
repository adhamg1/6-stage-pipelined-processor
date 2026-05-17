# =========================================================================
# sim_branch.do - dedicated Branch.txt run
# =========================================================================
# Usage:
#   vsim -do sim_branch.do
# or batch:
#   vsim -c -do "do sim_branch.do; quit -f"
#
# Branch.txt comments mention hardware-interrupt timing experiments. This
# script is the normal deterministic branch-control run with no INTR pulse.
# =========================================================================

quietly set TEST_NAME "Branch.txt"
quietly set ASM_FILE "Branch.txt"
quietly set TB "processor_tb_branch"
quietly set TB_FILE "processor_tb_branch.vhd"
quietly set IN_VALUES {00000030 00000050 00000100 00000300 00000060 00000070 00000700}
quietly set RUN_CYCLES 1400

puts "==== $TEST_NAME dedicated testbench ===="
if {[catch {exec python assembler.py $ASM_FILE -o mem_init.mem} result]} {
    puts $result
    quit -code 1
}
puts $result

if {[file exists work]} { vdel -all -lib work }
vlib work
vmap work work

vcom -2008 constants_pkg.vhd
vcom -2008 full_adder.vhd
vcom -2008 RIPPLE.vhd
vcom -2008 alu.vhd
vcom -2008 memory.vhd
vcom -2008 register_file.vhd
vcom -2008 control_unit.vhd
vcom -2008 forwarding_unit.vhd
vcom -2008 hazard_unit.vhd
vcom -2008 branch_predictor.vhd
vcom -2008 processor.vhd
vcom -2008 $TB_FILE

vsim -t 1ns -novopt work.$TB

onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -divider "Clock / Reset / External Stimulus"
add wave -label CLK      sim:/$TB/clk
add wave -label RESET    sim:/$TB/rst
add wave -label INTR     sim:/$TB/intr
add wave -label IN_PORT  -radix hexadecimal sim:/$TB/in_port
add wave -label OUT_PORT -radix hexadecimal sim:/$TB/out_port

add wave -divider "Architectural State"
add wave -label PC -radix hexadecimal sim:/$TB/pc
add wave -label SP -radix hexadecimal sim:/$TB/sp
add wave -label Z  sim:/$TB/z_flag
add wave -label N  sim:/$TB/n_flag
add wave -label C  sim:/$TB/c_flag
add wave -label R0 -radix hexadecimal sim:/$TB/r0
add wave -label R1 -radix hexadecimal sim:/$TB/r1
add wave -label R2 -radix hexadecimal sim:/$TB/r2
add wave -label R3 -radix hexadecimal sim:/$TB/r3
add wave -label R4 -radix hexadecimal sim:/$TB/r4
add wave -label R5 -radix hexadecimal sim:/$TB/r5
add wave -label R6 -radix hexadecimal sim:/$TB/r6
add wave -label R7 -radix hexadecimal sim:/$TB/r7

add wave -divider "IN Feed Debug"
add wave -label EX1EX2_VALID sim:/$TB/DUT/ex1ex2.valid
add wave -label EX1EX2_IS_IN sim:/$TB/DUT/ex1ex2.is_in
add wave -label MEMWB_VALID   sim:/$TB/DUT/memwb.valid
add wave -label MEMWB_IS_IN   sim:/$TB/DUT/memwb.is_in

catch {configure wave -namecolwidth 170}
catch {configure wave -valuecolwidth 110}
catch {configure wave -justifyvalue left}
catch {configure wave -signalnamewidth 1}

proc hx {path} {
    return [string toupper [examine -radix hexadecimal $path]]
}

proc bt {path} {
    return [examine -radix binary $path]
}

proc un {path} {
    return [examine -radix unsigned $path]
}

proc print_final_state {tb} {
    puts "==== FINAL STATE ===="
    puts "PC=[hx sim:/$tb/pc]  SP=[hx sim:/$tb/sp]  Z=[bt sim:/$tb/z_flag]  N=[bt sim:/$tb/n_flag]  C=[bt sim:/$tb/c_flag]"
    puts "R0=[hx sim:/$tb/r0]  R1=[hx sim:/$tb/r1]  R2=[hx sim:/$tb/r2]  R3=[hx sim:/$tb/r3]"
    puts "R4=[hx sim:/$tb/r4]  R5=[hx sim:/$tb/r5]  R6=[hx sim:/$tb/r6]  R7=[hx sim:/$tb/r7]"
    puts "OUT=[hx sim:/$tb/out_port]"
}

quietly set input_index 0
quietly set pending_in 0
quietly set halt_tail -1
quietly force -freeze sim:/$TB/intr 0
quietly force -freeze sim:/$TB/in_port 16#00000000

for {set cycle 0} {$cycle < $RUN_CYCLES} {incr cycle} {
    run 10 ns

    set wb_valid [bt sim:/$TB/DUT/memwb.valid]
    set wb_is_in [bt sim:/$TB/DUT/memwb.is_in]
    if {$wb_valid == 1 && $wb_is_in == 1} {
        puts [format "cycle %04d: WB IN -> R%s = %s" $cycle \
            [un sim:/$TB/DUT/memwb.rdst] \
            [hx sim:/$TB/DUT/memwb.in_val]]
    }

    set mem_valid [bt sim:/$TB/DUT/ex2mem.valid]
    set mem_is_in [bt sim:/$TB/DUT/ex2mem.is_in]
    if {$pending_in == 1 && $mem_valid == 1 && $mem_is_in == 1} {
        set pending_in 0
        incr input_index
    }

    set valid [bt sim:/$TB/DUT/ex1ex2.valid]
    set is_in [bt sim:/$TB/DUT/ex1ex2.is_in]
    if {$valid == 1 && $is_in == 1 && $pending_in == 0} {
        if {$input_index < [llength $IN_VALUES]} {
            set value [string toupper [lindex $IN_VALUES $input_index]]
            quietly force -freeze sim:/$TB/in_port 16#$value
            puts [format "cycle %04d: feed IN_PORT = %s" $cycle $value]
            set pending_in 1
        } else {
            puts [format "WARNING cycle %04d: CPU requested IN, but IN_VALUES is empty/exhausted" $cycle]
        }
    }

    if {$halt_tail >= 0} {
        incr halt_tail
        if {$halt_tail >= 20} {
            break
        }
    } elseif {[bt sim:/$TB/DUT/halted] == 1} {
        set halt_tail 0
    }
}

if {$input_index < [llength $IN_VALUES]} {
    puts "WARNING: unused IN values remain: [lrange $IN_VALUES $input_index end]"
}

print_final_state $TB
catch {wave zoom full}
