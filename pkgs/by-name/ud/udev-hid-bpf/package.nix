{
  lib,
  stdenv,
  fetchFromGitLab,
  bpftools,
  cargo,
  elfutils,
  fetchpatch,
  libbpf,
  linuxHeaders,
  llvmPackages,
  meson,
  ninja,
  nix-update-script,
  nixosTests,
  pkg-config,
  python3Packages,
  rustPlatform,
  rustc,
  udev,
  udevCheckHook,
  versionCheckHook,
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "udev-hid-bpf";
  version = "2.3.0-20260703";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitLab {
    owner = "libevdev";
    repo = "udev-hid-bpf";
    tag = finalAttrs.version;
    hash = "sha256-MfAiOCOE2UeS0MGyWgwJ2GW3qO2fo6TPrB9W1MT0NWQ=";
    domain = "gitlab.freedesktop.org";
  };

  patches = [
    (fetchpatch {
      url = "https://gitlab.freedesktop.org/libevdev/udev-hid-bpf/-/commit/a27f6d5499f9752c0a92c032752381b52274fce2.patch";
      hash = "sha256-zVqGt2xH2eKj1+M1dtra3g8GxqdWRn1dVYidm0ijh/M=";
      name = "llvm-23-inline-memcpy.patch";
    })
  ];

  postPatch = ''
    patchShebangs tools/generate-hwdb.py

    substituteInPlace src/bpf/meson.build \
      --replace-fail "'/usr/include/@0@'.format(target_triplet)" "'${linuxHeaders}/include'"

    substituteInPlace test/btf.py \
      --replace-fail 'ctypes.CDLL("libbpf.so"' 'ctypes.CDLL("${lib.getLib libbpf}/lib/libbpf.so"'
  '';

  nativeBuildInputs = [
    bpftools
    cargo
    llvmPackages.clang-unwrapped
    meson
    ninja
    pkg-config
    python3Packages.python
    rustPlatform.cargoSetupHook
    rustc
  ];

  buildInputs = [
    elfutils
    libbpf
    udev
    zlib
  ];

  mesonFlags = [
    (lib.mesonOption "bpfdirs" "PREFIXED_BPFDIR")
    (lib.mesonOption "bpfs" "userhacks,stable,testing")
    (lib.mesonEnable "tests" finalAttrs.finalPackage.doCheck)
    (lib.mesonOption "udevdir" "${placeholder "out"}/lib/udev")
  ];

  env.NIX_CFLAGS_COMPILE = "-fno-eliminate-unused-debug-types";

  doCheck = stdenv.buildPlatform.canExecute stdenv.hostPlatform;

  nativeCheckInputs = with python3Packages; [
    click
    gitpython
    pytest
    pytest-xdist
    rich
  ];

  doInstallCheck = true;

  nativeInstallCheckInputs = [
    udevCheckHook
    versionCheckHook
  ];

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    hash = "sha256-Jje8326ESCBI/vnyv6HIKu7R2hfG7uE0d/orx15yQ/Q=";
  };

  passthru = {
    tests = { inherit (nixosTests) udev-hid-bpf; };
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Loader for HID-BPF programs that fix HID devices";
    homepage = "https://libevdev.pages.freedesktop.org/udev-hid-bpf/";
    changelog = "https://gitlab.freedesktop.org/libevdev/udev-hid-bpf/-/releases/${finalAttrs.version}";
    license = lib.licenses.gpl2Only;
    maintainers = with lib.maintainers; [ keenanweaver ];
    platforms = lib.platforms.linux;
    mainProgram = "udev-hid-bpf";
  };
})
