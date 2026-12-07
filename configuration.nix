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
        tree
        wget
        unzip
    ];

    age.secrets.sakg-email.file=./secrets/sakg-email.age;
    age.secrets.sakg-hashed-pass.file=./secrets/sakg-hashed-pass.age;

    programs = {
        tmux = {
            enable = true;
            shortcut = "b";
            extraConfig = ''
                bind | split-window -h -c "#{pane_current_path}"
                bind - split-window -v -c "#{pane_current_path}"
                unbind '"'
                unbind %
                bind h select-pane -L
                bind j select-pane -D
                bind k select-pane -U
                bind l select-pane -R

                set -g set-clipboard on
            '';
            clock24 = true;
        };
        git = {
            enable = true;
            config = {
                init.defaultBranch = "main";
                user = {
                    name = "sakg-dev";
                    email = config.age.secrets.sakg-email.path;
                };
            };
        };
        neovim = {
	        enable = true;
	        vimAlias = true;
	        defaultEditor = true;
	        configure = {
		        customLuaRC = ''
		            vim.opt.nu = true
		            vim.opt.relativenumber = true
		            vim.opt.tabstop = 4
		            vim.opt.shiftwidth = 4
		            vim.opt.expandtab = true
		            vim.opt.smartindent = true
		            vim.opt.hlsearch = false
		            
		            vim.cmd [[
		              highlight Normal guibg=none
		              highlight NonText guibg=none
		              highlight Normal ctermbg=none
		              highlight NonText ctermbg=none
		            ]]
		            vim.cmd "set clipboard+=unnamedplus"
		            
		            vim.api.nvim_set_hl(0, 'LineNrAbove', { fg='#51B3EC', bold=true })
		            vim.api.nvim_set_hl(0, 'LineNr', { fg='white', bold=true })
		            vim.api.nvim_set_hl(0, 'LineNrBelow', { fg='#FB508F', bold=true })

		            vim.keymap.set("v", "<Tab>", ">gv", { remap = false })
		        '';
                packages.myVimPackages = with pkgs.vimPlugins; {
                    start = [ vim-wakatime ];
                };
	        };
	    };
	    bash = {
            shellAliases = {
                c="clear";
                cl="clear && ls -a";
                rebuild="clear && sudo nixos-rebuild switch --flake /etc/nixos#generic-nixos";
            };
        };
    };

    time.timeZone = "Asia/Kolkata";

    nix.gc.automatic = true;
    nix.gc.dates = "00:00";


    containers.webserver = {
        autoStart = true;

        privateNetwork = true;
        hostAddress = "192.168.100.10";
        localAddress = "192.168.100.11";

        config = { config, pkgs, ... } : {
            security.pki.certificates = [
                "${config.security.acme.certs."sakg.dev".directory}/fullchain.pem"
                "${config.security.acme.certs."sakg.dev".directory}/chain.pem"
                "${config.security.acme.certs."sakg.dev".directory}/key.pem"
            ];
            security.acme = {
                defaults.webroot = "/var/lib/acme/acme-challenge/";
                acceptTerms = true;
                defaults.email = "me@sakg.dev";
                certs = {
                    "sakg.dev" = {
                        group = config.services.nginx.group;
                        email = "me@sakg.dev";
                        webroot = "/var/lib/acme/challenges-sakg";
                        extraDomainNames = [
                            "www.sakg.dev"
                        ];
                    };
                };
            };

            users.users.nginx.extraGroups = [ "acme" ];
            services.nginx = {
                enable = true;
                virtualHosts = {
                    "sakg.dev" = {
                        serverName = "sakg.dev";
                        useACMEHost = "sakg.dev";
                        # TODO: do smthing like schedule or smthing every time, new commit is made in the site, clone that and show that
                        root = "/var/www/psite";
                        forceSSL = true;
                        acmeRoot = "/var/lib/acme/challenges-sakg";
                    };
                };
            };

            networking.firewall.allowedTCPPorts = [ 80 443 ];
            networking.useHostResolvConf = lib.mkForce false;

        };
    };
    # TODO - give above container access to internet for git for below task and do that there
    systemd.services."site_update" = {
        path = [ pkgs.git ];
        script = ''
            cd /var/lib/nixos-containers/webserver/var/www
            if [ -d "/var/lib/nixos-containers/webserver/var/www/psite" ]; then
                cd psite
                git pull -f
            else
                git clone https://github.com/sakg-dev/sakg.dev psite
            fi
        '';
        serviceConfig = {
            Type = "oneshot";
            User = "root";
        };
        startAt = "*:0/30";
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

    networking.nat = {
        enable = true;
        externalIP = "144.91.107.232";
        internalInterfaces = [ "ve-+" ];
        externalInterface = "ens18";
        forwardPorts = [
            { destination = "192.168.100.11:80"; sourcePort = 80; proto="tcp"; }
            { destination = "192.168.100.11:443"; sourcePort = 443; proto="tcp"; }
        ];
    };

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
