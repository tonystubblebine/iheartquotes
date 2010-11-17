#!/usr/bin/perl
use WWW::Mechanize;

my $a = WWW::Mechanize->new();

$a->get("http://www.tdcj.state.tx.us/stat/executedoffenders.htm");

my @links = $a->find_all_links(url_regex => qr/last.htm$/);

foreach my $link (@links) {
  $a->get($link->url());
  $text = $a->content;

  $text =~ m{Offender:.*?
             <td .*?> \s*
             (?:<font .*?>)?
             (.*?)
             </td>
             .*?
             Last Statement:
             <td .*?> \s*
             (?:<font .*?>)?
             (.*?)}xim;

   if ($1 and $2) {
   print "$2\n--$1";
   } else {
     print $text;
   }
   exit
}
