{
  lib,
  stdenv,
  fetchurl,
  fetchFromGitLab,
  SDL2,
  boost,
  bullet,
  callPackage,
  cmake,
  fetchpatch2,
  ffmpeg,
  gtest,
  lua5_2_compat,
  luajit,
  lz4,
  makeWrapper,
  mygui,
  nix-update-script,
  openal,
  openscenegraph,
  pkg-config,
  qt6Packages,
  recastnavigation,
  unshield,
  versionCheckHook,
  writableTmpDirAsHomeHook,
  yaml-cpp,
}:
let
  inherit (stdenv.hostPlatform) isDarwin isLinux isAarch64;
  isAarch64Linux = isLinux && isAarch64;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "openmw";
  version = "0.52.0";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitLab {
    owner = "OpenMW";
    repo = "openmw";
    tag = "openmw-${finalAttrs.version}";
    hash = "sha256-W/2w8peCZMbo/aQpHR4y/zzgU1bzYBHyiJRyF/60nkI=";
  };

  # components/misc/scalableicon.cpp uses QtSvg
  postPatch = ''
    substituteInPlace components/CMakeLists.txt \
      --replace-fail 'target_link_libraries(components_qt components Qt::Widgets Qt::Core)' \
        'target_link_libraries(components_qt components Qt::Widgets Qt::Core Qt::Svg)'
  ''
  # Don't fix Darwin app bundle
  # Qt only finds plugin CMake packages in qtbase's prefix
  + lib.optionalString isDarwin ''
    sed -i '/fixup_bundle/d' CMakeLists.txt

    substituteInPlace CMakeLists.txt \
      --replace-fail 'get_property(QT_QSVG_PLUGIN_PATH' \
        'find_package(Qt6QSvgPlugin REQUIRED PATHS ${qt6Packages.qtsvg}/lib/cmake/Qt6Gui NO_DEFAULT_PATH)
        find_package(Qt6QSvgIconPlugin REQUIRED PATHS ${qt6Packages.qtsvg}/lib/cmake/Qt6Gui NO_DEFAULT_PATH)
        get_property(QT_QSVG_PLUGIN_PATH'
  '';

  nativeBuildInputs = [
    cmake
    pkg-config
    qt6Packages.wrapQtAppsHook
  ]
  ++ lib.optionals isDarwin [ makeWrapper ];

  buildInputs = [
    SDL2
    boost
    ffmpeg
    (if isAarch64Linux then lua5_2_compat else luajit)
    lz4
    mygui
    openal
    qt6Packages.qttools
    recastnavigation
    unshield
    yaml-cpp
    finalAttrs.bullet'
    finalAttrs.osg'
  ]
  ++ lib.optionals isDarwin [ qt6Packages.qtsvg ];

  cmakeFlags = [
    (lib.cmakeBool "USE_LUAJIT" (!isAarch64Linux))
    (lib.cmakeBool "OPENMW_USE_SYSTEM_GOOGLETEST" true)
    (lib.cmakeBool "OPENMW_USE_SYSTEM_RECASTNAVIGATION" true)
    (lib.cmakeBool "BUILD_COMPONENTS_TESTS" finalAttrs.finalPackage.doCheck)
    (lib.cmakeBool "BUILD_OPENCS_TESTS" finalAttrs.finalPackage.doCheck)
    (lib.cmakeBool "BUILD_OPENMW_TESTS" finalAttrs.finalPackage.doCheck)
  ];

  env.SDL_VIDEODRIVER = "dummy";

  preConfigure = lib.optionalString finalAttrs.finalPackage.doCheck ''
    install -Dm644 ${finalAttrs.passthru.testTemplate} build/apps/components_tests/data/template.omwgame
  '';

  # upstream doesn't build the tests on macOS
  doCheck = !isDarwin;
  nativeCheckInputs = [ writableTmpDirAsHomeHook ];
  checkInputs = [ gtest ];

  checkPhase = ''
    runHook preCheck

    ./components-tests
    ./openmw-tests
    ./openmw-cs-tests

    runHook postCheck
  '';

  postInstall = lib.optionalString isDarwin ''
    mkdir -p $out/Applications $out/bin
    mv $out/OpenMW.app $out/OpenMW-CS.app $out/Applications/
    for exe in $out/Applications/OpenMW.app/Contents/MacOS/*; do
      makeWrapper "$exe" "$out/bin/$(basename "$exe")"
    done
    makeWrapper $out/Applications/OpenMW-CS.app/Contents/MacOS/OpenMW-CS $out/bin/openmw-cs
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  bullet' = bullet.overrideAttrs (oldAttrs: {
    cmakeFlags = (oldAttrs.cmakeFlags or [ ]) ++ [
      (lib.cmakeBool "USE_DOUBLE_PRECISION" true)
      (lib.cmakeBool "BULLET2_MULTITHREADING" true)
    ];
  });

  # If not set, OSG plugin .so files become shell scripts on Darwin.
  dontWrapQtApps = isDarwin;

  osg' = (openscenegraph.override { colladaSupport = true; }).overrideAttrs (oldAttrs: {
    patches = (oldAttrs.patches or [ ]) ++ [
      # Darwin: Without this patch, OSG won't build osgdb_png.so, which is required by OpenMW.
      (fetchpatch2 {
        url = "https://gitlab.com/OpenMW/openmw-dep/-/raw/1305497c009dc0e7a6a70fe14f0a2f92b96cbcb4/macos/osg.patch";
        hash = "sha256-Ez+AwL75JDMFCaLe8EEZWW7PLLCkT1cbS5QM29ZoUiM=";
        name = "darwin-osg-plugins-fix.patch";
      })
    ];

    cmakeFlags =
      (oldAttrs.cmakeFlags or [ ])
      ++ [
        (lib.cmakeBool "BUILD_OSG_PLUGINS_BY_DEFAULT" false)
        (lib.cmakeBool "BUILD_OSG_DEPRECATED_SERIALIZERS" false)
      ]
      ++ (map (plugin: lib.cmakeBool "BUILD_OSG_PLUGIN_${plugin}" true) [
        "BMP"
        "DAE"
        "DDS"
        "FREETYPE"
        "JPEG"
        "OSG"
        "PNG"
        "TGA"
      ]);
  });

  versionCheckKeepEnvironment = [ "SDL_VIDEODRIVER" ];

  passthru = {
    testTemplate = fetchurl {
      url = "https://gitlab.com/OpenMW/example-suite/-/raw/8966dab24692555eec720c854fb0f73d108070cd/data/template.omwgame";
      hash = "sha512-bjhkK88BPF9Japywvz7HyVU7boa4NueESCTFoF9VbJORFnIURptjGEAWhLcC11aYlr90PIWu5BmGErMxW6d41g==";
    };
    tests.integration = callPackage ./integration-test.nix { openmw = finalAttrs.finalPackage; };
    updateScript = nix-update-script {
      extraArgs = [
        "--version-regex"
        "openmw-(.*)"
      ];
    };
  };

  meta = {
    description = "Unofficial open source engine reimplementation of the game Morrowind";
    homepage = "https://openmw.org";
    changelog = "https://gitlab.com/OpenMW/openmw/-/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [
      marius851000
      sigmasquadron
      iedame
    ];
    platforms = with lib.platforms; linux ++ darwin ++ windows;
    # Nixpkgs' NT infrastructure is currently incapable of building this.
    badPlatforms = lib.platforms.windows;
    mainProgram = "openmw";
  };
})
