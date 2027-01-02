{ lib, pkgs, ... }:
let
  extraProgram =
    pkgs.runCommand "0010-noop-probe-succeed.bpf.o"
      { nativeBuildInputs = [ pkgs.llvmPackages.clang-unwrapped ]; }
      ''
        clang -target bpf -O2 -g -fms-extensions -Wno-microsoft-anon-tag \
          -I${pkgs.udev-hid-bpf.src}/src/bpf \
          -I${lib.getDev pkgs.libbpf}/include \
          -I${pkgs.linuxHeaders}/include \
          -c ${pkgs.udev-hid-bpf.src}/src/bpf/userhacks/0010-noop-probe-succeed.bpf.c -o $out
      '';
in
{
  name = "udev-hid-bpf";

  nodes.machine = {
    environment.systemPackages = [ pkgs.udev-hid-bpf ];

    hardware.udev-hid-bpf = {
      enable = true;
      extraPrograms = [ extraProgram ];
    };
  };

  testScript = ''
    machine.wait_until_succeeds("udev-hid-bpf list-loaded | grep noop-probe-succeed", timeout=60)
  '';

  meta.maintainers = with lib.maintainers; [ keenanweaver ];
}
