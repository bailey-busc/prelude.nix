{ lib, ... }@modArgs:

let
  inherit (builtins) match isList;
  inherit (lib)
    head
    tail
    listToAttrs
    mapAttrs
    concatMapAttrs
    ;
in
{
  attrs = import ./attrs.nix modArgs;
  fs = import ./fs.nix modArgs;
  functional = import ./functional.nix modArgs;
  lists = import ./lists.nix modArgs;
  networking = import ./networking.nix modArgs;
  paths = import ./paths.nix modArgs;

  /**
    Return true when `str` matches the regex `expr`.

    # Example

    ```nix
    hasMatch "a+" "baaa"
    => true
    ```

    # Type

    ```
    hasMatch :: String -> String -> Bool
    ```

    # Arguments

    - [expr] Regular expression string.
    - [str] Input string to test.
  */
  hasMatch = expr: str: isList (match expr str);
  parseBin = x: (fromTOML "x=0b${x}").x;

}
