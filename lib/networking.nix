# https://github.com/chayleaf/nixos-router/blob/3455070b0aaadfa884c1e31df7aef732c17cf4ac/nix
{ lib, ... }:
let

  inherit (builtins)
    zipAttrsWith
    head
    genList
    bitXor
    length
    foldl'
    bitOr
    bitAnd
    concatStringsSep
    elemAt
    ;

  inherit (lib)
    flip
    zipListsWith
    toLower
    splitString
    toHexString
    hasInfix
    take
    drop
    reverseList
    toIntBase10
    fromHexString
    mod
    fixedWidthString
    ;
  inherit (lib.types) strMatching;
  inherit (lib.prelude) hasMatch;
in
rec {

  /**
    Zip attributes and take the head value for each key.

    # Example

    ```nix
    zipHeads { a = [1 2]; b = ["x" "y"]; }
    => { a = 1; b = "x"; }
    ```

    # Type

    ```
    zipHeads :: AttrSet -> AttrSet
    ```

    # Arguments

    - [set] Attribute set with list values.
  */
  zipHeads = zipAttrsWith (_: head);

  /**
    Generate an integer with `count` least-significant bits set to 1.

    # Example

    ```nix
    gen1Bits 4
    => 15
    ```

    # Type

    ```
    gen1Bits :: Int -> Int
    ```

    # Arguments

    - [count] Number of low bits to set.
  */
  gen1Bits = count: if count == 0 then 0 else (gen1Bits (count - 1)) * 2 + 1;
  /**
    Left shift `a` by `b` bits using integer arithmetic.

    # Example

    ```nix
    lshift 3 2
    => 12
    ```

    # Type

    ```
    lshift :: Int -> Int -> Int
    ```

    # Arguments

    - [a] Value to shift.
    - [b] Number of bits to shift left.
  */
  lshift = a: b: if b == 0 then a else lshift (a * 2) (b - 1);
  /**
    Right shift `a` by `b` bits using integer arithmetic.

    # Example

    ```nix
    rshift 12 2
    => 3
    ```

    # Type

    ```
    rshift :: Int -> Int -> Int
    ```

    # Arguments

    - [a] Value to shift.
    - [b] Number of bits to shift right.
  */
  rshift = a: b: if b == 0 then a else rshift (a / 2) (b - 1);
  /**
    Generate a `total`-bit integer with `set` most-significant bits set.

    # Example

    ```nix
    genIntMask 8 3
    => 224
    ```

    # Type

    ```
    genIntMask :: Int -> Int -> Int
    ```

    # Arguments

    - [total] Total bit width.
    - [set] Number of most-significant bits to set.
  */
  genIntMask = total: set: lshift (gen1Bits set) (total - set);

  /**
    Generate an IPv4 subnet mask list for `prefixLength`.

    # Example

    ```nix
    genMask4 24
    => [ 255 255 255 0 ]
    ```

    # Type

    ```
    genMask4 :: Int -> [Int]
    ```

    # Arguments

    - [prefixLength] CIDR prefix length.
  */
  genMask4 =
    prefixLength:
    genList (
      i:
      let
        len = prefixLength - i * 8;
      in
      if len <= 0 then
        0
      else if len >= 8 then
        255
      else
        genIntMask 8 len
    ) 4;
  /**
    Generate an IPv6 subnet mask list for `prefixLength`.

    # Example

    ```nix
    genMask6 64
    => [ 65535 65535 65535 65535 0 0 0 0 ]
    ```

    # Type

    ```
    genMask6 :: Int -> [Int]
    ```

    # Arguments

    - [prefixLength] CIDR prefix length.
  */
  genMask6 =
    prefixLength:
    genList (
      i:
      let
        len = prefixLength - i * 16;
      in
      if len <= 0 then
        0
      else if len >= 16 then
        65535
      else
        genIntMask 16 len
    ) 8;

  /**
    Invert an IPv4 subnet mask list.

    # Example

    ```nix
    invMask4 [ 255 255 255 0 ]
    => [ 0 0 0 255 ]
    ```

    # Type

    ```
    invMask4 :: [Int] -> [Int]
    ```

    # Arguments

    - [mask] IPv4 mask list.
  */
  invertMask4 = map (bitXor 255);
  /**
    Invert an IPv6 subnet mask list.

    # Example

    ```nix
    invMask6 [ 65535 0 0 0 0 0 0 0 ]
    => [ 0 65535 65535 65535 65535 65535 65535 65535 ]
    ```

    # Type

    ```
    invMask6 :: [Int] -> [Int]
    ```

    # Arguments

    - [mask] IPv6 mask list.
  */
  invertMask6 = map (bitXor 65535);
  /**
    Invert a subnet mask list (IPv4 or IPv6).

    # Example

    ```nix
    invMask [ 255 255 0 0 ]
    => [ 0 0 255 255 ]
    ```

    # Type

    ```
    invMask :: [Int] -> [Int]
    ```

    # Arguments

    - [mask] Mask list.
  */
  invertMask = mask: (if length mask == 4 then invertMask4 else invertMask6) mask;

  /**
    Bitwise OR of two mask lists.

    # Example

    ```nix
    orMask [ 255 0 0 0 ] [ 0 255 0 0 ]
    => [ 255 255 0 0 ]
    ```

    # Type

    ```
    orMask :: [Int] -> [Int] -> [Int]
    ```

    # Arguments

    - [a] Left mask list.
    - [b] Right mask list.
  */
  orMask = zipListsWith bitOr;
  /**
    Bitwise AND of two mask lists.

    # Example

    ```nix
    andMask [ 255 255 0 0 ] [ 255 0 255 0 ]
    => [ 255 0 0 0 ]
    ```

    # Type

    ```
    andMask :: [Int] -> [Int] -> [Int]
    ```

    # Arguments

    - [a] Left mask list.
    - [b] Right mask list.
  */
  andMask = zipListsWith bitAnd;

  /**
    Apply a subnet mask to an address and return a normalized CIDR record.

    # Example

    ```nix
    applyMask { address = "10.0.1.9"; prefixLength = 24; }

    => { address = "10.0.1.0"; prefixLength = 24; }
    ```

    # Type

    ```
    applyMask :: { address :: String; prefixLength :: Int; } -> { address :: String; prefixLength :: Int; }
    ```

    # Arguments

    - [cidr] Record containing `address` and `prefixLength`.
  */
  applyMask =
    { address, prefixLength }:
    let
      parsed = parseIp address;
      subnetMask = (if length parsed == 4 then genMask4 else genMask6) prefixLength;
    in
    {
      address = serializeIp (andMask subnetMask parsed);
      inherit prefixLength;
    };

  ip4Regex =
    let
      compRegex = "(25[0-5]|(2[0-4]|10|1?[1-9])?[0-9])";
    in
    "(${compRegex}\\.){3}${compRegex}";

  cidr4Regex = "${ip4Regex}/(3[0-2]|[1-2]?[0-9])";

  ip6Regex =
    let
      compRegex = "([1-9a-f][0-9a-f]{0,3}|0)";
      compStartRegex = "([1-9a-f][0-9a-f]{0,3}:|0:)";
      compEndRegex = "(:[1-9a-f][0-9a-f]{0,3}|:0)";
      # exactly n components with trailing :
      compStartExact = n: if n == 1 then "${compRegex}:" else "${compStartRegex}{${toString n}}";
      compEndUpTo = n: if n == 1 then ":${compRegex}?" else "(:|${compEndRegex}{1,${toString n}})";
    in
    concatStringsSep "|" [
      # the end is either :: or :${compRegex}
      "${compStartExact 7}(:|${compRegex})"
      # there's :: in the middle
      (compStartExact 6 + compEndUpTo 1)
      (compStartExact 5 + compEndUpTo 2)
      (compStartExact 4 + compEndUpTo 3)
      (compStartExact 3 + compEndUpTo 4)
      (compStartExact 2 + compEndUpTo 5)
      (compStartExact 1 + compEndUpTo 6)
      # there's :: at the start
      (":" + compEndUpTo 7)
    ];

  cidr6Regex = "(${ip6Regex})/(12[0-8]|(1[01]|[1-9]?)[0-9])";

  # NixOS module types for validating IP and CIDR strings.
  types = {
    ipv4 = strMatching ip4Regex;
    ipv6 = strMatching ip6Regex;
    ip = strMatching "${ip4Regex}|${ip6Regex}";
    cidr4 = strMatching cidr4Regex;
    cidr6 = strMatching cidr6Regex;
    cidr = strMatching "${cidr4Regex}|${cidr6Regex}";
  };
  /**
    Parse an IPv4 address string into a list of octets.

    # Example

    ```nix
    parseIp4 "10.0.0.1"
    => [ 10 0 0 1 ]
    ```

    # Type

    ```
    parseIp4 :: String -> [Int]
    ```

    # Arguments

    - [s] IPv4 address string.
  */
  parseIp4 = s: map toIntBase10 (splitString "." s);
  /**
    Serialize an IPv4 address from a list of octets.

    # Example

    ```nix
    serializeIp4 [ 10 0 0 1 ]
    => "10.0.0.1"
    ```

    # Type

    ```
    serializeIp4 :: [Int] -> String
    ```

    # Arguments

    - [ip] List of IPv4 octets.
  */
  serializeIp4 = ip: concatStringsSep "." (map toString ip);

  /**
    Parse an IPv6 address string into a list of 8 hextets.

    # Example

    ```nix
    parseIp6 "fd00::1"
    => [ 64768 0 0 0 0 0 0 1 ]
    ```

    # Type

    ```
    parseIp6 :: String -> [Int]
    ```

    # Arguments

    - [s] IPv6 address string.
  */
  parseIp6 =
    s:
    let
      # parts before and after ::
      halves = map (x: if x == "" then [ ] else map fromHexString (splitString ":" x)) (
        splitString "::" s
      );
      a = head halves;
      b = if length halves == 1 then [ ] else elemAt halves 1;
    in
    a ++ (genList (_: 0) (8 - length a - length b)) ++ b;

  /**
    Serialize an IPv6 address from a list of hextets using `::` compression.

    # Example

    ```nix
    serializeIp6 [ 64768 0 0 0 0 0 0 1 ]
    => "fd00::1"
    ```

    # Type

    ```
    serializeIp6 :: [Int] -> String
    ```

    # Arguments

    - [ip] List of IPv6 hextets.
  */
  serializeIp6 =
    ip:
    let
      # finds the longest zero-only sequence in a parsed IPv6
      # returns an attrset with maxStart (start of the sequence) and maxLen (sequence length)
      longestZeroSeq = flip foldl' { } (
        {
          curLen ? 0,
          maxLen ? 0,
          curStart ? -1,
          maxStart ? -1,
          i ? 0,
        }:
        n:
        let
          updateCur = n == 0;
          newCurLen = if updateCur then curLen + 1 else 0;
          # prefer :: in the middle, as it saves more space (a::b vs ::a:b/a:b::)
          updateMax = newCurLen > maxLen || (maxLen == newCurLen && maxStart <= 0);
          newCurStart = if updateCur then (if curStart == -1 then i else curStart) else -1;
        in
        {
          i = i + 1;
          curLen = newCurLen;
          curStart = newCurStart;
          maxLen = if updateMax then newCurLen else maxLen;
          maxStart = if updateMax then newCurStart else maxStart;
        }
      );
      # find longest sequence of zeroes in the IP (max = length, maxS = start)
      inherit (longestZeroSeq ip) maxLen maxStart;
      hextets = map (x: toLower (toHexString x)) ip;
      join = concatStringsSep ":";
    in
    if maxStart == -1 then
      join hextets
    else
      join (take maxStart hextets) + "::" + join (drop (maxStart + maxLen) hextets);

  /**
    Parse an IPv4 or IPv6 address into a list of components.

    # Example

    ```nix
    parseIp "10.0.0.1"
    => [ 10 0 0 1 ]
    ```

    # Type

    ```
    parseIp :: String -> [Int]
    ```

    # Arguments

    - [serialized] IPv4 or IPv6 address string.
  */
  parseIp = serialized: if hasInfix ":" serialized then parseIp6 serialized else parseIp4 serialized;
  /**
    Serialize an IPv4 or IPv6 address from a component list.

    # Example

    ```nix
    serializeIp [ 10 0 0 1 ]
    => "10.0.0.1"
    ```

    # Type

    ```
    serializeIp :: [Int] -> String
    ```

    # Arguments

    - [components] Parsed IPv4 or IPv6 component list.
  */
  serializeIp =
    components: (if length components == 4 then serializeIp4 else serializeIp6) components;

  /**
    Return true if the input is an IPv4 address string.

    # Example

    ```nix
    isIpv4 "10.0.0.1"
    => true
    ```

    # Type

    ```
    isIpv4 :: String -> Bool
    ```

    # Arguments

    - [ip] Input string.
  */
  isIpv4 = hasMatch ip4Regex;
  /**
    Return true if the input is an IPv6 address string.

    # Example

    ```nix
    isIpv6 "fd00::1"
    => true
    ```

    # Type

    ```
    isIpv6 :: String -> Bool
    ```

    # Arguments

    - [ip] Input string.
  */
  isIpv6 = hasMatch ip6Regex;
  /**
    Return true if the input is an IPv4 or IPv6 address string.

    # Example

    ```nix
    isIp "fd00::1"
    => true
    ```

    # Type

    ```
    isIp :: String -> Bool
    ```

    # Arguments

    - [ip] Input string.
  */
  isIp = ip: isIpv4 ip || isIpv6 ip;
  /**
    Return true if the input is an IPv4 CIDR string.

    # Example

    ```nix
    isCIDRv4 "10.0.0.0/24"
    => true
    ```

    # Type

    ```
    isCIDRv4 :: String -> Bool
    ```

    # Arguments

    - [cidrStr] Input string.
  */
  isCIDRv4 = hasMatch cidr4Regex;
  /**
    Return true if the input is an IPv6 CIDR string.

    # Example

    ```nix
    isCIDRv6 "fd00::/64"
    => true
    ```

    # Type

    ```
    isCIDRv6 :: String -> Bool
    ```

    # Arguments

    - [cidrStr] Input string.
  */
  isCIDRv6 = hasMatch cidr6Regex;
  /**
    Return true if the input is an IPv4 or IPv6 CIDR string.

    # Example

    ```nix
    isCIDR "10.0.0.0/24"
    => true
    ```

    # Type

    ```
    isCIDR :: String -> Bool
    ```

    # Arguments

    - [cidrStr] Input string.
  */
  isCIDR = cidrStr: isCIDRv4 cidrStr || isCIDRv6 cidrStr;

  /**
    Parse a CIDR string into `{ address, prefixLength }`.

    # Example

    ```nix
    parseCidr "10.0.0.0/24"
    => { address = "10.0.0.0"; prefixLength = 24; }
    ```

    # Type

    ```
    parseCidr :: String -> { address :: String; prefixLength :: Int; }
    ```

    # Arguments

    - [cidr] CIDR string.
  */
  parseCidr =
    cidr:
    let
      split = splitString "/" cidr;
    in
    {
      address = head split;
      prefixLength = toIntBase10 (elemAt split 1);
    };

  /**
    Return the address bit width (32 or 128) for a parsed CIDR record.

    # Example

    ```nix
    cidrAddressBits { address = "10.0.0.0"; prefixLength = 24; }
    => 32
    ```

    # Type

    ```
    cidrAddressBits :: { address :: String; prefixLength :: Int; } -> Int
    ```

    # Arguments

    - [cidr] Parsed CIDR record.
  */
  cidrAddressBits = cidr: if isIpv6 cidr.address then 128 else 32;

  /**
    Convert a parsed IPv4 list to an integer.

    # Example

    ```nix
    ipToInt4 [ 10 0 0 1 ]
    => 167772161
    ```

    # Type

    ```
    ipToInt4 :: [Int] -> Int
    ```

    # Arguments

    - [ip] IPv4 octets.
  */
  ipToInt4 = ip: foldl' (acc: n: acc * 256 + n) 0 ip;
  /**
    Convert a parsed IPv6 list to an integer.

    # Example

    ```nix
    ipToInt6 [ 1 0 0 0 0 0 0 0 ]
    => 5192296858534827628530496329220096
    ```

    # Type

    ```
    ipToInt6 :: [Int] -> Int
    ```

    # Arguments

    - [ip] IPv6 hextets.
  */
  ipToInt6 = ip: foldl' (acc: n: acc * 65536 + n) 0 ip;
  /**
    Convert a parsed IP list to an integer.

    # Example

    ```nix
    ipToInt [ 10 0 0 1 ]
    => 167772161
    ```

    # Type

    ```
    ipToInt :: [Int] -> Int
    ```

    # Arguments

    - [ip] IPv4 or IPv6 component list.
  */
  ipToInt = ip: if length ip == 4 then ipToInt4 ip else ipToInt6 ip;

  /**
    Convert an integer to a parsed IPv4 list.

    # Example

    ```nix
    intToIp4 167772161
    => [ 10 0 0 1 ]
    ```

    # Type

    ```
    intToIp4 :: Int -> [Int]
    ```

    # Arguments

    - [n] IPv4 integer.
  */
  intToIp4 = n: genList (i: bitAnd (rshift n (8 * (3 - i))) 255) 4;
  /**
    Convert an integer to a parsed IPv6 list.

    # Example

    ```nix
    intToIp6 1
    => [ 0 0 0 0 0 0 0 1 ]
    ```

    # Type

    ```
    intToIp6 :: Int -> [Int]
    ```

    # Arguments

    - [n] IPv6 integer.
  */
  intToIp6 = n: genList (i: bitAnd (rshift n (16 * (7 - i))) 65535) 8;
  /**
    Convert an integer to a parsed IP list given an IPv6 flag.

    # Example

    ```nix
    intToIp false 167772161
    => [ 10 0 0 1 ]
    ```

    # Type

    ```
    intToIp :: Bool -> Int -> [Int]
    ```

    # Arguments

    - [is6] Whether to interpret `n` as IPv6.
    - [n] IP integer.
  */
  intToIp = is6: n: if is6 then intToIp6 n else intToIp4 n;

  /**
    Return 2^n.

    # Example

    ```nix
    pow2 8
    => 256
    ```

    # Type

    ```
    pow2 :: Int -> Int
    ```

    # Arguments

    - [n] Exponent.
  */
  pow2 = n: lshift 1 n;

  /**
    Normalize a parsed CIDR by masking host bits.

    # Example

    ```nix
    normalizeCidr { address = "10.0.0.9"; prefixLength = 24; }
    => { address = "10.0.0.0"; prefixLength = 24; }
    ```

    # Type

    ```
    normalizeCidr :: { address :: String; prefixLength :: Int; } -> { address :: String; prefixLength :: Int; }
    ```

    # Arguments

    - [cidr] Parsed CIDR record.
  */
  normalizeCidr = cidr: applyMask cidr;

  /**
    Convert an IPv4 CIDR prefix into dotted-decimal netmask.

    # Example

    ```nix
    cidrnetmask "172.16.0.0/12"
    => "255.240.0.0"
    ```

    # Type

    ```
    cidrnetmask :: String -> String
    ```

    # Arguments

    - [prefix] IPv4 CIDR string.
  */
  cidrnetmask =
    prefix:
    let
      parsed = parseCidr prefix;
    in
    if isIpv6 parsed.address then
      throw "cidrnetmask: IPv6 prefixes are not supported"
    else
      serializeIp4 (genMask4 parsed.prefixLength);

  /**
    Convert a netmask to a prefix length by counting set bits.

    # Example

    ```nix
    netmaskToPrefixLength [ 255 255 255 0 ]
    => 24
    ```

    # Type

    ```
    netmaskToPrefixLength :: [Int] -> Int
    ```

    # Arguments

    - [mask] Netmask as a list of integers (octets for IPv4, hextets for IPv6).
  */
  netmaskToPrefixLength =
    mask:
    let
      bitsPerComponent = if length mask == 4 then 8 else 16;
      maxVal = if length mask == 4 then 255 else 65535;

      # Count set bits in a single component
      countBits =
        n:
        let
          countBitsRec =
            val: count:
            if val == 0 then
              count
            else
              countBitsRec (rshift val 1) (if (bitAnd val 1) == 1 then count + 1 else count);
        in
        countBitsRec n 0;

      # Process each component and accumulate the prefix length
      processComponent =
        { prefixLength, done }:
        component:
        if done then
          # Already found a zero component, all remaining must be zero
          if component != 0 then
            throw "netmaskToPrefixLength: invalid netmask (non-contiguous bits)"
          else
            {
              inherit prefixLength;
              done = true;
            }
        else if component == maxVal then
          # All bits set in this component
          {
            prefixLength = prefixLength + bitsPerComponent;
            done = false;
          }
        else if component == 0 then
          # No bits set, all remaining components must also be zero
          {
            inherit prefixLength;
            done = true;
          }
        else
          # Partial component - count the bits and mark as done
          let
            bits = countBits component;
            # Verify it's a valid mask (all 1s followed by all 0s)
            expectedVal = genIntMask bitsPerComponent bits;
          in
          if component != expectedVal then
            throw "netmaskToPrefixLength: invalid netmask (non-contiguous bits)"
          else
            {
              prefixLength = prefixLength + bits;
              done = true;
            };

      result = foldl' processComponent {
        prefixLength = 0;
        done = false;
      } mask;
    in
    result.prefixLength;

  /**
    Apply a netmask to an IP address to get the subnet CIDR.

    # Example

    ```nix
    applyNetmask "192.168.1.10" "255.255.255.0"
    => "192.168.1.0/24"
    ```

    # Type

    ```
    applyNetmask :: String -> String -> String
    ```

    # Arguments

    - [address] IP address string (IPv4 or IPv6).
    - [netmask] Netmask string in dotted-decimal notation (IPv4) or colon-hexadecimal notation (IPv6).
  */
  applyNetmask =
    address: netmask:
    let
      parsedAddress = parseIp address;
      parsedNetmask = parseIp netmask;

      # Verify both are the same IP version
      isAddr6 = length parsedAddress == 8;
      isMask6 = length parsedNetmask == 8;
    in
    if isAddr6 != isMask6 then
      throw "applyNetmask: address and netmask must be the same IP version"
    else
      let
        prefixLength = netmaskToPrefixLength parsedNetmask;
        maskedAddress = andMask parsedNetmask parsedAddress;
        serializedAddress = serializeIp maskedAddress;
      in
      "${serializedAddress}/${toString prefixLength}";

  /**
    Return the host address at `hostnum` within a CIDR prefix.

    # Example

    ```nix
    cidrhost "10.0.0.0/24" 2
    => "10.0.0.2"
    ```

    # Type

    ```
    cidrhost :: String -> Int -> String
    ```

    # Arguments

    - [prefix] CIDR string.
    - [hostnum] Host number (can be negative to count from the end).
  */
  cidrhost =
    prefix: hostnum:
    let
      parsed = parseCidr prefix;
      is6 = isIpv6 parsed.address;
      totalBits = if is6 then 128 else 32;
      hostBits = totalBits - parsed.prefixLength;
      size = pow2 hostBits;
      hostIndex = if hostnum < 0 then size + hostnum else hostnum;
      base = normalizeCidr parsed;
      baseInt = ipToInt (parseIp base.address);
    in
    if hostIndex < 0 || hostIndex >= size then
      throw "cidrhost: host number out of range"
    else
      serializeIp (intToIp is6 (baseInt + hostIndex));

  /**
    Return a subnet CIDR under `prefix` using `newbits` and `netnum`.

    # Example

    ```nix
    cidrsubnet "10.0.0.0/16" 4 2
    => "10.0.32.0/20"
    ```

    # Type

    ```
    cidrsubnet :: String -> Int -> Int -> String
    ```

    # Arguments

    - [prefix] CIDR string.
    - [newbits] Additional prefix bits for the subnet.
    - [netnum] Subnet number to encode in the new bits.
  */
  cidrsubnet =
    prefix: newbits: netnum:
    let
      parsed = parseCidr prefix;
      is6 = isIpv6 parsed.address;
      totalBits = if is6 then 128 else 32;
      newPrefixLength = parsed.prefixLength + newbits;
      subnetSize = pow2 (totalBits - newPrefixLength);
      base = normalizeCidr parsed;
      baseInt = ipToInt (parseIp base.address);
      netnumLimit = pow2 newbits;
    in
    if newPrefixLength > totalBits then
      throw "cidrsubnet: prefix length exceeds address size"
    else if netnum < 0 || netnum >= netnumLimit then
      throw "cidrsubnet: netnum does not fit in newbits"
    else
      serializeIp (intToIp is6 (baseInt + netnum * subnetSize)) + "/" + toString newPrefixLength;

  /**
    Allocate a list of consecutive subnets under `prefix` from `newbitsList`.

    # Example

    ```nix
    cidrsubnets "10.1.0.0/16" [ 4 4 8 4 ]
    => [ "10.1.0.0/20" "10.1.16.0/20" "10.1.32.0/24" "10.1.48.0/20" ]
    ```

    # Type

    ```
    cidrsubnets :: String -> [Int] -> [String]
    ```

    # Arguments

    - [prefix] CIDR string.
    - [newbitsList] List of additional prefix sizes to allocate sequentially.
  */
  cidrsubnets =
    prefix: newbitsList:
    let
      parsed = parseCidr prefix;
      is6 = isIpv6 parsed.address;
      totalBits = if is6 then 128 else 32;
      base = normalizeCidr parsed;
      baseInt = ipToInt (parseIp base.address);
      totalSize = pow2 (totalBits - parsed.prefixLength);
      step =
        { offset, result }:
        newbits:
        let
          newPrefixLength = parsed.prefixLength + newbits;
          subnetSize = pow2 (totalBits - newPrefixLength);
          subnetAddrInt = baseInt + offset;
          subnetCidr = serializeIp (intToIp is6 subnetAddrInt) + "/" + toString newPrefixLength;
          nextOffset = offset + subnetSize;
        in
        if newPrefixLength > totalBits then
          throw "cidrsubnets: prefix length exceeds address size"
        else if nextOffset > totalSize then
          throw "cidrsubnets: insufficient address space for requested subnets"
        else
          {
            offset = nextOffset;
            result = result ++ [ subnetCidr ];
          };
    in
    (foldl' step {
      offset = 0;
      result = [ ];
    } newbitsList).result;

  /**
    Return normalized range metadata for a CIDR prefix.

    # Example

    ```nix
    cidrRange "10.0.0.0/24"
    => { is6 = false; size = 256; start = 167772160; end = 167772415; prefixLength = 24; address = "10.0.0.0"; }
    ```

    # Type

    ```
    cidrRange :: String -> { is6 :: Bool; size :: Int; start :: Int; end :: Int; prefixLength :: Int; address :: String; }
    ```

    # Arguments

    - [prefix] CIDR string.
  */
  cidrRange =
    prefix:
    let
      parsed = parseCidr prefix;
      is6 = isIpv6 parsed.address;
      totalBits = if is6 then 128 else 32;
      hostBits = totalBits - parsed.prefixLength;
      size = pow2 hostBits;
      base = normalizeCidr parsed;
      start = ipToInt (parseIp base.address);
      end = start + size - 1;
    in
    {
      inherit
        is6
        size
        start
        end
        ;
      inherit (parsed) prefixLength;
      inherit (base) address;
    };

  /**
    Normalize a CIDR string so host bits are zeroed.

    # Example

    ```nix
    cidrNormalize "10.0.0.9/24"
    => "10.0.0.0/24"
    ```

    # Type

    ```
    cidrNormalize :: String -> String
    ```

    # Arguments

    - [prefix] CIDR string.
  */
  cidrNormalize =
    cidr:
    let
      normalized = normalizeCidr (parseCidr cidr);
    in
    normalized.address + "/" + toString normalized.prefixLength;

  /**
    Return the network address of a CIDR prefix.

    # Example

    ```nix
    cidrNetwork "10.0.0.9/24"
    => "10.0.0.0"
    ```

    # Type

    ```
    cidrNetwork :: String -> String
    ```

    # Arguments

    - [prefix] CIDR string.
  */
  cidrNetwork = prefix: (normalizeCidr (parseCidr prefix)).address;

  /**
    Return true if the IP belongs to the given CIDR prefix.

    # Example

    ```nix
    cidrContains "10.0.0.0/24" "10.0.0.42"
    => true
    ```

    # Type

    ```
    cidrContains :: String -> String -> Bool
    ```

    # Arguments

    - [prefix] CIDR string.
    - [ip] IP address string.
  */
  cidrContains =
    prefix: ip:
    let
      range = cidrRange prefix;
      ipIs6 = isIpv6 ip;
      ipInt = ipToInt (parseIp ip);
    in
    if ipIs6 != range.is6 then false else ipInt >= range.start && ipInt <= range.end;

  /**
    Return the broadcast address for an IPv4 CIDR prefix.

    # Example

    ```nix
    cidrBroadcast "10.0.0.0/24"
    => "10.0.0.255"
    ```

    # Type

    ```
    cidrBroadcast :: String -> String
    ```

    # Arguments

    - [prefix] IPv4 CIDR string.
  */
  cidrBroadcast =
    prefix:
    let
      range = cidrRange prefix;
    in
    if range.is6 then
      throw "cidrBroadcast: IPv6 prefixes are not supported"
    else
      serializeIp (intToIp false range.end);

  /**
    Return the usable host range for a CIDR prefix.

    # Example

    ```nix
    cidrHostRange "10.0.0.0/24"
    => { first = "10.0.0.1"; last = "10.0.0.254"; }
    ```

    # Type

    ```
    cidrHostRange :: String -> { first :: String | Null; last :: String | Null; }
    ```

    # Arguments

    - [prefix] CIDR string.
  */
  cidrHostRange =
    prefix:
    let
      range = cidrRange prefix;
    in
    if range.is6 then
      {
        first = serializeIp (intToIp true range.start);
        last = serializeIp (intToIp true range.end);
      }
    else if range.size <= 2 then
      {
        first = null;
        last = null;
      }
    else
      {
        first = serializeIp (intToIp false (range.start + 1));
        last = serializeIp (intToIp false (range.end - 1));
      };

  /**
    Return true if two CIDR prefixes overlap.

    # Example

    ```nix
    cidrOverlaps "10.0.0.0/24" "10.0.0.128/25"
    => true
    ```

    # Type

    ```
    cidrOverlaps :: String -> String -> Bool
    ```

    # Arguments

    - [cidrStart] First CIDR string.
    - [cidrEnd] Second CIDR string.
  */
  cidrOverlaps =
    cidrStart: cidrEnd:
    let
      rangeStart = cidrRange cidrStart;
      rangeEnd = cidrRange cidrEnd;
    in
    if rangeStart.is6 != rangeEnd.is6 then
      false
    else
      rangeStart.start <= rangeEnd.end && rangeEnd.start <= rangeStart.end;

  /**
     Convert an IP address to its ARPA reverse DNS format.

     # Example

     ```nix
     ipToArpa "192.168.1.1"
     => "1.1.168.192.in-addr.arpa"

     ipToArpa "2001:db8::1"
     => "1.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.8.b.d.0.1.0.0.2.ip6.arpa"
     ```

     # Type

     ```
     ipToArpa :: String -> String
     ```

     # Arguments

     - [ip] IP address string (IPv4 or IPv6).
  */
  ipToArpa =
    ip:
    let
      parsed = parseIp ip;
      is6 = length parsed == 8;
    in
    if is6 then
      let
        # Convert each hextet to 4 hex digits, split into nibbles, reverse all
        nibbles = lib.reverseList (
          lib.flatten (
            map (
              hextet:
              let
                hex = lib.strings.fixedWidthString 4 "0" (toHexString hextet);
              in
              lib.stringToCharacters hex
            ) parsed
          )
        );
      in
      concatStringsSep "." nibbles + ".ip6.arpa"
    else
      let
        # Reverse the octets
        reversed = lib.reverseList parsed;
      in
      concatStringsSep "." (map toString reversed) + ".in-addr.arpa";

  /**
    Convert a CIDR subnet to its ARPA reverse DNS zone name.
    Only works for subnets on octet boundaries for IPv4 (/8, /16, /24)
    and nibble boundaries for IPv6 (/4, /8, /12, /16, /20, /24, etc.).

    # Example

    ```nix
    cidrToArpa "10.100.0.0/24"
    => "0.100.10.in-addr.arpa"

    cidrToArpa "10.100.0.0/16"
    => "100.10.in-addr.arpa"

    cidrToArpa "2001:db8::/32"
    => "8.b.d.0.1.0.0.2.ip6.arpa"
    ```

    # Type

    ```
    cidrToArpa :: String -> String
    ```

    # Arguments

    - [cidr] CIDR string.
  */
  cidrToArpa =
    cidr:
    let
      parsed = parseCidr cidr;
      normalized = normalizeCidr parsed;
      address = parseIp normalized.address;
      is6 = length address == 8;
      prefixLength = parsed.prefixLength;
    in
    if is6 then
      let
        # IPv6: must be on nibble (4-bit) boundary
        nibbleLength = prefixLength / 4;
      in
      if mod prefixLength 4 != 0 then
        throw "cidrToArpa: IPv6 prefix length must be on nibble boundary (multiple of 4), got /${toString prefixLength}"
      else
        let
          # Convert each hextet to 4 hex digits
          allNibbles = lib.flatten (
            map (
              hextet:
              let
                hex = fixedWidthString 4 "0" (toHexString hextet);
              in
              lib.stringToCharacters hex
            ) address
          );
          # Take the prefix nibbles and reverse them
          prefixNibbles = reverseList (take nibbleLength allNibbles);
        in
        concatStringsSep "." prefixNibbles + ".ip6.arpa"
    else
      let
        # IPv4: must be on octet boundary (/8, /16, /24)
        octetLength = prefixLength / 8;
      in
      if mod prefixLength 8 != 0 then
        throw "cidrToArpa: IPv4 prefix length must be on octet boundary (/8, /16, or /24), got /${toString prefixLength}"
      else
        let
          # Take the prefix octets and reverse them
          prefixOctets = reverseList (take octetLength address);
        in
        concatStringsSep "." (map toString prefixOctets) + ".in-addr.arpa";
}
