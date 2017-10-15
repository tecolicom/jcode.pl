# jcode.pl

## DESCRIPTION

`jcode.pl` is a library for Japanese character code conversion for Perl version 4.

`jcode.pl` は、Perl バージョン4のための、日本語文字コード変換ライブラリです。

Perl version 5 has multilingual support with Encode modules, so you should use standard libraries come with standard distribution.

Perl 5 は標準の Encode モジュールによって多言語対応しているので、標準ライブラリを使用することを推奨します。


## BUGS

The latest version of jcode.pl has been 2.13 sinse 2000.
Using around Perl 5.12 or lator, using `defined` operator against hash was deprecated, and produces those messages.

jcode.pl の最新バージョンは2000年から 2.13 のままでした。
しかし、Perl 5.12 くらいから、ハッシュに対して `defined` オペレータを使うと次のようなメッセージが出るようになりました。

    defined(%hash) is deprecated at ./jcode.pl line 684.
    (Maybe you should just omit the defined()?)
    defined(%hash) is deprecated at ./jcode.pl line 693.
    (Maybe you should just omit the defined()?)

This can be solved by just omitting `defined` as described in the message.

対処方法は、このメッセージにも書いてある通り、単に `defined` を使うのをやめればいいだけです。

This was fixed in 2011 in the local copy, but not released because the use of `jcode.pl` itself is not recommended in these days.

手元のコピーでは、これは2011年には修正済みでしたが、`jcode.pl` の利用そのものが推奨できないので、リリースしないでいました。

The latest develop version 2.13.1.7 is available from github, but please consider stop to use `jcode.pl` rather than fix and continue to use the end-of-life product.

最新の開発中バージョン 2.13.1.7 を github で入手できるようにしました。
しかし、寿命を終えたプロダクトを直して使い続けるよりは、`jcode.pl` の使用そのものを止めることを考えてください。
