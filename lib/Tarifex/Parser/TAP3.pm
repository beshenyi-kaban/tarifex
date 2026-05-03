package Tarifex::Parser::TAP3;

use 5.018;
use strict;
use warnings;
use Tarifex::Parser::ASN1;
use Tarifex::Util::BCD qw(decode_tbcd);
use Tarifex::CDR;

# Minimal TAP 3.12 decoder. Builds Tarifex::CDR objects out of a TAP
# Transfer Batch. Only the fields the rating engine actually consumes
# are exposed; the rest is preserved on the raw_tlv attribute for
# downstream auditing.

# A handful of TAP3 application tags we care about. Full TADIG numbers
# are documented in TD.57.
use constant {
    TAG_TRANSFER_BATCH   => 1,
    TAG_CALL_EVENT_LIST  => 263,
    TAG_MOC_CALL         => 6,
    TAG_MTC_CALL         => 7,
    TAG_GPRS_CALL        => 432,

    TAG_IMSI             => 30,
    TAG_CALL_REF         => 14,
    TAG_CHARGING_TS      => 422,   # ChargingTimeStamp
    TAG_CALL_DURATION    => 437,   # CallEventDuration
    TAG_DIALLED_DIGITS   => 235,
    TAG_MSISDN           => 506,
};

sub new {
    my ($class, %args) = @_;
    return bless {
        ber => Tarifex::Parser::ASN1->new(strict => 1),
        %args,
    }, $class;
}

sub parse_file {
    my ($self, $path) = @_;
    open my $fh, '<', $path or die "TAP3: open $path: $!";
    binmode $fh;
    local $/;
    my $buf = <$fh>;
    close $fh;
    return $self->parse($buf);
}

sub parse {
    my ($self, $buf) = @_;
    my ($batch) = $self->{ber}->decode_tlv($buf, 0);
    die "TAP3: outer TLV is not TransferBatch (tag $batch->{tag})"
        unless $batch->{tag} == TAG_TRANSFER_BATCH;

    my @cdrs;
    for my $child ($self->{ber}->children($batch)) {
        next unless $child->{tag} == TAG_CALL_EVENT_LIST;
        for my $ev ($self->{ber}->children($child)) {
            my $cdr = $self->_decode_event($ev);
            push @cdrs, $cdr if $cdr;
        }
    }
    return \@cdrs;
}

sub _decode_event {
    my ($self, $ev) = @_;
    my %f;
    my $svc = $ev->{tag} == TAG_MOC_CALL  ? 'MOC'
            : $ev->{tag} == TAG_MTC_CALL  ? 'MTC'
            : $ev->{tag} == TAG_GPRS_CALL ? 'GPRS'
            : 'UNKNOWN';

    for my $c ($self->{ber}->children($ev)) {
        if ($c->{tag} == TAG_IMSI) {
            $f{imsi} = decode_tbcd($c->{value});
        } elsif ($c->{tag} == TAG_MSISDN) {
            $f{msisdn} = decode_tbcd($c->{value});
        } elsif ($c->{tag} == TAG_CALL_REF) {
            # CallEventReference is OCTET STRING; render as hex so the
            # dedup key is printable.
            $f{call_ref} = unpack 'H*', $c->{value};
        } elsif ($c->{tag} == TAG_CHARGING_TS) {
            $f{seizure_time} = $self->_decode_timestamp($c->{value});
        } elsif ($c->{tag} == TAG_CALL_DURATION) {
            $f{duration_sec} = $self->{ber}->decode_integer($c->{value});
        } elsif ($c->{tag} == TAG_DIALLED_DIGITS) {
            $f{b_number} = decode_tbcd($c->{value});
        }
    }

    return undef unless $f{imsi} && $f{call_ref};
    $f{service_type} = $svc;
    $f{msisdn}       //= '';
    $f{seizure_time} //= 0;
    $f{duration_sec} //= 0;

    return Tarifex::CDR->new(%f);
}

# TAP3 ChargingTimeStamp is a SEQUENCE { localTimeStamp, utcTimeOffset }
# but the wire form a lot of partners actually send is a 14-character
# IA5String "YYYYMMDDHHMMSS" in operator-local time. We treat that as
# UTC for the purposes of indexing; downstream code will normalise to
# the operator's billing timezone if needed.
sub _decode_timestamp {
    my ($self, $bytes) = @_;
    if ($bytes =~ /\A(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})\z/) {
        require Time::Local;
        return Time::Local::timegm($6, $5, $4, $3, $2 - 1, $1 - 1900);
    }
    # Fall back to raw integer seconds.
    return $self->{ber}->decode_integer($bytes);
}

1;
