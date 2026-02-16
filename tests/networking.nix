{ prelude, ... }:
{
  test-gen1Bits = {
    expr = prelude.networking.gen1Bits 4;
    expected = 15;
  };

  test-lshift = {
    expr = prelude.networking.lshift 3 2;
    expected = 12;
  };

  test-rshift = {
    expr = prelude.networking.rshift 12 2;
    expected = 3;
  };

  test-genIntMask = {
    expr = prelude.networking.genIntMask 8 3;
    expected = 224;
  };

  test-genMask4 = {
    expr = prelude.networking.genMask4 24;
    expected = [
      255
      255
      255
      0
    ];
  };

  test-genMask6 = {
    expr = prelude.networking.genMask6 64;
    expected = [
      65535
      65535
      65535
      65535
      0
      0
      0
      0
    ];
  };

  test-invertMask4 = {
    expr = prelude.networking.invertMask4 [
      255
      255
      255
      0
    ];
    expected = [
      0
      0
      0
      255
    ];
  };

  test-orMask = {
    expr = prelude.networking.orMask [ 255 0 0 0 ] [ 0 255 0 0 ];
    expected = [
      255
      255
      0
      0
    ];
  };

  test-andMask = {
    expr = prelude.networking.andMask [ 255 255 0 0 ] [ 255 0 255 0 ];
    expected = [
      255
      0
      0
      0
    ];
  };

  test-parseIp4 = {
    expr = prelude.networking.parseIp4 "10.0.0.1";
    expected = [
      10
      0
      0
      1
    ];
  };

  test-serializeIp4 = {
    expr = prelude.networking.serializeIp4 [
      10
      0
      0
      1
    ];
    expected = "10.0.0.1";
  };

  test-parseIp6 = {
    expr = prelude.networking.parseIp6 "fd00::1";
    expected = [
      64768
      0
      0
      0
      0
      0
      0
      1
    ];
  };

  test-serializeIp6 = {
    expr = prelude.networking.serializeIp6 [
      64768
      0
      0
      0
      0
      0
      0
      1
    ];
    expected = "fd00::1";
  };

  test-isIpv4-true = {
    expr = prelude.networking.isIpv4 "10.0.0.1";
    expected = true;
  };

  test-isIpv4-false = {
    expr = prelude.networking.isIpv4 "fd00::1";
    expected = false;
  };

  test-isIpv6-true = {
    expr = prelude.networking.isIpv6 "fd00::1";
    expected = true;
  };

  test-isCIDRv4 = {
    expr = prelude.networking.isCIDRv4 "10.0.0.0/24";
    expected = true;
  };

  test-parseCidr = {
    expr = prelude.networking.parseCidr "10.0.0.0/24";
    expected = {
      address = "10.0.0.0";
      prefixLength = 24;
    };
  };

  test-ipToInt4 = {
    expr = prelude.networking.ipToInt4 [
      10
      0
      0
      1
    ];
    expected = 167772161;
  };

  test-intToIp4 = {
    expr = prelude.networking.intToIp4 167772161;
    expected = [
      10
      0
      0
      1
    ];
  };

  test-pow2 = {
    expr = prelude.networking.pow2 8;
    expected = 256;
  };

  test-normalizeCidr = {
    expr = prelude.networking.normalizeCidr {
      address = "10.0.0.9";
      prefixLength = 24;
    };
    expected = {
      address = "10.0.0.0";
      prefixLength = 24;
    };
  };

  test-cidrhost = {
    expr = prelude.networking.cidrhost "10.0.0.0/24" 2;
    expected = "10.0.0.2";
  };

  test-cidrsubnet = {
    expr = prelude.networking.cidrsubnet "10.0.0.0/16" 4 2;
    expected = "10.0.32.0/20";
  };

  test-cidrRange = {
    expr = prelude.networking.cidrRange "10.0.0.0/24";
    expected = {
      is6 = false;
      size = 256;
      start = 167772160;
      end = 167772415;
      prefixLength = 24;
      address = "10.0.0.0";
    };
  };

  test-cidrNetwork = {
    expr = prelude.networking.cidrNetwork "10.0.0.9/24";
    expected = "10.0.0.0";
  };

  test-cidrContains-true = {
    expr = prelude.networking.cidrContains "10.0.0.0/24" "10.0.0.42";
    expected = true;
  };

  test-cidrContains-false = {
    expr = prelude.networking.cidrContains "10.0.0.0/24" "10.0.1.1";
    expected = false;
  };

  test-cidrBroadcast = {
    expr = prelude.networking.cidrBroadcast "10.0.0.0/24";
    expected = "10.0.0.255";
  };

  test-cidrHostRange = {
    expr = prelude.networking.cidrHostRange "10.0.0.0/24";
    expected = {
      first = "10.0.0.1";
      last = "10.0.0.254";
    };
  };

  test-cidrOverlaps-true = {
    expr = prelude.networking.cidrOverlaps "10.0.0.0/24" "10.0.0.128/25";
    expected = true;
  };

  test-cidrOverlaps-false = {
    expr = prelude.networking.cidrOverlaps "10.0.0.0/24" "192.168.0.0/24";
    expected = false;
  };

  test-ipToArpa-ipv4 = {
    expr = prelude.networking.ipToArpa "192.168.1.1";
    expected = "1.1.168.192.in-addr.arpa";
  };

  test-cidrToArpa-ipv4 = {
    expr = prelude.networking.cidrToArpa "10.100.0.0/24";
    expected = "0.100.10.in-addr.arpa";
  };

  test-netmaskToPrefixLength = {
    expr = prelude.networking.netmaskToPrefixLength [
      255
      255
      255
      0
    ];
    expected = 24;
  };

  test-applyNetmask = {
    expr = prelude.networking.applyNetmask "192.168.1.10" "255.255.255.0";
    expected = "192.168.1.0/24";
  };
}
