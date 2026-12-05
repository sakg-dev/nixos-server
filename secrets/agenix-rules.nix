let
  server-sakg = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOZeEintQDty2K7ig6/9nC0IF/dg1KzPpCLbUaIs729v sakg@nixo";
  server-root = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC7qFNrQyHZwHDI+ENtvST1CRkEuJjjVol6gcG2w8Qmx root@nixos";
  servers = [ server-sakg server-root ];
in
{
    "hackatime-apikey.age".publicKeys = servers;
    "sakg-hashed-pass.age".publicKeys = [server-sakg];
}
