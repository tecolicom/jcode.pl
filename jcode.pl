#!/usr/local/bin/perl
;######################################################################
;#
;# kconv.pl: perl package for kanji code conversion.
;# Copyright (c) 1991,1992 Software Research Associates, Inc.
;#	Original by srekcah@sra.co.jp
;#	Feb 1992
;#
;#	Maintained by Kazumasa Utashiro <utashiro@sra.co.jp>
;#	Software Research Associates, Inc., Japan
;#
;; $rcsid = q$Id: jcode.pl,v 1.4 1992/10/05 08:37:06 utashiro Exp $;
;#
;######################################################################
;#
;# INTERFACE:
;#
;#	&kconv'kcode(*line)
;#		Return 'jis', 'sjis', 'euc' or undef according to
;#		kanji code in $line.
;#
;#	&kconv'kconv(*line, $ocode [, $icode])
;#		Convert the line in any Japanese code to specified
;#		code in second argument $ocode.  $ocode is one of
;#		'jis', 'sjis' or 'euc'.  Input code is recognized
;#		automatically from the line itself when $icode is not
;#		supplied.  $icode also can be specified, but xxx2yyy
;#		routine is more efficient when both codes are already
;#		known.
;#
;#		It returns a list of pointer of convert subroutine and
;#		input code.  It means that this routine returns the
;#		input code of the line in scalar context.
;#
;#	&kconv'xxx2yyy(*line)
;#		Convert Japanese code from xxx to yyy.  xxx and yyy
;#		are one of "jis", "sjis" or "euc".  These subroutines
;#		return number of converted substrings.  So return
;#		value 0 means the line was not converted.
;#
;#	&kconv'jisinout($in, $out)
;#		Set or inquire JIS start and end sequences.  Default
;#		is "ESC-$-B" and "ESC-(-B".  If you supplied only one
;#		character, "ESC-$" and "ESC-(" is added as a prefix
;#		for each character respectively.
;#
;#	$kconv'convf{'xxx', 'yyy'}
;#		The value of this associative array is pointer to the
;#		subroutine kconv'xxx2yyy().
;#
;######################################################################
;#
;# SAMPLES
;#
;# Convert any Kanji code to JIS and print each line with code name.
;#
;#	while (<>) {
;#	    $code = &kconv'kconv(*_, 'jis');
;#	    print $code, "\t", $_;
;#	}
;#	
;# Convert all lines to JIS according to the first recognized line.
;#
;#	while (<>) {
;#	    print, next unless /[\033\200-\377]/;
;#	    (*f, $icode) = &kconv'kconv(*_, 'jis');
;#	    print;
;#	    defined(&f) || next;
;#	    while (<>) { &f(*_); print; }
;#	    last;
;#	}
;#
;# The safest way for converting to JIS
;#
;#	while (<>) {
;#	    ($matched, $code) = &kconv'kcode(*_);
;#	    print, next unless (@buf || $matched);
;#	    push(@readahead, $_);
;#	    next unless $code;
;#	    eval "&kconv'${code}2jis(*_), print while (\$_ = shift(\@buf));";
;#	    eval "&kconv'${code}2jis(*_), print while (\$_ = <>);";
;#	    last;
;#	}
;#		
;######################################################################

package kconv;

$re_sjis_c = '[\201-\237\340-\374][\100-\176\200-\374]';
$re_sjis_s = "($re_sjis_c)+";
$re_euc_c  = '[\241-\376][\241-\376]';
$re_euc_s  = "($re_euc_c)+";
$re_jin    = '\033\$[\@\B]';
$re_jout   = '\033\([BJ]';
&jisinout("\033\$B", "\033(B");

for $from ('jis', 'sjis', 'euc') {
    for $to ('jis', 'sjis', 'euc') {
	eval "\$convf{$from, $to} = *${from}2${to};";
    }
}

#
# Set JIS in and out final characters.
#
sub jisinout {
    $jin = shift || $jin;
    $jout = shift || $jout;
    $jin = "\033\$".$jin if length($jin) == 1;
    $jout = "\033\(".$jout if length($jout) == 1;
    ($jin, $jout);
}

