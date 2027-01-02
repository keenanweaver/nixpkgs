{ lib, ... }:
{
  enableOCR = true;
  name = "deadband";

  nodes.machine = {
    imports = [
      ./common/user-account.nix
      ./common/x11.nix
    ];

    environment.variables.XAUTHORITY = "/home/alice/.Xauthority";
    programs.deadband.enable = true;
    test-support.displayManager.auto.user = "alice";
  };

  testScript = ''
    machine.wait_for_x()

    with subtest("udev rules are installed"):
        report = machine.succeed("su - alice -c 'deadband --doctor'")
        t.assertEqual(report.count("installed, matches this version"), 2, report)

    with subtest("window opens"):
        machine.execute("su - alice -c 'DISPLAY=:0 deadband' >&2 &")
        machine.wait_for_text("Select a profile")
        machine.screenshot("deadband")
  '';

  meta.maintainers = with lib.maintainers; [ keenanweaver ];
}
