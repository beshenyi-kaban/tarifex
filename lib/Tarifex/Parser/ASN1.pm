package Tarifex::Parser::ASN1;

use 5.018;
use strict;
use warnings;

# A small, focused BER decoder. We deliberately do *not* depend on
# Convert::ASN1 because the production pipeline must run on bare-perl
# air-gapped hosts where CPAN is unavailable.
#
# Only the BER subset used by TAP 3.12 is implemented:
#   - Definite-length form (short and long)
#   - Universal, Application and Context-specific tag classes
#   - Constructed (SEQUENCE/SET) and primitive elements
#
# Indefinite length and the OID encoding are intentionally out of scope.

use constant {
    CLASS_UNIVERSAL   => 0x00,
    CLASS_APPLICATION => 0x40,
    CLASS_CONTEXT     => 0x80,
    CLASS_PRIVATE     => 0xC0,
    PC_CONSTRUCTED    => 0x20,
};

sub new {
    my ($class, %args) = @_;
    return bless { strict => $args{strict} // 1 }, $class;
}

# Decode a single TLV starting at $pos in $buf. Returns
# (\%tlv, $next_pos). The TLV hash has keys: class, constructed,
# tag, length, value, raw.
sub decode_tlv {
    my ($self, $buf, $pos) = @_;
    $pos //= 0;
    my $start = $pos;
    my $len_buf = length $buf;
    die "BER: truncated tag at $pos" if $pos >= $len_buf;

    my $first = ord substr($buf, $pos++, 1);
    my $class = $first & 0xC0;
    my $constructed = ($first & PC_CONSTRUCTED) ? 1 : 0;
    my $tag = $first & 0x1F;

    if ($tag == 0x1F) {
        # High-tag-number form: subsequent octets carry 7 bits each,
        # MSB=1 means "more octets follow".
        $tag = 0;
        while (1) {
            die "BER: truncated high tag" if $pos >= $len_buf;
            my $b = ord substr($buf, $pos++, 1);
            $tag = ($tag << 7) | ($b & 0x7F);
            last if ($b & 0x80) == 0;
        }
    }

    die "BER: truncated length at $pos" if $pos >= $len_buf;
    my $len_first = ord substr($buf, $pos++, 1);
    my $length;
    if ($len_first < 0x80) {
        $length = $len_first;
    } else {
        my $n = $len_first & 0x7F;
        die "BER: indefinite length not supported" if $n == 0;
        die "BER: length-of-length too large ($n)" if $n > 4;
        $length = 0;
        for (1 .. $n) {
            die "BER: truncated long length" if $pos >= $len_buf;
            $length = ($length << 8) | ord substr($buf, $pos++, 1);
        }
    }

    die "BER: value extends past buffer ($pos+$length > $len_buf)"
        if $pos + $length > $len_buf;

    my $value = substr($buf, $pos, $length);
    my $next  = $pos + $length;

    return ({
        class       => $class,
        constructed => $constructed,
        tag         => $tag,
        length      => $length,
        value       => $value,
        raw         => substr($buf, $start, $next - $start),
    }, $next);
}

# Iterate the children of a constructed TLV.
sub children {
    my ($self, $tlv) = @_;
    die "children: not a constructed TLV" unless $tlv->{constructed};
    my @out;
    my $pos = 0;
    my $buf = $tlv->{value};
    while ($pos < length $buf) {
        my ($child, $next) = $self->decode_tlv($buf, $pos);
        push @out, $child;
        $pos = $next;
    }
    return @out;
}

# Decode an INTEGER value (two's complement, big-endian, variable length).
sub decode_integer {
    my ($self, $bytes) = @_;
    return 0 if length($bytes) == 0;
    my $n = 0;
    for my $b (unpack 'C*', $bytes) {
        $n = ($n << 8) | $b;
    }
    # Sign extension: if the top bit of the first octet is set,
    # the integer is negative.
    if (ord(substr($bytes, 0, 1)) & 0x80) {
        $n -= (1 << (8 * length $bytes));
    }
    return $n;
}

# UTF8String / IA5String / PrintableString all map to a Perl scalar.
sub decode_string {
    my ($self, $bytes) = @_;
    return $bytes;
}

1;
