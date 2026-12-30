{
  stdenv,
  boost,
  cmake,
  config,
  cudaPackages,
  eigen,
  fetchFromGitHub,
  gperftools,
  lib,
  libzip,
  makeWrapper,
  ocl-icd,
  opencl-headers,
  openssl,
  writeShellScriptBin,
  enableAVX2 ? stdenv.hostPlatform.avx2Support,
  backend ? if config.cudaSupport then "cuda" else "opencl",
  enableBigBoards ? false,
  enableContrib ? false,
  enableTcmalloc ? true,
  enableTrtPlanCache ? false,
}:

assert lib.assertOneOf "backend" backend [
  "opencl"
  "cuda"
  "tensorrt"
  "eigen"
];

let
  githash = "fd0723fdbc0e9d82cf269c9630af8c27c57c07c4";
  fakegit = writeShellScriptBin "git" "echo ${githash}";
  stdenv' =
    if
      builtins.elem backend [
        "cuda"
        "tensorrt"
      ]
    then
      cudaPackages.backendStdenv
    else
      stdenv;
in
stdenv'.mkDerivation rec {
  pname = "katago";
  version = "1.18.2";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "lightvector";
    repo = "katago";
    tag = "v${version}";
    hash = "sha256-Zotrh4bnMvQkTRfGznxj8VYTZ9qjBVDwrJ/1XF6olIE=";
  };

  nativeBuildInputs = [
    cmake
    makeWrapper
  ]
  ++ lib.optionals (backend == "cuda") [ cudaPackages.cuda_nvcc ];

  buildInputs = [
    libzip
    boost
  ]
  ++ lib.optionals (backend == "eigen") [ eigen ]
  ++ lib.optionals (backend == "cuda") (
    with cudaPackages;
    [
      cccl
      cuda_cudart
      cuda_nvrtc
      cudnn
      libcublas
    ]
  )
  ++ lib.optionals (backend == "tensorrt") (
    with cudaPackages;
    [
      cuda_cudart
      tensorrt
    ]
  )
  ++ lib.optionals (backend == "opencl") [
    opencl-headers
    ocl-icd
  ]
  ++ lib.optionals enableContrib [ openssl ]
  ++ lib.optionals enableTcmalloc [ gperftools ];

  cmakeFlags = [
    (lib.cmakeFeature "USE_BACKEND" (lib.toUpper backend))
    (lib.cmakeBool "USE_AVX2" enableAVX2)
    (lib.cmakeBool "USE_TCMALLOC" enableTcmalloc)
    (lib.cmakeBool "USE_BIGGER_BOARDS_EXPENSIVE" enableBigBoards)
    (lib.cmakeBool "USE_CACHE_TENSORRT_PLAN" enableTrtPlanCache)
    (lib.cmakeBool "NO_GIT_REVISION" (!enableContrib))
  ]
  ++ lib.optionals enableContrib [
    (lib.cmakeBool "BUILD_DISTRIBUTED" true)
    (lib.cmakeFeature "GIT_EXECUTABLE" "${fakegit}/bin/git")
  ];

  preConfigure = ''
    cd cpp/
  ''
  + lib.optionalString (backend == "cuda" || backend == "tensorrt") ''
    export CUDA_PATH="${cudaPackages.cuda_nvcc}"
    export EXTRA_LDFLAGS="-L/run/opengl-driver/lib"
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin; cp katago $out/bin;
  ''
  + lib.optionalString (backend == "cuda" || backend == "tensorrt") ''
    wrapProgram $out/bin/katago \
      --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib"
  ''
  + ''
    runHook postInstall
  '';

  meta = {
    description = "Go engine modeled after AlphaGo Zero";
    mainProgram = "katago";
    homepage = "https://github.com/lightvector/katago";
    changelog = "https://github.com/lightvector/KataGo/releases/tag/${src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.omnipotententity ];
    platforms = [ "x86_64-linux" ];
  };
}