#
# Kanji code recognition
#
sub kcode {
    local(*_, $sjis, $euc) = @_;
    return undef unless /[\033\200-\377]/;
    return 'jis' if /$re_jin|$re_jout/o;
    $sjis += length($&) while /$re_sjis_s/go;
    $euc += length($&) while /$re_euc_s/go;
    return (&max($sjis, $euc), ('euc', undef, 'sjis')[($sjis<=>$euc)+$[+1]);
}
sub max { $_[ $[ + ($_[$[] < $_[$[+1]) ]; }

#
# Convert any code to specified code
#
sub kconv {
    local(*_, $ocode, $icode) = @_;
    return (undef, undef) unless $icode = $icode || &kcode(*_);
    $ocode = 'jis' unless $ocode;
    local(*convf) = $convf{$icode, $ocode};
    do convf(*_);
    return (*convf, $icode);
}

#
# JIS to JIS
#
sub jis2jis {
    local(*_) = @_;
    s/$re_jin/$jin/go;
    s/$re_jout/$jout/go;
}

#
# SJIS to JIS
#
sub sjis2jis {
    local(*_) = @_;
    s/$re_sjis_s/&_sjis2jis($&)/geo;
}
sub _sjis2jis {
    local($_) = @_;
    s/../$s2e{$&}||&s2e($&)/geo;
    tr/\241-\376/\041-\176/;
    $jin . $_ . $jout;
}

#
# EUC to JIS
#
sub euc2jis {
    local(*_) = @_;
    s/$re_euc_s/&_euc2jis($&)/geo;
}
sub _euc2jis {
    local($_) = @_;
    tr/\241-\376/\041-\176/;
    $jin . $_ . $jout;
}

#
# JIS to EUC
#
sub jis2euc {
    local(*_) = @_;
    s/$re_jin([!-~]*)$re_jout/&_jis2euc($1)/geo;
}
sub _jis2euc {
    local($_) = @_;
    tr/\041-\176/\241-\376/;
    $_;
}

#
# JIS to SJIS
#
sub jis2sjis {
    local(*_) = @_;
    s/$re_jin([!-~]*)$re_jout/&_jis2sjis($1)/geo;
}
sub _jis2sjis {
    local($_) = @_;
    tr/\041-\176/\241-\376/;
    s/../$e2s{$&}||&e2s($&)/ge;
    $_;
}

#
# SJIS to EUC
#
sub sjis2euc {
    local(*_) = @_;
    s/$re_sjis_c/$s2e{$&}||&s2e($&)/geo;
}
sub s2e {
    ($c1, $c2) = unpack('CC', $code = shift);
    if ($c2 >= 0x9f) {
	$c1 = $c1 * 2 - ($c1 >= 0xe0 ? 0xe0 : 0x60);
	$c2 += 2;
    } else {
	$c1 = $c1 * 2 - ($c1 >= 0xe0 ? 0xe1 : 0x61);
	$c2 += 0x60 + ($c2 < 0x7f);
    }
    $s2e{$code} = pack('cc', $c1, $c2);
}

#
# EUC to SJIS
#
sub euc2sjis {
    local(*_) = @_;
    s/$re_euc_c/$e2s{$&}||&e2s($&)/geo;
}
sub e2s {
    ($c1, $c2) = unpack('CC', $code = shift);
    if ($c1 % 2) {
	$c1 = ($c1>>1) + ($c1 < 0xdf ? 0x31 : 0x71);
	$c2 -= 0x60 + ($c2 < 0xe0);
    } else {
	$c1 = ($c1>>1) + ($c1 < 0xdf ? 0x30 : 0x70);
	$c2 -= 2;
    }
    $e2s{$code} = pack('CC', $c1, $c2);
}

#
# SJIS to SJIS, EUC to EUC
#
sub sjis2sjis { 0; }
sub euc2euc { 0; }

1;
######################################################################
package main;
$INC{'kconv.pl'} = $0;
######################################################################
#!/usr/local/bin/perl
;#
;# pkf: Perl Kanji Filter
;# Copyright (c) 1991,1992 Software Research Associates, Inc.
;#	by srekcah@sra.co.jp
;#	Original: Febuary 1992
;#	Maintained by Kazumasa Utashiro <utashiro@sra.co.jp>
;#	Software Research Associates, Inc., Japan
;#
;; $rcsid = q$Id: jcode.pl,v 1.4 1992/10/05 08:37:06 utashiro Exp $;
;#
;# Usage:
;#	pkf [option] [-[input_code]output_code] files
;#
;# Options:
;#	input/output code is one of [jse] (j=JIS, s=SJIS, e=EUC)
;#	-b	buffered output (default)
;#	-u	unbuffered output
;#	-m	dynamic input code recognition
;#	-c	print code name
;#
;# Input Kanji code is recognized automatically if not supplied. 
;# Usually this is done only once, but it will be done on each input
;# line when dynamic recognition is specified.
;#
;# Output Kanji code is JIS by default.
;#
;# Output JIS code can be followed by kanji in and out characters.
;# Default is "BB" which means kanji sequence start with ESC-$-B and
;# end with ESC-(-B
;#
;# Example:
;#	pkf file	convert to JIS code
;#	pkf -j@J file	convert to JIS code ("ESC-$-@", "ESC-(-J")
;#	pkf -es file	convert EUC to SJIS
;#	pkf -me file	convert mixed code file to EUC
;#	pkf -mc file	convert to JIS and print orginal code on each line
;#
require 'kconv.pl';

$ocode = 'jis';
%codename  = ('j', 'jis', 's', 'sjis', 'e', 'euc');

#
# Option handling
#
while (($_ = @ARGV[$[]) =~ /^-.+/) {
    shift;
    $debug++ if s/d//g;
    $dynamic = 1 if s/m//g;
    $showcode = 1 if s/c//g;
    $| = ($& eq 'u') if s/[bu]//g;
    if (/^-([jse]+)/) {
	($ocode, $icode) = @codename{split(//, reverse($1))};
	&kconv'jisinout(split(//, $')) if $';
	next;
    }
    if (/-help/i) {
	print "Usage: pkf [-m] [-c] [-[icode]ocode[in,out]] file ...\n";
	print "$rcsid\n" if $rcsid =~ /:/;
	exit(0);
    }
}

if ($showcode && !$dynamic) {
    while (<>) {
	next unless $icode = &kconv'kcode(*_) || (eof && "ascii");
	print $ARGV, ": " if @ARGV .. 0;
	print $icode, "\n";
	close ARGV;
    }
    exit 0;
}
	
while (<>) {
    $c = &kconv'kconv(*_, $ocode), print($showcode ? "$c\t" : '', $_), next
	if $dynamic;
    $showcode || print, next if !@readahead && !/[\033\200-\377]/;
    push(@readahead, $_) unless $showcode;
    next unless $icode || ($icode = &kconv'kcode(*_));
    *convf = $kconv'convf{$icode, $ocode};
    printf STDERR "in=$icode, out=$ocode, f=$convf\n" if $debug;
    do convf(*_), print while $_ = shift(@readahead);
    do convf(*_), print while <>;
    last;
}
print @readahead;
exit $!;
