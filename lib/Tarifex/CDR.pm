package Tarifex::CDR;

use 5.018;
use strict;
use warnings;
use Scalar::Util qw(blessed looks_like_number);
use Time::Local qw(timegm timelocal);

# Canonical in-memory CDR record.
#
# Fields are kept as a hash because the pipeline frequently adds
# enrichment attributes (home_plmn, roaming_partner, rated_amount,
# etc.) and a rigid object would only force callers to reach into
# guts they shouldn't touch.

my @REQUIRED = qw(imsi msisdn call_ref seizure_time duration_sec);

sub new {
    my ($class, %args) = @_;
    my $self = bless { %args }, $class;
    $self->_validate;
    return $self;
}

sub _validate {
    my $self = shift;
    for my $f (@REQUIRED) {
        die "Tarifex::CDR: missing required field '$f'"
            unless defined $self->{$f} && $self->{$f} ne '';
    }
    # IMSI: 14 or 15 digits (3-digit MCC + 2-3 digit MNC + MSIN).
    die "Tarifex::CDR: bad imsi '$self->{imsi}'"
        unless $self->{imsi} =~ /\A[0-9]{14,15}\z/;
    die "Tarifex::CDR: duration must be non-negative"
        unless looks_like_number($self->{duration_sec})
        && $self->{duration_sec} >= 0;
}

sub imsi          { $_[0]->{imsi} }
sub msisdn        { $_[0]->{msisdn} }
sub call_ref      { $_[0]->{call_ref} }
sub seizure_time  { $_[0]->{seizure_time} }
sub duration_sec  { $_[0]->{duration_sec} }
sub b_number      { $_[0]->{b_number} }
sub service_type  { $_[0]->{service_type} // 'VOICE' }

# Mobile Country Code: first three digits of the IMSI.
sub mcc { substr($_[0]->{imsi}, 0, 3) }

# Mobile Network Code: digits 4-5 of the IMSI. Most networks worldwide
# use a 2-digit MNC; the 3-digit variant is mainly North America and is
# handled at the routing layer, not here.
sub mnc { substr($_[0]->{imsi}, 3, 2) }

# Stable hash key for deduplication. Two records with the same key
# arriving inside the dedup window are considered duplicates.
sub dedup_key {
    my $self = shift;
    return join('|', $self->{imsi}, $self->{call_ref}, $self->{seizure_time});
}

# Convert seizure_time (epoch seconds, UTC) to a YYYYMMDDHHMMSS string
# in the operator's local timezone, which is what billing cycles run on.
sub local_stamp {
    my $self = shift;
    my @t = localtime($self->{seizure_time});
    return sprintf('%04d%02d%02d%02d%02d%02d',
        $t[5] + 1900, $t[4] + 1, $t[3], $t[2], $t[1], $t[0]);
}

sub clone {
    my $self = shift;
    return bless { %$self }, ref $self;
}

sub to_hash {
    my $self = shift;
    return { %$self };
}

1;
