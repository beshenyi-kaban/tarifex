package Tarifex::Util::BCD;

use 5.018;
use strict;
use warnings;
use Exporter 'import';

our @EXPORT_OK = qw(decode_tbcd encode_tbcd decode_bcd);

# Telephony BCD (TBCD) as used in 3GPP TS 29.002. Each octet packs two
# digits; the *low* nibble holds the first digit, the *high* nibble the
# second. A nibble value of 0xF is the filler for odd-length numbers.
#
# Example: digits "1234"  -> 0x21 0x43
#          digits "12345" -> 0x21 0x43 0xF5

sub decode_tbcd {
    my ($octets) = @_;
    my $out = '';
    for my $b (unpack('C*', $octets)) {
        my $hi = ($b >> 4) & 0x0F;
        my $lo = $b & 0x0F;
        $out .= $hi == 0x0F ? '' : sprintf('%X', $hi);
        $out .= $lo == 0x0F ? '' : sprintf('%X', $lo);
    }
    return $out;
}

sub encode_tbcd {
    my ($digits) = @_;
    die "encode_tbcd: non-digit input" unless $digits =~ /\A[0-9A-F]*\z/i;
    my @d = split //, uc $digits;
    push @d, 'F' if @d % 2;
    my $out = '';
    for (my $i = 0; $i < @d; $i += 2) {
        my $hi = hex($d[$i]);
        my $lo = hex($d[$i + 1]);
        $out .= chr(($hi << 4) | $lo);
    }
    return $out;
}

# Plain (non-swapped) BCD as used in some legacy AXE CDR formats.
sub decode_bcd {
    my ($octets) = @_;
    my $out = '';
    for my $b (unpack('C*', $octets)) {
        my $hi = ($b >> 4) & 0x0F;
        my $lo = $b & 0x0F;
        last if $hi == 0x0F;
        $out .= sprintf('%X', $hi);
        last if $lo == 0x0F;
        $out .= sprintf('%X', $lo);
    }
    return $out;
}

1;
