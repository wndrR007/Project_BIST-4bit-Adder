# Creates a Vivado project for the BIST demo on the Boolean board.
# In the Vivado Tcl console:  cd <this folder>  then  source create_project.tcl
# From a command line:        vivado -mode batch -source create_project.tcl

create_project -force bist_boolean ./bist_boolean -part xc7s50csga324-1

add_files -fileset sources_1 [list ./bist_core.v ./bist_fpga_top.v]
add_files -fileset constrs_1 ./boolean_bist.xdc
add_files -fileset sim_1 ./tb_bist_fpga.v

set_property top bist_fpga_top [get_filesets sources_1]
set_property top tb_bist_fpga [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]
update_compile_order -fileset sources_1

# To simulate:
#   launch_simulation
# To build the bitstream:
#   launch_runs impl_1 -to_step write_bitstream -jobs 4
#   wait_on_run impl_1
# To program the board (connect it first):
#   open_hw_manager
#   connect_hw_server
#   open_hw_target
#   set_property PROGRAM.FILE ./bist_boolean/bist_boolean.runs/impl_1/bist_fpga_top.bit [current_hw_device]
#   program_hw_devices [current_hw_device]
