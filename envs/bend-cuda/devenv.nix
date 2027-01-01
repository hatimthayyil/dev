{ lib, pkgs, ... }:
let
  # CUDA 12 is the last that compiles for cards older than Turing.
  inherit (pkgs.cudaPackages_12) cuda_cudart cuda_nvrtc;
in
{
  # Bend takes the headers from include, and links with what is in lib64 and lib. The linker writes both into
  # the program, which finds its libraries there when it runs.
  env.CUDA_HOME = "${pkgs.linkFarm "bend-cuda" {
    "include/cuda.h" = "${lib.getInclude cuda_cudart}/include/cuda.h";
    "include/nvrtc.h" = "${lib.getInclude cuda_nvrtc}/include/nvrtc.h";
    "lib" = "${lib.getLib cuda_nvrtc}/lib";
    # libcuda is part of the NVIDIA driver. NixOS keeps it here.
    "lib64" = "/run/opengl-driver/lib";
  }}";
}
