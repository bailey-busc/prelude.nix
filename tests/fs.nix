{ prelude, ... }:
{
  test-isFileKind-regular = {
    expr = prelude.fs.isFileKind "regular";
    expected = true;
  };

  test-isFileKind-directory = {
    expr = prelude.fs.isFileKind "directory";
    expected = false;
  };

  test-isDirectoryKind = {
    expr = prelude.fs.isDirectoryKind "directory";
    expected = true;
  };

  test-isNix = {
    expr = prelude.fs.isNix ./foo.nix;
    expected = true;
  };

  test-isNix-false = {
    expr = prelude.fs.isNix ./foo.txt;
    expected = false;
  };

  test-isDefaultNix = {
    expr = prelude.fs.isDefaultNix ./default.nix;
    expected = true;
  };

  test-isDefaultNix-false = {
    expr = prelude.fs.isDefaultNix ./foo.nix;
    expected = false;
  };

  test-isNonDefaultNix = {
    expr = prelude.fs.isNonDefaultNix ./foo.nix;
    expected = true;
  };

  test-safeReadDirectory-empty = {
    expr = prelude.fs.safeReadDirectory /nonexistent/path;
    expected = { };
  };
}
