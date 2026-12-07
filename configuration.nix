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
            };
        };
    };

    time.timeZone = "Asia/Kolkata";

    nix.gc.automatic = true;
    nix.gc.dates = "00:00";

#    services.nginx = {
#        enable = true;
#        virtualHosts.localhost = {
#            locations = {
#                "/" = {
#                    return = "200 'Hello'";
#                    extraConfig = ''
#                        default_type text/txt;
#                    '';
#                };
#            };
#        };
#    };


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
                forceSSL = true;
                acmeRoot = "/var/lib/acme/challenges-sakg";
                locations = {
                    "/".root = "/var/www/psite";
                    # "/.well-known/".root = "/var/lib/acme/acme-challenge/";
                };
            };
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
    networking.firewall.allowedTCPPorts = [ 22 80 443 ];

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
