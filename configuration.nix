{
    modulesPath,
    lib,
    pkgs,
    config,
    ...
} @ args:
{
    imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
        ./disk-config.nix
    ];

    boot.loader.grub = {
        efiSupport = true;
        efiInstallAsRemovable = true;
    };

    nix.settings.extra-experimental-features = ["nix-command" "flakes"];

    environment.systemPackages = with pkgs; [
        curl
        git
        vim
        tree
        tmux
    ];

    time.timeZone = "Asia/Kolkata";

    nix.gc.automatic = true;
    nix.gc.dates = "00:00";

    programs.bash = {
        shellAliases = {
            c="clear";
            cl="clear && ls -a";
        };
    };

    networking.useNetworkd = true;
    systemd.network.enable = true;
    systemd.network.networks."10-ens18" = {
        matchConfig.Name = "ens18";
        address = [
            "144.91.107.232/18"
        ];
        routes = [
            { Gateway = "144.91.64.1"; }
        ];
    };
    networking.firewall.allowedTCPPorts = [ 22 ];

    age.secrets.sakg-hashed-pass.file=./secrets/sakg-hashed-pass.age;
    users.users = {
        sakg = {
            isNormalUser = true;
            description = "Sak G";
            extraGroups = [
                "wheel"
            ];
            openssh.authorizedKeys.keys = [
                "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ4NtN9GC7F/sH0R90hmhOEZbsZ2tMS73KjzHh9GRA8M me@sakg.dev"
            ];
            hashedPassword = config.age.secrets.sakg-hashed-pass.path;
        };
    };

    services.openssh = {
        enable = true;
        openFirewall = true;
        settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "no";
            AllowUsers = [ "sakg" ];
            MaxAuthTries = 3;
            PerSourcePenalties = "crash:3600s authfail:3600s max:86400s";
        };
    };

    system.stateVersion = "24.05";
}
