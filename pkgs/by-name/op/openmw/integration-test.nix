{
  lib,
  fetchFromGitLab,
  mesa,
  openmw,
  python3,
  runCommand,
  xvfb-run,
}:

runCommand "openmw-integration-test"
  {
    __structuredAttrs = true;
    strictDeps = true;

    src = fetchFromGitLab {
      owner = "OpenMW";
      repo = "example-suite";
      rev = "a1ba6fc9d7315c2158ef4c60349fc4e71b7ca343";
      hash = "sha256-GKGCXJZRSZr6TR9suJ1mhH9CdCwRt4i6g/YYEVKGKqI=";
      fetchLFS = true;

      sparseCheckout = [
        "example_animated_creature/data"
        "example_static_props/data"
        "game_template/data"
        "integration_tests/data"
        "the_hub/data"
      ];
    };

    nativeBuildInputs = [
      mesa.llvmpipeHook
      python3
      xvfb-run
    ];

    env = {
      ALSOFT_DRIVERS = "null";
      OPENMW_DISABLE_CRASH_CATCHER = 1;
    };

    meta.platforms = lib.platforms.linux;
  }
  # navmesh tests are flaky
  ''
    export HOME=$(mktemp -d)

    for filter in '^[^cf]' '^c[^a]' '^cam'; do
      xvfb-run --auto-servernum --server-args='-screen 0 640x480x24x60' \
        python3 ${openmw.src}/scripts/integration_tests.py \
          --verbose \
          --omw ${lib.getExe openmw} \
          --workdir output \
          --config $src \
          --data $src/game_template/data \
          --data $src/example_animated_creature/data \
          --data $src/the_hub/data \
          --data $src/integration_tests/data \
          --data $src/example_static_props/data \
          --test_filter "$filter" \
          ${openmw.src}/scripts/data/integration_tests
    done

    touch $out
  ''
