{ prelude, ... }:
{
  test-compose = {
    expr =
      let
        addOne = x: x + 1;
        double = x: x * 2;
      in
      prelude.functional.compose double addOne 3;
    expected = 8;
  };

  test-composeAll = {
    expr =
      let
        addOne = x: x + 1;
        double = x: x * 2;
        subtractThree = x: x - 3;
      in
      prelude.functional.composeAll [ double addOne subtractThree ] 5;
    expected = 6;
  };

  test-call = {
    expr = prelude.functional.call (x: x + 1) 5;
    expected = 6;
  };

  test-apply = {
    expr = prelude.functional.apply 5 (x: x + 1);
    expected = 6;
  };
}
