{ prelude, ... }:
{
  test-distribute-even = {
    expr = prelude.lists.distribute [ "a" "b" ] [ 1 2 3 4 ];
    expected = {
      a = [
        1
        2
      ];
      b = [
        3
        4
      ];
    };
  };

  test-distribute-uneven = {
    expr = prelude.lists.distribute [ "a" "b" ] [ 1 2 3 4 5 ];
    expected = {
      a = [
        1
        2
        3
      ];
      b = [
        4
        5
      ];
    };
  };

  test-distribute-more-buckets = {
    expr =
      prelude.lists.distribute
        [ "a" "b" "c" ]
        [
          1
          2
          3
          4
          5
          6
          7
        ];
    expected = {
      a = [
        1
        2
        3
      ];
      b = [
        4
        5
      ];
      c = [
        6
        7
      ];
    };
  };

  test-distribute-empty-items = {
    expr = prelude.lists.distribute [ "a" "b" ] [ ];
    expected = {
      a = [ ];
      b = [ ];
    };
  };
}
