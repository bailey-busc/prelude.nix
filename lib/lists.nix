{ ... }:
let
  inherit (builtins)
    length
    elemAt
    genList
    foldl'
    ;
in
{
  /*
    Distributes elements of `items` evenly across `buckets`.
    Returns an attrset where keys are bucket elements and values are lists of assigned items.

    Example:
      distribute ["a" "b" "c"] [1 2 3 4 5 6 7]
      => { a = [1 2 3]; b = [4 5]; c = [6 7]; }
  */
  distribute =
    buckets: items:
    let

      n = length buckets;
      m = length items;
      base = m / n;
      remainder = m - (base * n);

      # First `remainder` buckets get (base + 1) items, rest get `base`
      bucketInfo = genList (i: {
        bucket = elemAt buckets i;
        size = base + (if i < remainder then 1 else 0);
      }) n;

      # Fold to accumulate offset and build attrset
      result =
        foldl'
          (acc: info: {
            offset = acc.offset + info.size;
            attrs = acc.attrs // {
              ${info.bucket} = genList (j: elemAt items (acc.offset + j)) info.size;
            };
          })
          {
            offset = 0;
            attrs = { };
          }
          bucketInfo;
    in
    result.attrs;
}
