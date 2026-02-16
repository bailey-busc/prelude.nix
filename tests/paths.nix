{ prelude, ... }:
{
  test-splitFileExtension = {
    expr = prelude.paths.splitFileExtension "my-file.md";
    expected = [
      "my-file"
      "md"
    ];
  };

  test-hasAnyFileExtension-true = {
    expr = prelude.paths.hasAnyFileExtension "my-file.txt";
    expected = true;
  };

  test-hasAnyFileExtension-false = {
    expr = prelude.paths.hasAnyFileExtension "my-file";
    expected = false;
  };

  test-getFileExtension = {
    expr = prelude.paths.getFileExtension "my-file.final.txt";
    expected = "txt";
  };

  test-hasFileExtension-true = {
    expr = prelude.paths.hasFileExtension "txt" "my-file.txt";
    expected = true;
  };

  test-hasFileExtension-false = {
    expr = prelude.paths.hasFileExtension "md" "my-file.txt";
    expected = false;
  };

  test-getFileNameWithoutExtension = {
    expr = prelude.paths.getFileNameWithoutExtension ./some-directory/my-file.pdf;
    expected = "my-file";
  };

  test-getParentDirectory = {
    expr = prelude.paths.getParentDirectory "/a/b/c";
    expected = "b";
  };
}
