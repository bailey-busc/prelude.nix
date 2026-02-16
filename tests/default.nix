{ prelude, ... }@modArgs:
{
  test-hasMatch-true = {
    expr = prelude.hasMatch ".*a+.*" "baaa";
    expected = true;
  };

  test-hasMatch-false = {
    expr = prelude.hasMatch "z+" "baaa";
    expected = false;
  };

  test-parseBin = {
    expr = prelude.parseBin "1010";
    expected = 10;
  };

  attrs = import ./attrs.nix modArgs;
  functional = import ./functional.nix modArgs;
  lists = import ./lists.nix modArgs;
  networking = import ./networking.nix modArgs;
  fs = import ./fs.nix modArgs;
  paths = import ./paths.nix modArgs;
}
