use 5.018;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME             => 'Tarifex',
    VERSION_FROM     => 'lib/Tarifex.pm',
    ABSTRACT         => 'Telecom CDR mediation and rating toolkit',
    AUTHOR           => 'Tarifex contributors <ops@tarifex.example>',
    LICENSE          => 'bsd',
    MIN_PERL_VERSION => '5.018',
    PREREQ_PM        => {
        'DBI'              => '1.642',
        'Digest::SHA'      => '5.96',
        'JSON::PP'         => '4.00',
        'Math::BigInt'     => '1.999',
        'Time::Local'      => '1.28',
        'Time::HiRes'      => '1.97',
        'List::Util'       => '1.50',
        'Scalar::Util'     => '1.50',
        'Try::Tiny'        => '0.30',
    },
    TEST_REQUIRES => {
        'Test::More'       => '1.302',
        'Test::Exception'  => '0.43',
    },
    EXE_FILES => [ 'bin/tarifex-rate', 'bin/tarifex-mediate' ],
);
