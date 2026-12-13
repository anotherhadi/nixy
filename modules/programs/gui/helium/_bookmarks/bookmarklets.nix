# Bookmarklets
{
  inputs,
  lib,
}: [
  {
    name = "YWH → Markdown";
    url = lib.removeSuffix "\n" (builtins.readFile "${inputs.ywh-to-md-bookmarklet}/bookmarklet.txt");
  }
  {
    name = "Unlock right-click / select / copy";
    url = "javascript:(()=>{['contextmenu','copy','cut','paste','selectstart','dragstart'].forEach(t=>document.addEventListener(t,e=>e.stopPropagation(),true));document.querySelectorAll('*').forEach(e=>e.style.userSelect='text')})()";
  }
  {
    name = "Archive.org (latest snapshot)";
    url = "javascript:location.href='https://web.archive.org/web/2/'+location.href";
  }
  {
    name = "Archive.ph (paywall bypass)";
    url = "javascript:location.href='https://archive.ph/newest/'+location.href";
  }
  {
    name = "Copy title + URL as Markdown";
    url = "javascript:navigator.clipboard.writeText('['+document.title+']('+location.href+')')";
  }
  {
    name = "Show password fields";
    url = "javascript:document.querySelectorAll('input[type=password]').forEach(i=>i.type='text')";
  }
]
