{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.hardware.udev-hid-bpf;

  extraPrograms =
    pkgs.runCommand "udev-hid-bpf-extra-programs"
      {
        __structuredAttrs = true;
        nativeBuildInputs = [ pkgs.buildPackages.udev-hid-bpf ];
        programs = cfg.extraPrograms;
      }
      ''
        bpfdir=$out/lib/firmware/hid/bpf
        mkdir -p $out/lib/udev/rules.d

        for program in "''${programs[@]}"; do
          name=$(stripHash "$program")
          rule=$out/lib/udev/rules.d/99-hid-bpf-''${name%.bpf.o}.rules

          install -Dm444 "$program" "$bpfdir/$name"
          udev-hid-bpf install --dry-run --prefix ${cfg.package} "$bpfdir/$name" \
            | sed -n '/^---$/,/^--$/{//!p}' > "$rule"
          substituteInPlace "$rule" --replace-fail /etc/udev-hid-bpf "$bpfdir"
        done
      '';
in
{
  options.hardware.udev-hid-bpf = {
    enable = lib.mkEnableOption "udev-hid-bpf, which fixes HID devices by loading BPF programs when they are connected";
    package = lib.mkPackageOption pkgs "udev-hid-bpf" { };

    extraPrograms = lib.mkOption {
      default = [ ];

      description = ''
        Compiled HID-BPF programs (`.bpf.o` files) to load in addition to the
        ones in {option}`hardware.udev-hid-bpf.package`. Each program is loaded
        for the devices listed in its `HID_BPF_CONFIG`.
      '';

      example = lib.literalExpression "[ ./0010-Vendor__Device.bpf.o ]";
      type = lib.types.listOf lib.types.path;
    };
  };

  config = lib.mkIf cfg.enable {
    services.udev.packages = [
      cfg.package
    ]
    ++ lib.optional (cfg.extraPrograms != [ ]) extraPrograms;
  };

  meta.maintainers = with lib.maintainers; [ keenanweaver ];
}
