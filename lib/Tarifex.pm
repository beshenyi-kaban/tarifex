package Tarifex;

use 5.018;
use strict;
use warnings;

our $VERSION = '0.9.4';

=head1 NAME

Tarifex - Telecom CDR mediation, rating and billing toolkit

=head1 DESCRIPTION

Top-level placeholder module. The real entry points live under
L<Tarifex::Pipeline>, L<Tarifex::Rating::Engine> and the various
parser/output modules. This module exists so that C<use Tarifex;>
in a host application is enough to pin a version.

=cut

# Loaded lazily by the pipeline; do not eager-load to keep
# the cold-start footprint small for short-lived workers.
sub import {
    my ($class, @tags) = @_;
    return unless @tags;
    for my $t (@tags) {
        if ($t eq ':all') {
            require Tarifex::Pipeline;
            require Tarifex::Rating::Engine;
            require Tarifex::Mediation::Dedup;
        }
    }
}

1;
