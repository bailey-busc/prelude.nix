{ prelude, ... }:
{
  test-mapConcatAttrsToList = {
    expr =
      prelude.attrs.mapConcatAttrsToList
        (name: value: [
          name
          value
        ])
        {
          x = 1;
          y = 2;
        };
    expected = [
      "x"
      1
      "y"
      2
    ];
  };

  test-mergeDeep = {
    expr = prelude.attrs.mergeDeep [
      {
        a = 1;
        b = {
          c = 2;
        };
      }
      {
        b = {
          d = 3;
        };
      }
    ];
    expected = {
      a = 1;
      b = {
        c = 2;
        d = 3;
      };
    };
  };

  test-mergeShallow = {
    expr = prelude.attrs.mergeShallow [
      {
        a = 1;
        b = 2;
      }
      {
        b = 3;
        c = 4;
      }
    ];
    expected = {
      a = 1;
      b = 3;
      c = 4;
    };
  };

  test-mergeShallowPackages = {
    expr = prelude.attrs.mergeShallowPackages [
      { foo = "bar"; }
      { foo = "baz"; }
    ];
    expected = {
      foo = "baz";
    };
  };
}
