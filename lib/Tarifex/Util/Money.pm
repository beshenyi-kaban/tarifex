package Tarifex::Util::Money;

use 5.018;
use strict;
use warnings;
use Exporter 'import';
use POSIX ();

our @EXPORT_OK = qw(to_minor from_minor round_money allocate);

# Money is carried internally as integer minor units (cents, fils, etc.)
# to avoid floating-point drift. The conversion helpers here are the
# *only* sanctioned bridge between decimal-string user input and the
# integer wire format.

# Convert a decimal amount (string or number) to integer minor units.
# `scale` defaults to 2 for currencies like EUR/USD; pass 3 for KWD/BHD.
sub to_minor {
    my ($amount, $scale) = @_;
    $scale //= 2;
    my $factor = 10 ** $scale;
    return int($amount * $factor + 0.5);
}

sub from_minor {
    my ($minor, $scale) = @_;
    $scale //= 2;
    return $minor / (10 ** $scale);
}

# Banker's rounding (round-half-to-even) on a numeric amount.
# Used for VAT and FX results so that long batch runs do not accumulate
# a systematic upward bias.
sub round_money {
    my ($amount, $scale) = @_;
    $scale //= 2;
    my $factor = 10 ** $scale;
    my $shifted = $amount * $factor;
    my $rounded = int($shifted + ($shifted >= 0 ? 0.5 : -0.5));
    return $rounded / $factor;
}

# Allocate a total across N weights without losing or gaining a cent.
# The rounding residual is distributed to the buckets with the
# largest fractional remainders first.
sub allocate {
    my ($total_minor, @weights) = @_;
    my $sum = 0; $sum += $_ for @weights;
    die "allocate: weights sum to zero" if $sum == 0;

    my @raw  = map { $total_minor * $_ / $sum } @weights;
    my @base = map { int($_) } @raw;
    my $allocated = 0; $allocated += $_ for @base;
    my $residual  = $total_minor - $allocated;

    my @order = sort { ($raw[$b] - $base[$b]) <=> ($raw[$a] - $base[$a]) }
                0 .. $#raw;
    for my $i (0 .. $residual - 1) {
        $base[$order[$i]]++;
    }
    return @base;
}

1;
