{
  lib,
  stdenv,
  fetchFromGitHub,
  buildNpmPackage,
  nodejs_22,
  autoPatchelfHook,
  makeWrapper,
}:
buildNpmPackage (finalAttrs: {
  pname = "libre-closet";
  version = "0.6.0";

  src = fetchFromGitHub {
    owner = "Lazztech";
    repo = "Libre-Closet";
    tag = "v${finalAttrs.version}";
    hash = "sha256-3L8JCkRYTB4eNN8XBPjcS/1SZ7qXvyyBtsWRQJaH/G8=";
  };

  nodejs = nodejs_22;
  npmDepsHash = "sha256-QtVZXEeSMuvO5uCc4i3uPqAIibrEmEaEb38mIzWc3XU=";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];
  buildInputs = [ stdenv.cc.cc.lib ];

  postPatch = ''
    substituteInPlace src/main.ts \
      --replace-fail "3000, '0.0.0.0'" "3000, process.env.HOST ?? '0.0.0.0'"
    substituteInPlace views/assets/main.css \
      --replace-fail '@plugin "daisyui";' '@plugin "daisyui" { themes: light --default; }'
    substituteInPlace views/partials/navbar.hbs \
      --replace-fail 'h-6 w-auto dark:invert' 'h-6 w-auto'
  '';

  # Include the built assets, which upstream's .gitignore excludes from npm pack.
  preInstall = ''
    npm pkg set 'files[0]=dist' 'files[1]=public' 'files[2]=views'
  '';
  npmPruneFlags = [ "--ignore-scripts" ];

  postInstall = ''
    modules="$out/lib/node_modules/libre-closet/node_modules"

    # The lockfile installs both libc variants. Keep the glibc binaries for autoPatchelf.
    find "$modules" -type d \
      \( -name '*-linux-*-musl' -o -name '*-linuxmusl-*' \) -prune -exec rm -r {} +

    # Keep SQLite's runtime addon without the build files referencing the npm cache.
    find "$modules/better-sqlite3/build" -type f \
      ! -path '*/Release/better_sqlite3.node' -delete

    makeWrapper ${lib.getExe nodejs_22} "$out/bin/libre-closet" \
      --add-flags "$out/lib/node_modules/libre-closet/dist/main.js" \
      --set-default APP_NAME "Libre Closet" \
      --set-default NODE_ENV production \
      --set-default DATABASE_TYPE sqlite
  '';

  meta = {
    description = "Self-hosted wardrobe and outfit organizer";
    homepage = "https://github.com/Lazztech/Libre-Closet";
    license = lib.licenses.agpl3Only;
    mainProgram = "libre-closet";
    platforms = lib.platforms.linux;
    badPlatforms = [ lib.systems.inspect.patterns.isMusl ];
  };
})
