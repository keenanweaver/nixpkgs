{
  lib,
  fetchFromGitHub,
  nix-update-script,
  python3Packages,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "rpgsync";
  version = "0.3.2";

  src = fetchFromGitHub {
    owner = "oulianov";
    repo = "rpgsync";
    tag = "v${finalAttrs.version}";
    hash = "sha256-4C70LrKQkNoeGTdzpCRDjP8/fdzIKPu4B4XMc/VRbXI=";
  };

  nativeCheckInputs = with python3Packages; [
    pytest-xdist
    pytestCheckHook
  ];

  preCheck = ''
    cp -r ${finalAttrs.passthru.testGame} TestGame
    chmod -R u+w TestGame
    export TESTGAME=$PWD/TestGame
  '';

  build-system = with python3Packages; [ uv-build ];

  dependencies = with python3Packages; [
    pydantic
    rich
    ruff
    typer
  ];

  pyproject = true;
  pythonImportsCheck = [ "rpgsync" ];

  passthru = {
    # rev from .github/workflows/release.yml
    testGame = fetchFromGitHub {
      owner = "oulianov";
      repo = "TestGame";
      rev = "0aa7d7b50fad91b41768a60271902bceefc2f9da";
      hash = "sha256-Bqgmqo2OTIPsh0qfyvko/DVDZrcoQBhLpJCyd9m+dYU=";
    };
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Convert RPG Maker 2000/2003 events to Python scripts and keep both in sync";
    homepage = "https://github.com/oulianov/rpgsync";
    changelog = "https://github.com/oulianov/rpgsync/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ keenanweaver ];
    mainProgram = "rpgsync";
  };
})
