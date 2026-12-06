let
  server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINnCon1mcEymsVfQZRdvBVBnBj8yo/P8asmNhFITMcz5 root@nixos";
  servers = [ server ];
in
{
    "sakg-hashed-pass.age".publicKeys = servers;
    "sakg-email.age".publicKeys = servers;
}
