package Tarifex::Util::IMSI;

use 5.018;
use strict;
use warnings;
use Exporter 'import';

our @EXPORT_OK = qw(split_imsi is_home_plmn);

# Networks that publish a 3-digit MNC (mostly NANP). Anything not in
# this set is treated as a 2-digit MNC, which covers the rest of ITU-T
# E.212.
my %THREE_DIGIT_MNC_MCC = map { $_ => 1 } qw(
    310 311 312 313 316 302
);

sub split_imsi {
    my ($imsi) = @_;
    die "split_imsi: bad imsi '$imsi'" unless $imsi =~ /\A[0-9]{14,15}\z/;
    my $mcc = substr($imsi, 0, 3);
    my $mnc_len = $THREE_DIGIT_MNC_MCC{$mcc} ? 3 : 2;
    my $mnc = substr($imsi, 3, $mnc_len);
    my $msin = substr($imsi, 3 + $mnc_len);
    return ($mcc, $mnc, $msin);
}

sub is_home_plmn {
    my ($imsi, $home_mcc, $home_mnc) = @_;
    my ($mcc, $mnc) = split_imsi($imsi);
    return $mcc eq $home_mcc && $mnc == $home_mnc;
}

1;
