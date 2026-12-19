# ============================================================
# create_project.tcl
# Create a Vivado project for the Basys 3 RV32I SoC
# ============================================================

# Derive the repository root from this script so it can be run
# from any working directory.
set SCRIPT_DIR [file dirname [file normalize [info script]]]
set ROOT_DIR [file normalize [file join $SCRIPT_DIR ..]]

set PROJECT_NAME "riscv_soc"
set PROJECT_DIR [file join $ROOT_DIR work $PROJECT_NAME]
set FPGA_PART "xc7a35tcpg236-1"

proc find_files {dir pattern} {
    set result {}
    if {![file isdirectory $dir]} {
        return $result
    }

    foreach path [glob -nocomplain -directory $dir *] {
        if {[file isdirectory $path]} {
            set result [concat $result [find_files $path $pattern]]
        } elseif {[string match $pattern [file tail $path]]} {
            lappend result [file normalize $path]
        }
    }
    return $result
}

set RTL_DIR [file join $ROOT_DIR rtl]
if {![file isdirectory $RTL_DIR]} {
    error "RTL directory not found: $RTL_DIR"
}

set RTL_FILES [lsort -dictionary [find_files $RTL_DIR "*.v"]]
set VH_FILES [lsort -dictionary [find_files $RTL_DIR "*.vh"]]
set XDC_FILES [lsort -dictionary [find_files [file join $ROOT_DIR constraints] "*.xdc"]]

if {[llength $RTL_FILES] == 0} {
    error "No Verilog RTL files found under: $RTL_DIR"
}

# Create the output directory before creating the project.
file mkdir $PROJECT_DIR
create_project $PROJECT_NAME $PROJECT_DIR -part $FPGA_PART

set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]

add_files -norecurse $RTL_FILES

if {[llength $VH_FILES] > 0} {
    add_files -fileset sources_1 -norecurse $VH_FILES

    set INCLUDE_DIRS {}
    foreach header $VH_FILES {
        lappend INCLUDE_DIRS [file dirname $header]
    }
    set INCLUDE_DIRS [lsort -unique $INCLUDE_DIRS]
    set_property include_dirs $INCLUDE_DIRS [current_fileset]
}

if {[llength $XDC_FILES] > 0} {
    add_files -fileset constrs_1 -norecurse $XDC_FILES
} else {
    puts "No XDC constraints found under [file join $ROOT_DIR constraints]; skipping constraints."
}

# Use the board-level SoC wrapper as the synthesis top module.
set_property top soc_top [current_fileset]

update_compile_order -fileset sources_1

puts "================================================"
puts "Vivado project created successfully."
puts "Project directory: $PROJECT_DIR"
puts "FPGA part: $FPGA_PART"
puts "RTL files: [llength $RTL_FILES]"
puts "Verilog header files: [llength $VH_FILES]"
puts "XDC constraint files: [llength $XDC_FILES]"
puts "================================================"