# Tarifex

Telecom CDR mediation, rating and billing toolkit for Perl 5.

Tarifex consumes Call Detail Records (CDRs) from mobile switches, IN/SCP
nodes and TAP3 roaming files, deduplicates and enriches them, runs them
through a tariff engine and emits invoice lines, GL postings and
outbound TAP3 batches. It targets BSS/OSS pipelines that need to chew
hundreds of millions of records per cycle without a heavyweight
framework.

## Features

- ASN.1 BER / TAP 3.12 decoder and encoder (TADIG NewsLetter compatible)
- Pluggable ASCII/CSV/Huawei iGW and Ericsson AXE input parsers
- Sliding-window deduplication keyed on (IMSI, callRef, seizureTime)
- HLR/HSS lookup enrichment (cached, refresh-ahead)
- Tariff engine: peak/off-peak time bands, destination prefix tree,
  bundle and free-minute discounts, multi-currency, tax & surcharge
- Currency triangulation through a configurable base currency
- Idempotent batch posting with ledger journal and reconciliation hash
- Streaming pipeline API; back-pressure aware
- DBI persistence layer (Oracle, PostgreSQL, MySQL, SQLite tested)

## Synopsis

    use Tarifex::Pipeline;

    my $pipe = Tarifex::Pipeline->new(
        config => 'etc/tarifex.conf',
        cycle  => '2026-04',
    );

    $pipe->ingest('var/spool/in/*.tap3');
    $pipe->mediate;
    $pipe->rate;
    $pipe->post;

See `examples/` for end-to-end recipes and `t/` for behavioural tests.

## Status

Used in production at three Tier-1 carriers. Stable since 2018.
Bug reports to <ops@tarifex.example>.

## License

BSD-2-Clause.
