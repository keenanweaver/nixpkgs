{
  lib,
  fetchFromGitHub,
  installShellFiles,
  libusb1,
  linuxHeaders,
  nix-update-script,
  nixosTests,
  openssl,
  python3Packages,
  qt6,
  udevCheckHook,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "deadband";
  version = "0.9.1";

  src = fetchFromGitHub {
    owner = "broroeror";
    repo = "deadband";
    tag = "v${finalAttrs.version}";
    hash = "sha256-enidBZ+FPo+UsDByi61oRSXDcXyUTias4SC/woc+wlk=";
  };

  postPatch = ''
    substituteInPlace vendors/gamesir/usb_transport.py \
      --replace-fail "ctypes.util.find_library('usb-1.0')" "'${lib.getLib libusb1}/lib/libusb-1.0.so'"

    substituteInPlace tests/test_host_toggle.py \
      --replace-fail /usr/include/linux/input-event-codes.h ${linuxHeaders}/include/linux/input-event-codes.h

    rm qml/App/*.qsb translations/*.qm
  '';

  nativeBuildInputs = [
    installShellFiles
    qt6.qtshadertools
    qt6.qttools
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtimageformats
    qt6.qtmultimedia
    qt6.qtsvg
  ];

  env.PYTHONDONTWRITEBYTECODE = "1";

  buildPhase = ''
    runHook preBuild

    python3 tools/translations.py

    for shader in qml/App/patterns.{frag,vert}; do
      qsb --glsl "300 es,130,150" --hlsl 50 --msl 12 -o $shader.qsb $shader
    done

    runHook postBuild
  '';

  nativeCheckInputs = [
    openssl
    python3Packages.unittestCheckHook
    udevCheckHook
    versionCheckHook
    writableTmpDirAsHomeHook
  ];

  preCheck = ''
    export QML2_IMPORT_PATH=${
      lib.makeSearchPath qt6.qtbase.qtQmlPrefix [
        qt6.qtdeclarative
        qt6.qtmultimedia
      ]
    }
  '';

  postCheck = ''
    python3 smoke_test.py
    python3 -m unittest continuous_trigger_tests
    QT_QPA_PLATFORM=offscreen python3 continuous_trigger_ui_test.py
    QT_QPA_PLATFORM=offscreen python3 macro_page_ui_test.py
    python3 vendors/logitech/offline_checks.py
  '';

  installPhase = ''
    runHook preInstall

    install -Dm644 -t $out/share/deadband *.py

    runHook postInstall
  '';

  postInstall = ''
    install -Dm644 -t $out/share/deadband 70-gamesir.rules
    rm $out/share/deadband/{continuous_trigger_tests,continuous_trigger_ui_test,macro_page_ui_test,smoke_test}.py
    cp -r qml vendors $out/share/deadband
    install -Dm644 -t $out/share/deadband/translations translations/*.qm
    install -Dm644 -t $out/share/deadband/assets assets/{glyph-pad,glyph-pad-dark,icon}.png
    install -Dm644 -t $out/share/deadband/packaging/udev packaging/udev/70-deadband-g502x.rules

    install -Dm644 -t $out/lib/udev/rules.d 70-gamesir.rules packaging/udev/70-deadband-g502x.rules
    install -Dm644 -t $out/share/applications packaging/deadband.desktop
    install -Dm644 assets/icon.png $out/share/icons/hicolor/256x256/apps/deadband.png
    for size in 48 64 128; do
      install -Dm644 assets/icon-$size.png $out/share/icons/hicolor/''${size}x$size/apps/deadband.png
    done

    installShellCompletion --cmd deadband \
      --bash completions/bash/deadband \
      --fish completions/fish/deadband.fish \
      --zsh completions/zsh/_deadband
  '';

  postFixup = ''
    makeQtWrapper ${python3Packages.python.interpreter} $out/bin/deadband \
      --add-flags $out/share/deadband/deadband.py \
      --prefix PATH : ${lib.makeBinPath [ openssl ]} \
      --prefix PYTHONPATH : "$program_PYTHONPATH"
  '';

  dependencies = with python3Packages; [
    hidapi
    pyside6
  ];

  dontWrapQtApps = true;
  pyproject = false;

  unittestFlags = [
    "-s"
    "tests"
  ];

  versionCheckKeepEnvironment = [ "PYTHONDONTWRITEBYTECODE" ];

  passthru = {
    tests = { inherit (nixosTests) deadband; };
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Configuration app for GameSir controllers and Logitech mice";
    homepage = "https://github.com/broroeror/deadband";
    changelog = "https://github.com/broroeror/deadband/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ keenanweaver ];
    platforms = lib.platforms.linux;
    mainProgram = "deadband";
  };
})
