{
  lib,
  python3Packages,
  fetchFromGitHub,
  copyDesktopItems,
  katago,
  makeDesktopItem,
  writableTmpDirAsHomeHook,
  xclip,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "katrain";
  version = "1.21.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "sanderland";
    repo = "katrain";
    tag = "v${finalAttrs.version}";
    hash = "sha256-kUUR4QYlK7tC6HLDWWBevb1CYIgNtlfLL1UQZUtdCJk=";
  };

  postPatch = ''
    rm katrain/KataGo/{katago,*.exe,*.dll}
  '';

  nativeBuildInputs = [ copyDesktopItems ];

  build-system = [ python3Packages.hatchling ];

  pythonRelaxDeps = [ "chardet" ];

  dependencies = with python3Packages; [
    certifi
    chardet
    docutils
    ffpyplayer
    kivy
    pysgf
    screeninfo
    urllib3
    websocket-client
  ];

  nativeCheckInputs = [
    python3Packages.pytestCheckHook
    writableTmpDirAsHomeHook
  ];

  disabledTests = [
    # GPU required
    "test_ai_strategies"
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "katrain";
      desktopName = "KaTrain";
      comment = finalAttrs.meta.description;
      exec = "katrain";
      icon = "katrain";
      categories = [
        "Game"
        "BoardGame"
      ];
    })
  ];

  postInstall = ''
    ln -s ${lib.getExe (katago.override { enableContrib = true; })} \
      $out/${python3Packages.python.sitePackages}/katrain/KataGo/katago
    install -Dm444 katrain/img/icon.png $out/share/icons/hicolor/256x256/apps/katrain.png
  '';

  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ xclip ])
  ];

  pythonImportsCheck = [ "katrain" ];

  meta = {
    inherit (katago.meta) platforms;
    description = "Go/Baduk/Weiqi playing and teaching app with a variety of AIs";
    homepage = "https://github.com/sanderland/katrain";
    changelog = "https://github.com/sanderland/katrain/releases/tag/${finalAttrs.src.tag}";
    license = with lib.licenses; [
      mit
      ofl
      unfreeRedistributable # Flaticon icons and the digital-7 font
    ];
    maintainers = with lib.maintainers; [ derdennisop ];
    mainProgram = "katrain";
  };
})
