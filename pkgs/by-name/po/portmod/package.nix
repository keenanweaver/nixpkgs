{
  lib,
  fetchFromGitLab,
  bubblewrap,
  cacert,
  cargo,
  git,
  imagemagick,
  installShellFiles,
  openmw,
  pkg-config,
  python3Packages,
  rustPlatform,
  rustc,
  tes3cmd,
  tr-patcher,
  versionCheckHook,
  writableTmpDirAsHomeHook,
  zstd,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "portmod";
  version = "2.9.2";

  src = fetchFromGitLab {
    owner = "portmod";
    repo = "portmod";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/cO+NrGJwHj0S6Ubo8uXaIx/Qw+6V71mhLPLYIcscZI=";
  };

  nativeBuildInputs = [
    cargo
    installShellFiles
    pkg-config
    python3Packages.argcomplete
    rustPlatform.cargoSetupHook
    rustc
  ];

  buildInputs = [ zstd ];

  nativeCheckInputs = [
    bubblewrap
    git
    python3Packages.pytestCheckHook
    versionCheckHook
    writableTmpDirAsHomeHook
  ];

  preCheck = ''
    cp $out/${python3Packages.python.sitePackages}/portmodlib/portmod*.so portmodlib/
  '';

  postInstall = ''
    rm $out/bin/portmod-gui

    installShellCompletion --cmd portmod \
      --bash <(register-python-argcomplete portmod --shell bash) \
      --fish <(register-python-argcomplete portmod --shell fish) \
      --zsh <(register-python-argcomplete portmod --shell zsh)
  '';

  build-system = with python3Packages; [
    setuptools
    setuptools-rust
    setuptools-scm
  ];

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    hash = "sha256-WT1jn0j47SgCorrR5Rak16nkqF56YuYpLYW2/xZkNfk=";
  };

  dependencies = with python3Packages; [
    argcomplete
    chardet
    colorama
    fasteners
    gitpython
    packaging
    patool
    progressbar2
    python-sat
    redbaron
    requests
    restrictedpython
  ];

  makeWrapperArgs = [
    "--set-default"
    "GIT_SSL_CAINFO"
    "${cacert}/etc/ssl/certs/ca-bundle.crt"
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      bubblewrap
      git
      imagemagick
      openmw
      tes3cmd
      tr-patcher
    ])
  ];

  pyproject = true;

  pythonImportsCheck = [
    "portmod"
    "portmodlib.portmod"
  ];

  meta = {
    description = "Mod manager for openMW based on portage";
    homepage = "https://gitlab.com/portmod/portmod";
    changelog = "https://gitlab.com/portmod/portmod/-/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ marius851000 ];
    platforms = lib.platforms.linux;
    mainProgram = "portmod";
  };
})
