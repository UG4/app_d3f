#!/usr/bin/env bats

load $UG4_ROOT/apps/app_d3f_plusplus/tests/common.bash

@test "registry test" {
    ug-run "$BATS_DIR/test_phreeqc_plugin.lua" 
}

@test "exp11 advective" {
    ug-run "$BATS_DIR/../ug4_phreeqc.lua" --diffusion 1e-16 --vtk-freq 0
}

@test "exp11 transport" {
    ug-run "$BATS_DIR/../ug4_phreeqc.lua" --diffusion 1e-6 --vtk-freq 0
}

