{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  easyrpg-player,
  expat,
  fluidsynth,
  glaze,
  icu,
  inih,
  kddockwidgets,
  kdePackages,
  ninja,
  nix-update-script,
  pkg-config,
  qt6,
  rpgsync,
  soundfont-fluid,
  unzip,
  writableTmpDirAsHomeHook,
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "easyrpg-editor";
  version = "0.2.27";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "oulianov";
    repo = "Editor";
    tag = "v${finalAttrs.version}";
    hash = "sha256-2RvW6VlyOzag18aqHX1YS9vfg+qQpqWL+vD8j8K+lRs=";
    # liblcf fork, keeps Maniac Patch data
    fetchSubmodules = true;
  };

  # our easyrpg-player can't be shipped in exported games
  postPatch = ''
    substituteInPlace src/common/midi_synth.cpp \
      --replace-fail 'QStringLiteral("fluidsynth")' 'QStringLiteral("${lib.getLib fluidsynth}/lib/libfluidsynth")'
    substituteInPlace src/common/soundfont.cpp \
      --replace-fail "/usr/share/soundfonts/FluidR3_GM.sf2" "${soundfont-fluid}/share/soundfonts/FluidR3_GM2-2.sf2"
    substituteInPlace src/model/launcher_download.cpp \
      --replace-fail 'add(QStandardPaths::findExecutable(QStringLiteral("easyrpg-player")));' ""
  '';

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
    ninja
    pkg-config
    qt6.qttools
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    expat
    glaze
    icu
    inih
    kddockwidgets
    kdePackages.kirigami
    kdePackages.qqc2-breeze-style
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtmultimedia
    qt6.qtsvg
    zlib
  ];

  cmakeFlags = [
    (lib.cmakeFeature "EDITOR_UPDATE_REPOSITORY" "")
    (lib.cmakeFeature "EDITOR_TEST_PROJECT" "${rpgsync.testGame}/TestGame-2003")
  ];

  doCheck = true;
  nativeCheckInputs = [ writableTmpDirAsHomeHook ];

  qtWrapperArgs = [
    "--suffix"
    "PATH"
    ":"
    (lib.makeBinPath [
      easyrpg-player
      rpgsync
      unzip
    ])
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Editor for RPG Maker 2000 and 2003 games (oulianov's fork)";
    homepage = "https://github.com/oulianov/Editor";
    changelog = "https://github.com/oulianov/Editor/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [ keenanweaver ];
    platforms = lib.platforms.linux;
    mainProgram = "easyrpg-editor";
  };
})
