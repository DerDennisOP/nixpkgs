{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  hatchling,
  chardet,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "pysgf";
  version = "1.1.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "sanderland";
    repo = "pysgf";
    tag = "v${finalAttrs.version}";
    hash = "sha256-832VwHcajYfVmHdzTRYy5OnL3RYZZsvycVKSOOZNe0A=";
  };

  build-system = [ hatchling ];

  dependencies = [ chardet ];

  nativeCheckInputs = [ pytestCheckHook ];

  pythonImportsCheck = [ "pysgf" ];

  meta = {
    description = "Simple parser for records of Go games (SGF, NGF, GIB)";
    homepage = "https://github.com/sanderland/pysgf";
    changelog = "https://github.com/sanderland/pysgf/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ derdennisop ];
  };
})
