# common/web/default.nix
{ ... }:
{
  imports = [ ./caddy.nix ./journal.nix ./blog.nix ./article.nix ./academic.nix ];
}
