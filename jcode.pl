#!/usr/local/bin/perl
#
# kconv.pl: package for kanji code conversion.
#	by srekcah@sra.co.jp
#	Feb 1992
#
# This package can be saved to separate file like 'kconv.pl' and used
# by require 'kconv.pl'.
#
# Interface:
#	kconv'kcode(*line)
#			return 'jis', 'sjis', 'euc' or undef according to
#			kanji code in line.
#
#	kconv'kconv(*line, $ocode [, $icode])
#			convert line in any kanji code to specified code in
#			$ocode.  $ocode is 'jis', 'sjis' or 'euc'.  Input
#			code is recognized automatically from line itself
#			when $icode is not supplied.  $icode also can be
#			specified but xxx2yyy routine is more efficient.
#			Returns input code.
#
#	kconv'xxx2yyy(*line)
#			convert kanji code from xxx to yyy.  xxx and yyy
#			are one of 'jis', 'sjis' or 'euc.
#
#	kconv'jisinout($in, $out)
#			Set JIS in and out sequences.  Default is "ESC-$-B"
#			and "ESC-(-B". Returns current sequences.
#
package kconv;

$re_sjis_c = '[\201-\237\340-\374][\100-\176\200-\374]';
$re_sjis_s = "($re_sjis_c)+";
$re_euc_c  = '[\241-\376]{2}';
$re_euc_s  = "($re_euc_c)+";
$re_jin    = '\033\$[\@\B]';
$re_jout   = '\033\([BJ]';
($jin, $jout) = ("\033\$B", "\033(B");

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
    return 'jis' if /$re_jin|$re_jout/o;
    $sjis = length($&) if /$re_sjis_s/o;
    $euc = length($&) if /$re_euc_s/o;
    if ($sjis && $sjis == $euc) {
	$sjis = &max($sjis, length($&)) while /$re_sjis_s/go;
	$euc = &max($euc, length($&)) while /$re_euc_s/go;
    }
    return ('euc', undef, 'sjis')[($sjis <=> $euc) + $[ + 1];
}
sub max { $_[ $[ + ($_[$[] < $_[$[+1]) ]; }

#
# Convert any code to specified code
#
sub kconv {
    local(*_, $ocode, $icode, $conv) = @_;
    return undef unless ($icode = $icode || &kcode(*_));
    $ocode = 'jis' unless $ocode;
    $convf = "${icode}2${ocode}";
    do $convf(*_);
    return $icode;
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
    s/../$s2j{$&}||&s2j($&)/geo;
    $jin . $_ . $jout;
}
sub s2j {
    ($c1, $c2) = unpack('CC', $code = shift);
    if ($c2 >= 0x9f) {
	$c1 = ($c1 * 2 - ($c1 >= 0xe0 ? 0xe0 : 0x60)) & 0x7f;
	$c2 -= 0x7e;
    } else {
	$c1 = ($c1 * 2 - ($c1 >= 0xe0 ? 0xe1 : 0x61)) & 0x7f;
	$c2 = ($c2 + 0x60 + ($c2 < 0x7f)) & 0x7f;
    }
    $s2j{$code} = pack('cc', $c1, $c2);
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
sub sjis2sjis { 1; }
sub euc2euc { 1; }

1;
######################################################################
package main;
$INC{'kconv.pl'} = $0;
######################################################################
#
# pkf: Perl Kanji Filter
#	by srekcah@sra.co.jp
#	Febuary 1992
#
# Usage:
#	pkf [option] [-[input_code]output_code] files
#
# Options:
#	input/output code is one of [jse] (j=JIS, s=SJIS, e=EUC)
#	-b	buffered output (default)
#	-u	unbuffered output
#	-m	dynamic input code recognition
#	-c	print code name
#
# Input Kanji code is recognized automatically if not supplied. 
# Usually this is done only once, but it will be done on each input
# line when dynamic recognition is specified.
#
# Output Kanji code is JIS by default.
#
# Output JIS code can be followed by kanji in and out characters.
# Default is "BB" which means kanji sequence start with ESC-$-B and
# end with ESC-(-B
#
# Example:
#	pkf file	convert to JIS code
#	pkf -j@J file	convert to JIS code ("ESC-$-@", "ESC-(-J")
#	pkf -es file	convert EUC to SJIS
#	pkf -me file	convert mixed code file to EUC
#	pkf -mc file	convert to JIS and print orginal code on each line
#
require 'kconv.pl';

$ocode = 'jis';
%codename  = ('j', 'jis', 's', 'sjis', 'e', 'euc');

#
# Option handling
#
while ($_ = @ARGV[$[], /^-.+/) {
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
	exit(0);
    }
}

while (<>) {
    $c = &kconv'kconv(*_, $ocode), print($showcode ? "$c\t" : '', $_), next
	if $dynamic;
    $showcode || print, next if (!@readahead && !/[\033\200-\377]/);
    if ($icode) {
	print("$icode\n"), exit 0 if $showcode;
	$convf = "kconv'".$icode.'2'.$ocode;
	printf STDERR "in=$icode, out=$ocode, f=$convf\n" if $debug;
	eval "do \$convf(*_), print while (\$_ = shift(\@readahead))";
	eval "do \$convf(*_), print while (<>)";
	exit $!;
    } else {
	push(@readahead, $_) unless $showcode;
	redo if $icode = &kconv'kcode(*_);
    }
}
print @readahead;
exit $!;
